import 'package:nostr_core_enhanced/models/metadata.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

String? _payLinkOf(String address) {
  final value = address.trim().toLowerCase();
  try {
    return value.startsWith('lnurl')
        ? Zap.decodeLud06Link(value).toLowerCase()
        : Zap.getLud16LinkFromLud16(value);
  } catch (_) {
    return null;
  }
}

bool isAddressOf(Metadata? profile, String address) {
  final link = _payLinkOf(address);
  return profile != null &&
      link != null &&
      [profile.lud16, profile.lud06].any((e) => _payLinkOf(e) == link);
}
