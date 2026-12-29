import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../models/subscription_models.dart';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

String? storeAccountTokenFor(String? pubkey, Map<String, dynamic>? status) {
  if (pubkey == null || pubkey.isEmpty || status?['pubkey'] != pubkey) {
    return null;
  }
  final token = status?['store_account_token'];
  return token is String && _uuid.hasMatch(token) ? token : null;
}

bool isOtherAccountsPurchase(
  GooglePlayPurchaseDetails purchase, {
  required String? accountToken,
  required SubscriptionStatus? status,
}) {
  final purchaseId = purchase.billingClientPurchase.obfuscatedAccountId ?? '';
  if (purchaseId.isNotEmpty && accountToken != null) {
    return purchaseId.toLowerCase() != accountToken.toLowerCase();
  }
  if (status == null) {
    return false;
  }
  if (status.androidPurchaseToken.isNotEmpty) {
    return status.androidPurchaseToken !=
        purchase.verificationData.serverVerificationData;
  }
  return status.appleOriginalTransactionId.isNotEmpty;
}

PurchaseParam storePurchaseParam({
  required ProductDetails product,
  String? accountToken,
  GooglePlayPurchaseDetails? replacedPurchase,
}) {
  if (replacedPurchase == null) {
    return PurchaseParam(
      productDetails: product,
      applicationUserName: accountToken,
    );
  }
  final replacedId = replacedPurchase.billingClientPurchase.obfuscatedAccountId;
  return GooglePlayPurchaseParam(
    productDetails: product,
    applicationUserName:
        replacedId == null || replacedId.isEmpty ? null : accountToken,
    changeSubscriptionParam: ChangeSubscriptionParam(
      oldPurchaseDetails: replacedPurchase,
      replacementMode: ReplacementMode.withTimeProration,
    ),
  );
}
