import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../logic/properties_cubit/properties_cubit.dart';
import '../../models/app_models/diverse_functions.dart';
import '../notifications_view/widgets/notifications_customization.dart';
import 'widgets/property_appearance.dart';
import 'widgets/property_content_moderation.dart';
import 'widgets/property_customization.dart';
import 'widgets/property_language_preferences.dart';
import 'widgets/property_wallet.dart';

Widget? settingsPage(String screen) {
  if (screen == 'appearance') {
    return PropertyAppearance();
  }

  if (!canSign()) {
    return null;
  }

  if (screen == 'notifications') {
    return const NotificationsCustomization();
  }

  final page = switch (screen) {
    'customization' => PropertyCustomization(),
    'content_moderation' => PropertyContentModeration(),
    'language' => PropertyLanguagePreferences(),
    'wallet' => PropertyWallets(),
    _ => null,
  };

  return page == null
      ? null
      : BlocProvider(create: (_) => PropertiesCubit(), child: page);
}
