import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../logic/properties_cubit/update_relays_cubit/update_relays_cubit.dart';
import '../../../routes/navigator.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../relay_feed_view/relay_feed_view.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/fluid_sheet.dart';
import '../../widgets/form_sheet.dart';
import 'relay_info_view.dart';
import 'relay_settings_widgets.dart';

String relayMarkerLabel(BuildContext context, ReadWriteMarker marker) =>
    switch (marker) {
      ReadWriteMarker.readOnly => context.t.readOnly,
      ReadWriteMarker.writeOnly => context.t.writeOnly,
      ReadWriteMarker.readWrite => context.t.rsReadAndWrite,
    }
        .capitalizeFirst();

Future<void> showRelayActions(
  BuildContext context, {
  required String relay,
  required int index,
  VoidCallback? onRemove,
}) =>
    showAppModalSheet<void>(
      context: context,
      backgroundColor: kTransparent,
      builder: (_) => BlocProvider.value(
        value: context.read<UpdateRelaysCubit>(),
        child: RelayActionsSheet(
          relay: relay,
          isContent: index == 0,
          pageContext: context,
          onRemove: onRemove,
        ),
      ),
    );

class RelayActionsSheet extends StatelessWidget {
  const RelayActionsSheet({
    super.key,
    required this.relay,
    required this.isContent,
    required this.pageContext,
    this.onRemove,
  });

  final String relay;
  final bool isContent;
  final BuildContext pageContext;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<UpdateRelaysCubit>();
    final chevron = Icon(
      LucideIcons.chevronRight,
      size: 18,
      color: theme.highlightColor,
    );

    return FormSheet(
      title: relayLabel(relay),
      child: BlocBuilder<UpdateRelaysCubit, UpdateRelaysState>(
        builder: (context, state) {
          final marker = state.relays[relay];
          final isRemoved = state.toBeDeleted.contains(relay);
          return Column(
            mainAxisSize: MainAxisSize.min,
            spacing: kDefaultPadding / 1.5,
            children: [
              if (isContent && marker != null && !isRemoved)
                RelaySettingsCard(
                  children: [
                    for (final (option, icon) in [
                      (ReadWriteMarker.readWrite, LucideIcons.arrowDownUp),
                      (ReadWriteMarker.readOnly, LucideIcons.bookOpen),
                      (ReadWriteMarker.writeOnly, LucideIcons.pencil),
                    ])
                      Semantics(
                        selected: option == marker,
                        child: RelaySettingsRow.icon(
                          icon: icon,
                          title: relayMarkerLabel(context, option),
                          onTap: () => cubit.updateRelayMarker(
                            relay: relay,
                            rwMarker: option,
                          ),
                          trailing: [
                            if (option == marker)
                              Icon(
                                LucideIcons.check,
                                size: 18,
                                color: theme.primaryColorDark,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              RelayInfoProvider(
                relay: relay,
                child: (info) => RelaySettingsCard(
                  children: [
                    RelaySettingsRow.icon(
                      icon: LucideIcons.newspaper,
                      title: context.t.rsOpenFeed,
                      trailing: [chevron],
                      onTap: () => _leave(
                        context,
                        (page) => YNavigator.pushPage(
                          page,
                          (_) => RelayFeedView(relay: relay),
                        ),
                      ),
                    ),
                    if (info != null)
                      RelaySettingsRow.icon(
                        icon: LucideIcons.info,
                        title: context.t.rsDetails,
                        trailing: [chevron],
                        onTap: () => _leave(
                          context,
                          (page) => YNavigator.pushNamed(
                            page,
                            RelayInfoView.routeName,
                            arguments: info,
                          ),
                        ),
                      ),
                    RelaySettingsRow.icon(
                      icon: LucideIcons.copy,
                      title: context.t.rsCopyAddress,
                      subtitle: relay,
                      onTap: () {
                        unawaited(
                          Clipboard.setData(ClipboardData(text: relay)),
                        );
                        BotToastUtils.showSuccess(context.t.rsCopied);
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
              if (!isContent || state.relays.length > 1 || isRemoved)
                RelaySettingsCard(
                  children: [
                    RelaySettingsRow.icon(
                      icon: isRemoved ? LucideIcons.undo2 : LucideIcons.trash2,
                      title: (isRemoved ? context.t.undo : context.t.remove)
                          .capitalizeFirst(),
                      titleColor: isRemoved ? null : kRed,
                      onTap: () {
                        Navigator.pop(context);
                        if (isContent) {
                          cubit.setToBeDeleted(relay);
                        } else {
                          onRemove?.call();
                        }
                      },
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  void _leave(BuildContext context, void Function(BuildContext page) open) {
    Navigator.pop(context);
    if (pageContext.mounted) {
      open(pageContext);
    }
  }
}
