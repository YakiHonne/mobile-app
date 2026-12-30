// ignore_for_file: no_default_cases

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_scroll_shadow/flutter_scroll_shadow.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:nostr_core_enhanced/nostr/event_signer/keychain.dart';

import '../../../common/account_backup.dart';
import '../../../logic/main_cubit/main_cubit.dart';
import '../../../logic/settings_cubit/settings_cubit.dart';
import '../../../logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../../logify_view/logify_view.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/custom_icon_buttons.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/dotted_container.dart';
import '../../widgets/modal_sheet_container.dart';
import '../../widgets/nip05_component.dart';
import '../../widgets/profile_picture.dart';
import '../../widgets/tag_container.dart';
import 'drawer_view.dart';
import 'logout_sheet.dart';

/// Constants for the AccountManager
class _AccountManagerConstants {
  static const double initialChildSize = 0.7;
  static const double minChildSize = 0.40;
  static const double maxChildSize = 0.7;
  static const double slidableExtentRatio = 0.25;
  static const double iconSize = 20.0;
  static const double smallIconSize = 15.0;
  static const double profilePictureSize = 40.0;
  static const double radioButtonSize = 20.0;
  static const double radioButtonInnerSize = 10.0;
  static const double slidableActionSize = 35.0;
  static const double slidableIconSize = 25.0;
}

/// Main account manager widget that displays a draggable bottom sheet
/// with a list of accounts and management options
class AccountManager extends HookWidget {
  const AccountManager({
    super.key,
    required this.scaffoldContext,
  });

  final BuildContext scaffoldContext;

  @override
  Widget build(BuildContext context) {
    return ModalSheetContainer(
      child: AdaptiveDraggableSheet(
        initialChildSize: _AccountManagerConstants.initialChildSize,
        minChildSize: _AccountManagerConstants.minChildSize,
        maxChildSize: _AccountManagerConstants.maxChildSize,
        expand: false,
        builder: (_, controller) => _buildContent(context, controller),
      ),
    );
  }

