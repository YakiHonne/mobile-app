import 'package:bolt11_decoder/bolt11_decoder.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../utils/utils.dart';

final _invoicePrefix = RegExp(r'^lnbc(\d+)([munp]?)$');

BigInt? invoiceMillisats(String? invoice) {
  try {
    final value = invoice!.trim().toLowerCase();
    final code = value.startsWith('lightning:') ? value.substring(10) : value;
    Bolt11PaymentRequest(code);

    final match =
        _invoicePrefix.firstMatch(code.substring(0, code.lastIndexOf('1')))!;
    final amount = BigInt.parse(match[1]!);
    final picoBitcoin = amount *
        BigInt.from(10).pow(
          switch (match[2]) {
            'm' => 9,
            'u' => 6,
            'n' => 3,
            'p' => 0,
            _ => 12,
          },
        );

    if (picoBitcoin <= BigInt.zero ||
        picoBitcoin % BigInt.from(10) != BigInt.zero) {
      return null;
    }
    return picoBitcoin ~/ BigInt.from(10);
  } catch (_) {
    return null;
  }
}

bool isInvoiceForSats(String? invoice, num sats) {
  final requested = sats.toInt();
  return requested > 0 &&
      invoiceMillisats(invoice) == BigInt.from(requested) * BigInt.from(1000);
}

Future<MapEntry<String, Event?>?> genCheckedInvoice(
  num sats,
  Metadata user,
  EventSigner signer,
  List<String> relays, {
  String? eventId,
  String? aTag,
  String? pollOption,
  String? comment,
  bool? removeNostrEvent,
  List<List<String>>? extraTags,
}) async {
  if (!sats.isFinite || sats.toInt() <= 0) {
    return null;
  }

  final invoice = await ZapAction.genInvoiceCode(
    sats,
    user,
    signer,
    relays,
    eventId: eventId,
    aTag: aTag,
    pollOption: pollOption,
    comment: comment,
    removeNostrEvent: removeNostrEvent,
    extraTags: extraTags,
  );

  if (invoice == null || isInvoiceForSats(invoice.key, sats)) {
    return invoice;
  }

  lg.w('Refused an invoice for a different amount than requested');
  return null;
}
