import 'package:dio/dio.dart';

import '../repositories/api_session.dart';

enum RedeemStatus {
  redeemed,
  missingCode,
  missingLightningAddress,
  invalidLightningAddress,
  notFound,
  tooManyWrongCodes,
  beingRedeemed,
  alreadyRedeemed,
  refused,
  paused,
  loginNeeded,
  loginFailed,
  busy,
  offline,
  unconfirmed,
}

class RedeemResult {
  const RedeemResult(this.status, {this.amount});

  factory RedeemResult.fromAnswer(dynamic data) {
    if (data is! Map) {
      return const RedeemResult(RedeemStatus.unconfirmed);
    }
    if (data['success'] == true || data['statusCode'] == 'codeRedeemed') {
      final amount = data['amount'];
      return RedeemResult(
        RedeemStatus.redeemed,
        amount: amount is num ? amount : null,
      );
    }
    return RedeemResult(
      _refusalOf(data) ??
          (data['success'] == false
              ? RedeemStatus.refused
              : RedeemStatus.unconfirmed),
    );
  }

  factory RedeemResult.fromError(Object error) =>
      RedeemResult(_statusOf(error));

  final RedeemStatus status;
  final num? amount;

  bool get isRedeemed => status == RedeemStatus.redeemed;
  bool get isAlreadyRedeemed => status == RedeemStatus.alreadyRedeemed;
  bool get isUnsure =>
      isAlreadyRedeemed ||
      status == RedeemStatus.beingRedeemed ||
      status == RedeemStatus.unconfirmed;
  bool get mayBePaid =>
      isRedeemed || isUnsure || status == RedeemStatus.refused;
  bool get isUsed => isRedeemed || isAlreadyRedeemed;

  static RedeemStatus _statusOf(Object error) {
    if (error is! DioException) {
      return RedeemStatus.unconfirmed;
    }
    final response = error.response;
    final code = response?.statusCode;
    if (code == null) {
      return switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout =>
          RedeemStatus.offline,
        _ => RedeemStatus.unconfirmed,
      };
    }
    if (ApiSession.isLoggedOut(response)) {
      return RedeemStatus.loginFailed;
    }
    final refusal = _refusalOf(response!.data);
    if (code == 429) {
      return refusal == RedeemStatus.tooManyWrongCodes
          ? RedeemStatus.tooManyWrongCodes
          : RedeemStatus.busy;
    }
    if (code == 503 && refusal == RedeemStatus.paused) {
      return RedeemStatus.paused;
    }
    if (code < 400 || code == 408 || code >= 500) {
      return RedeemStatus.unconfirmed;
    }
    return refusal ?? RedeemStatus.refused;
  }

  static RedeemStatus? _refusalOf(dynamic data) {
    if (data is! Map) {
      return null;
    }
    final status = switch (data['statusCode']) {
      'missingCode' => RedeemStatus.missingCode,
      'missingLightningAddress' => RedeemStatus.missingLightningAddress,
      'invalidLightningAddress' => RedeemStatus.invalidLightningAddress,
      'codeNotFound' => RedeemStatus.notFound,
      'tooManyWrongCodes' => RedeemStatus.tooManyWrongCodes,
      'codeBeingRedeemed' => RedeemStatus.beingRedeemed,
      'codeAlreadyRedeemed' => RedeemStatus.alreadyRedeemed,
      'paymentFailed' => RedeemStatus.refused,
      'payoutsPaused' => RedeemStatus.paused,
      'serverError' => RedeemStatus.unconfirmed,
      _ => null,
    };
    if (status != null) {
      return status;
    }
    final message = '${data['message'] ?? data['error'] ?? ''}'.toLowerCase();
    return switch (message) {
      'code not found' => RedeemStatus.notFound,
      'code already redeemed' => RedeemStatus.alreadyRedeemed,
      'lightning_address is required' => RedeemStatus.missingLightningAddress,
      'invalid lightning_address' => RedeemStatus.invalidLightningAddress,
      _ when message.startsWith('your code is being redeemed') =>
        RedeemStatus.beingRedeemed,
      _ when message.startsWith('too many wrong codes') =>
        RedeemStatus.tooManyWrongCodes,
      _ when message.startsWith('payouts are paused') => RedeemStatus.paused,
      _ => null,
    };
  }
}