  /// Builds the main content of the account manager
  Widget _buildContent(BuildContext context, ScrollController controller) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(kDefaultPadding / 2),
          child: Column(
            children: [
              const ModalBottomSheetHandle(),
              _buildTitle(context),
              const SizedBox(height: kDefaultPadding / 2),
              Expanded(
                child: _buildAccountsList(context, state, controller),
              ),
              _buildActionButtons(context),
              const SizedBox(height: kDefaultPadding),
            ],
          ),
        );
      },
    );
  }

  /// Builds the title section
  Widget _buildTitle(BuildContext context) {
    return Text(
      context.t.manageAccounts.capitalizeFirst(),
      style: Theme.of(context).textTheme.titleMedium!.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }

  /// Builds the scrollable list of accounts
  Widget _buildAccountsList(
    BuildContext context,
    SettingsState state,
    ScrollController controller,
  ) {
    return Stack(
      children: [
        ScrollShadow(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: true,
            child: ListView.builder(
              controller: controller,
              shrinkWrap: true,
              itemCount: state.keyMap.length,
              itemBuilder: (context, index) =>
                  _buildAccountItem(context, state, index),
            ),
          ),
        ),
      ],
    );
  }

  /// Builds an individual account item with slidable actions
  Widget _buildAccountItem(
    BuildContext context,
    SettingsState state,
    int index,
  ) {
    final stringifiedIndex = state.keyMap.keys.elementAt(index);
    final selectedIndex = int.tryParse(stringifiedIndex);

    if (selectedIndex == null) {
      return const SizedBox.shrink();
    }

    final selectedKey = state.keyMap[stringifiedIndex]!;
    final accountData = _getAccountData(state, stringifiedIndex, selectedKey);

    final accountItem = AccountManagerItemComponent(
      pubkey: accountData.pubkey,
      isCurrent: accountData.isCurrent,
      index: selectedIndex,
      signer: accountData.signer,
      onSelected: () => _handleAccountSelection(context, selectedIndex),
      onDisconnect: () => _handleAccountDisconnect(context, selectedIndex),
    );

    return Slidable(
      key: ValueKey(selectedKey),
      endActionPane:
          _buildSlidableActions(context, selectedIndex),
      child: accountItem,
    );
  }

  /// Gets account data for a specific key
  _AccountData _getAccountData(
    SettingsState state,
    String stringifiedIndex,
    String selectedKey,
  ) {
    final isPrivate = settingsCubit.keyIsPrivateMap[stringifiedIndex] ?? true;
    final pubkey = isPrivate ? Keychain.getPublicKey(selectedKey) : selectedKey;
    final index = int.parse(stringifiedIndex);

    final isCurrent = settingsCubit.privateKeyIndex == index;
    final signer = settingsCubit.isExternalSignerKeyIndex(index)
        ? settingsCubit.isExternalAmber(index)
            ? AppSigner.Amber
            : settingsCubit.isExternalGoogle(index)
                ? AppSigner.Google
                : AppSigner.Bunker
        : settingsCubit.isPrivateKeyIndex(index)
            ? AppSigner.nSec
            : AppSigner.nPub;

    return _AccountData(
      pubkey: pubkey,
      isCurrent: isCurrent,
      signer: signer,
    );
  }

  /// Builds the slidable action panel for account deletion
  ActionPane _buildSlidableActions(
    BuildContext context,
    int selectedIndex,
  ) {
    return ActionPane(
      motion: const DrawerMotion(),
      extentRatio: _AccountManagerConstants.slidableExtentRatio,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () =>
                _handleSlidableDisconnect(context, selectedIndex),
            child: _buildSlidableDeleteButton(),
          ),
        ),
      ],
    );
  }

  /// Builds the delete button for the slidable action
  Widget _buildSlidableDeleteButton() {
    return Container(
      height: _AccountManagerConstants.slidableActionSize,
      width: _AccountManagerConstants.slidableActionSize,
      color: kRed,
      alignment: Alignment.center,
      child: const AppIcon(
        FeatureIcons.log,
        size: _AccountManagerConstants.slidableIconSize,
        color: kWhite,
      ),
    );
  }

  /// Builds the action buttons at the bottom
  Widget _buildActionButtons(BuildContext context) {
    return Column(
      spacing: kDefaultPadding / 4,
      children: [
        AccountManagerButton(
          icon: FeatureIcons.addRaw,
          title: context.t.addAccount.capitalizeFirst(),
          iconSize: _AccountManagerConstants.smallIconSize,
          onClicked: () => _handleAddAccount(context),
        ),
        AccountManagerButton(
          icon: FeatureIcons.log,
          title: context.t.logoutAllAccounts.capitalizeFirst(),
          onClicked: () => _handleLogoutAll(context),
        ),
      ],
    );
  }

  /// Handles account selection
  void _handleAccountSelection(BuildContext context, int selectedIndex) {
    settingsCubit.onLoginTap(selectedIndex, () {
      if (context.mounted) {
        _navigateToMain(context);
      }
    });
  }

  /// Handles account disconnection
  Future<void> _handleAccountDisconnect(
    BuildContext context,
    int selectedIndex,
  ) async {
    if (!await confirmLogout(
      context,
      [AccountBackup.ofIndex(selectedIndex)],
    )) {
      return;
    }

    settingsCubit.onLogoutTap(
      selectedIndex,
      onPop: () {
        if (context.mounted) {
          _navigateToMain(context);
        }
      },
    );
  }

  Future<void> _handleSlidableDisconnect(
    BuildContext context,
    int selectedIndex,
  ) async {
    final mainCubit = context.read<MainCubit>();

    if (!await confirmLogout(
      context,
      [AccountBackup.ofIndex(selectedIndex)],
    )) {
      return;
    }

    settingsCubit.onLogoutTap(
      selectedIndex,
      onPop: () => mainCubit.updateIndex(MainViews.leading),
    );
  }

  /// Handles adding a new account
  void _handleAddAccount(BuildContext context) {
    YNavigator.pushReplacement(context, LogifyView());
  }

  /// Handles logging out all accounts
  Future<void> _handleLogoutAll(BuildContext context) async {
    if (!await confirmLogout(context, AccountBackup.all(), isAll: true) ||
        !await settingsCubit.onAllLogout()) {
      return;
    }

    if (context.mounted) {
      context.read<MainCubit>().setDefault();
      context.read<WalletsManagerCubit>().deleteWalletConfiguration();
      Navigator.of(context).popUntil((route) => route.isFirst);
      if (scaffoldContext.mounted) {
        Scaffold.maybeOf(scaffoldContext)?.closeDrawer();
      }
    }
  }

  /// Navigates to the main view and closes modals
  void _navigateToMain(BuildContext context) {
    if (!context.mounted) {
      return;
    }

    final mainCubit = context.read<MainCubit>();
    YNavigator.popToRoot(context);
    mainCubit.updateIndex(MainViews.leading);
    closeMainDrawer(context);
  }
}

/// Data class to hold account information
class _AccountData {
  const _AccountData({
    required this.pubkey,
    required this.isCurrent,
    required this.signer,
  });

  final String pubkey;
  final bool isCurrent;
  final AppSigner signer;
}

