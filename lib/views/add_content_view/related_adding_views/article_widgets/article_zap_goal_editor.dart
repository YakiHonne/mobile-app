import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../../common/nostr_features/zap_goals.dart';
import '../../../../logic/metadata_cubit/metadata_cubit.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../profile_settings_view/profile_settings_view.dart';
import '../../../widgets/zap_goal_fields.dart';
import 'article_publish_sections.dart';

enum ArticleGoalAction { keep, remove, create }

class ArticleZapGoalEditor extends StatelessWidget {
  const ArticleZapGoalEditor({
    super.key,
    required this.pubkey,
    required this.goalTag,
    required this.action,
    required this.amount,
    required this.description,
    required this.endDate,
    this.ownerOverride,
    this.checkWallet,
    this.onEditProfile,
    this.canEditProfile,
  });

  final String pubkey;
  final List<String>? goalTag;
  final ValueNotifier<ArticleGoalAction> action;
  final TextEditingController amount;
  final TextEditingController description;
  final ValueNotifier<DateTime?> endDate;
  final Metadata? ownerOverride;
  final Future<bool> Function(Metadata)? checkWallet;
  final VoidCallback? onEditProfile;
  final bool? canEditProfile;

  @override
  Widget build(BuildContext context) {
    if (ownerOverride != null) {
      return _ArticleZapGoalCard(
        pubkey: pubkey,
        goalTag: goalTag,
        action: action,
        amount: amount,
        description: description,
        endDate: endDate,
        owner: ownerOverride!,
        requestMetadata: false,
        checkWallet: checkWallet,
        onEditProfile: onEditProfile,
        canEditProfile: canEditProfile,
      );
    }

    return BlocSelector<MetadataCubit, MetadataState, Metadata?>(
      bloc: metadataCubit,
      selector: (state) => state.metadataCache[pubkey],
      builder: (context, cached) {
        final owner = cached ??
            (pubkey == currentSigner?.getPublicKey()
                ? nostrRepository.currentMetadata
                : Metadata.empty(pubkey: pubkey));
        return _ArticleZapGoalCard(
          pubkey: pubkey,
          goalTag: goalTag,
          action: action,
          amount: amount,
          description: description,
          endDate: endDate,
          owner: owner,
          requestMetadata: true,
          checkWallet: checkWallet,
          onEditProfile: onEditProfile,
          canEditProfile: canEditProfile,
        );
      },
    );
  }
}

class _ArticleZapGoalCard extends HookWidget {
  const _ArticleZapGoalCard({
    required this.pubkey,
    required this.goalTag,
    required this.action,
    required this.amount,
    required this.description,
    required this.endDate,
    required this.owner,
    required this.requestMetadata,
    this.checkWallet,
    this.onEditProfile,
    this.canEditProfile,
  });

