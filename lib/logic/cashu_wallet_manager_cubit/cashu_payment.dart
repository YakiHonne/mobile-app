import 'package:nostr_core_enhanced/cashu/models/cashu_pending.dart';

enum CashuPaymentStatus { paid, pending, failed }

class CashuPaymentRequest {
  const CashuPaymentRequest({
    required this.invoice,
    required this.mintUrl,
    required this.quote,
    required this.feeLimit,
  });

  final String invoice;
  final String mintUrl;
  final CashuPaymentQuote quote;
  final int feeLimit;

  bool get isFeeTooHigh => quote.fee > feeLimit;
}