/// Reusable button component for account manager actions
class AccountManagerButton extends StatelessWidget {
  const AccountManagerButton({
    super.key,
    required this.icon,
    required this.title,
    required this.onClicked,
    this.iconSize,
  });

  final IconData icon;
  final String title;
  final VoidCallback onClicked;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: onClicked,
        icon: AppIcon(
          icon,
          size: iconSize ?? _AccountManagerConstants.iconSize,
          color: Theme.of(context).primaryColorDark,
        ),
        label: Text(
          title,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        style: TextButton.styleFrom(
          backgroundBuilder: (_, __, child) => child!,
          backgroundColor: Theme.of(context).cardColor,
        ),
      ),
    );
  }
}

/// Individual account item component with profile information and actions
class AccountManagerItemComponent extends HookWidget {
  const AccountManagerItemComponent({
    super.key,
    required this.pubkey,
    required this.index,
    required this.isCurrent,
    required this.signer,
    required this.onSelected,
    required this.onDisconnect,
  });

  final String pubkey;
  final int index;
  final bool isCurrent;
  final AppSigner signer;
  final VoidCallback onSelected;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    useMemoized(() => metadataCubit.requestMetadata(pubkey));

    return MetadataProvider(
      pubkey: pubkey,
      child: (metadata, isNip05Valid) {
        return GestureDetector(
          onTap: onSelected,
          child: Container(
            padding: const EdgeInsets.all(kDefaultPadding / 2),
            decoration: _buildItemDecoration(context),
            child: Row(
              children: [
                _buildRadioButton(context),
                const SizedBox(width: kDefaultPadding / 2),
                _buildProfilePicture(context, metadata),
                const SizedBox(width: kDefaultPadding / 2),
                _buildAccountInfo(context, metadata),
                const SizedBox(width: kDefaultPadding / 4),
                _buildSignerTag(context),
                const SizedBox(width: kDefaultPadding / 2),
                _buildLogoutButton(context),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds the item container decoration
  BoxDecoration _buildItemDecoration(BuildContext context) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(kDefaultPadding / 2),
      color: isCurrent ? Theme.of(context).cardColor : null,
    );
  }

  /// Builds the radio button indicator
  Widget _buildRadioButton(BuildContext context) {
    return Container(
      width: _AccountManagerConstants.radioButtonSize,
      height: _AccountManagerConstants.radioButtonSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrent
            ? Theme.of(context).primaryColor
            : Theme.of(context).cardColor,
        border: Border.all(
          color: !isCurrent ? Theme.of(context).dividerColor : kTransparent,
        ),
      ),
      alignment: Alignment.center,
      child: isCurrent
          ? Container(
              width: _AccountManagerConstants.radioButtonInnerSize,
              height: _AccountManagerConstants.radioButtonInnerSize,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: kWhite,
              ),
            )
          : null,
    );
  }

  /// Builds the profile picture
  Widget _buildProfilePicture(BuildContext context, dynamic metadata) {
    return ProfilePicture3(
      size: _AccountManagerConstants.profilePictureSize,
      image: metadata.picture,
      pubkey: metadata.pubkey,
      padding: 0,
      strokeWidth: 0,
      reduceSize: true,
      strokeColor: kTransparent,
      onClicked: () => openProfileFastAccess(
        context: context,
        pubkey: metadata.pubkey,
      ),
    );
  }

  /// Builds the account information section
  Widget _buildAccountInfo(BuildContext context, dynamic metadata) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            metadata.getName(),
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  fontWeight: FontWeight.w800,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Nip05Component(
            metadata: metadata,
            removeSpace: true,
          ),
        ],
      ),
    );
  }

  /// Builds the signer tag
  Widget _buildSignerTag(BuildContext context) {
    final signerColor = _getSignerColor();

    return TagContainer(
      title: signer.name,
      isActive: true,
      onClick: onSelected,
      textColor: signerColor,
      backgroundColor: signerColor.withValues(alpha: 0.1),
    );
  }

  /// Gets the appropriate color for the signer type
  Color _getSignerColor() {
    switch (signer) {
      case AppSigner.nSec:
        return kRed;
      case AppSigner.nPub:
        return kYellow;
      case AppSigner.Amber:
        return kMainColor;
      case AppSigner.Google:
        return const Color(0xFF4285F4);
      default:
        return kGreen;
    }
  }

  /// Builds the logout button for current account
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: isCurrent
          ? CustomIconButton(
              onClicked: onDisconnect,
              icon: FeatureIcons.log,
              size: _AccountManagerConstants.radioButtonSize,
              vd: -4,
              backgroundColor: Theme.of(context).cardColor,
            )
          : const SizedBox.shrink(),
    );
  }
}
