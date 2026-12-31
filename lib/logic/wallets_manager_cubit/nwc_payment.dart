import 'dart:convert';

enum NwcPaymentStatus { paid, pending, failed }

const nwcNoAnswer = 'NO_ANSWER';

const _finalErrors = {
  'RATE_LIMITED',
  'NOT_IMPLEMENTED',
  'INSUFFICIENT_BALANCE',
  'QUOTA_EXCEEDED',
  'RESTRICTED',
  'UNAUTHORIZED',
  'PAYMENT_FAILED',
  'UNSUPPORTED_ENCRYPTION',
};

class NwcPayment {
  const NwcPayment(
    this.status, {
    this.preimage = '',
    this.message,
    this.isCertain = true,
  });

  factory NwcPayment.fromAnswer(Map<String, dynamic> answer) {
    final error = answer['error'];
    if (error is Map) {
      final code = error['code'];
      final message = error['message'];
      return NwcPayment(
        code == nwcNoAnswer ? NwcPaymentStatus.pending : NwcPaymentStatus.failed,
        message: message is String && message.isNotEmpty ? message : null,
        isCertain: code == null || _finalErrors.contains(code),
      );
    }

    final result = answer['result'];
    if (result is Map) {
      final preimage = _preimageOf(result);
      return preimage.isEmpty
          ? const NwcPayment(NwcPaymentStatus.pending, isCertain: false)
          : NwcPayment(NwcPaymentStatus.paid, preimage: preimage);
    }

    return const NwcPayment(NwcPaymentStatus.failed);
  }

  static NwcPayment? fromLookup(Map<String, dynamic> answer) {
    final error = answer['error'];
    if (error is Map && error['code'] == 'NOT_FOUND') {
      return const NwcPayment(NwcPaymentStatus.failed, isCertain: false);
    }

    final result = answer['result'];
    if (result is! Map || result['type'] == 'incoming') {
      return null;
    }

    final state = result['state']?.toString().toLowerCase();
    final settledAt = result['settled_at'];
    if (state == 'settled' ||
        (state == null && settledAt is num && settledAt > 0)) {
      return NwcPayment(NwcPaymentStatus.paid, preimage: _preimageOf(result));
    }
    if (state == 'failed' || state == 'expired') {
      return const NwcPayment(NwcPaymentStatus.failed);
    }
    return const NwcPayment(NwcPaymentStatus.pending);
  }

  static String _preimageOf(Map result) {
    final preimage = result['preimage'];
    return preimage is String ? preimage : '';
  }

  final NwcPaymentStatus status;
  final String preimage;
  final String? message;
  final bool isCertain;
}

class PendingNwcPayment {
  const PendingNwcPayment({
    required this.invoice,
    required this.walletId,
    required this.pubkey,
    required this.createdAt,
    this.followUp,
  });

  static const _maximumAge = Duration(days: 1);
  static const _maximumFollowUpAge = Duration(days: 30);

  static List<PendingNwcPayment> decode(String text) {
    try {
      return [
        for (final item in jsonDecode(text) as List)
          PendingNwcPayment(
            invoice: item['invoice'],
            walletId: item['walletId'],
            pubkey: item['pubkey'],
            createdAt: item['createdAt'],
            followUp: item['followUp'],
          ),
      ];
    } catch (_) {
      return [];
    }
  }

  static String encode(List<PendingNwcPayment> payments) => jsonEncode([
        for (final payment in payments)
          {
            'invoice': payment.invoice,
            'walletId': payment.walletId,
            'pubkey': payment.pubkey,
            'createdAt': payment.createdAt,
            'followUp': payment.followUp,
          },
      ]);

  final String invoice;
  final String walletId;
  final String pubkey;
  final int createdAt;
  final Map<String, dynamic>? followUp;

  bool get isGift => followUp?['type'] == 'gift';

  bool isTooOld(int now) =>
      now - createdAt >
      (followUp == null ? _maximumAge : _maximumFollowUpAge).inSeconds;
}