  final String pubkey;
  final List<String>? goalTag;
  final ValueNotifier<ArticleGoalAction> action;
  final TextEditingController amount;
  final TextEditingController description;
  final ValueNotifier<DateTime?> endDate;
  final Metadata owner;
  final bool requestMetadata;
  final Future<bool> Function(Metadata)? checkWallet;
  final VoidCallback? onEditProfile;
  final bool? canEditProfile;

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      if (requestMetadata && pubkey.isNotEmpty) {
        metadataCubit.requestMetadata(pubkey);
      }
      return null;
    }, [pubkey, requestMetadata]);

    final tag = goalTag;
    final future = useMemoized(
      () => tag == null
          ? Future<ZapGoal?>.value()
          : ZapGoals.find(pubkey,
              id: tag[1], relay: tag.length > 2 ? tag[2] : null),
      [pubkey, tag?[1], tag?.length],
    );
    final goal = useFuture(future, preserveState: false).data;
    final wantsCreate = useState(action.value == ArticleGoalAction.create);
    final hasAddress = ZapGoals.hasLightningAddress(owner);
    final shouldCheckWallet =
        (wantsCreate.value || action.value == ArticleGoalAction.create) &&
            hasAddress;
    final walletCheckFuture = useMemoized(
      () => shouldCheckWallet
          ? (checkWallet ?? ZapGoals.hasCompatibleWallet)(owner)
          : null,
      [
        shouldCheckWallet,
        owner.pubkey,
        owner.lud16,
        owner.lud06,
      ],
    );
    final walletCheck = useFuture(walletCheckFuture, preserveState: false);
    final walletIncompatible = !hasAddress || walletCheck.data == false;

    useEffect(() {
      if (wantsCreate.value &&
          !walletIncompatible &&
          action.value != ArticleGoalAction.create) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted &&
              wantsCreate.value &&
              !walletIncompatible &&
              action.value != ArticleGoalAction.create) {
            action.value = ArticleGoalAction.create;
          }
        });
      } else if (walletIncompatible &&
          action.value == ArticleGoalAction.create) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted &&
              walletIncompatible &&
              action.value == ArticleGoalAction.create) {
            action.value = ArticleGoalAction.keep;
          }
        });
      }
      return null;
    }, [wantsCreate.value, walletIncompatible]);

    final strings = context.t;
    final theme = Theme.of(context);
    final hasGoal = tag != null;
    final value = action.value;
    final removing = hasGoal && value == ArticleGoalAction.remove;
    final creating = value == ArticleGoalAction.create;
    final showCreateUi = creating || wantsCreate.value;
    final showEditProfile =
        canEditProfile ?? (pubkey == currentSigner?.getPublicKey());

    final goalSummary = goal == null
        ? strings.zapGoalLabel
        : '${goal.event.content}\n${formatZapGoalSats(goal, NumberFormat.decimalPattern())} ${strings.sats}';
    return Padding(
      padding: const EdgeInsets.only(bottom: kDefaultPadding),
      child: PublishOptionsCard(
        children: [
          PublishToggleRow(
            title: hasGoal ? strings.zapGoalLabel : strings.addZapGoal,
            subtitle: hasGoal ? null : strings.zapGoalHelp,
            value: showCreateUi || (hasGoal && !removing),
            onChanged: () {
              if (hasGoal) {
                wantsCreate.value = false;
                action.value = removing
                    ? ArticleGoalAction.keep
                    : ArticleGoalAction.remove;
              } else if (showCreateUi) {
                wantsCreate.value = false;
                action.value = ArticleGoalAction.keep;
              } else {
                wantsCreate.value = true;
                if (!walletIncompatible) {
                  action.value = ArticleGoalAction.create;
                }
              }
            },
          ),
          if (hasGoal || showCreateUi)
            Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: kDefaultPadding / 2,
                children: [
                  if (hasGoal)
                    Row(
                      spacing: kDefaultPadding / 2,
                      children: [
                        Expanded(
                          child: Text(
                            goalSummary,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: value == ArticleGoalAction.keep
                                  ? theme.primaryColorDark
                                  : theme.hintColor,
                              decoration: value == ArticleGoalAction.keep
                                  ? null
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                        if (!removing)
                          OutlinedButton(
                            onPressed: () {
                              if (showCreateUi) {
                                wantsCreate.value = false;
                                action.value = ArticleGoalAction.keep;
                              } else {
                                wantsCreate.value = true;
                                if (!walletIncompatible) {
                                  action.value = ArticleGoalAction.create;
                                }
                              }
                            },
                            child: Text(showCreateUi
                                ? strings.keepZapGoal
                                : strings.replaceZapGoal),
                          ),
                      ],
                    ),
                  if (removing || (creating && hasGoal && !walletIncompatible))
                    Text(
                      removing
                          ? strings.zapGoalWillRemove
                          : strings.zapGoalWillReplace,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.hintColor),
                    ),
                  if (wantsCreate.value && walletIncompatible)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: kDefaultPadding / 2,
                      children: [
                        Text(
                          strings.zapGoalWalletRequired,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: kRed,
                          ),
                        ),
                        if (showEditProfile)
                          TextButton(
                            onPressed: onEditProfile ??
                                () {
                                  YNavigator.pushPage(
                                    context,
                                    (_) => ProfileSettingsView(),
                                  );
                                },
                            child: Text(strings.editProfile.capitalizeFirst()),
                          ),
                      ],
                    )
                  else if (creating && !walletIncompatible)
                    ZapGoalFields(
                      pubkey: pubkey,
                      amount: amount,
                      description: description,
                      endDate: endDate,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
