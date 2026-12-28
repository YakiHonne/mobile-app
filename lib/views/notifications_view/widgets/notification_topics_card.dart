import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../../../common/notifications/notification_topics.dart';
import '../../../utils/theme/custom/buttons_theme.dart';
import '../../../utils/utils.dart';
import '../../widgets/dotted_container.dart';
import '../../widgets/modal_sheet_container.dart';
import 'notifications_customization.dart';

class NotificationTopicsCard extends HookWidget {
  const NotificationTopicsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final digest = useState(false);
    final news = useState(false);
    final hasChoice = digest.value || news.value;

    return ModalSheetContainer(
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: kDefaultPadding,
            children: [
              const Center(child: ModalBottomSheetHandle(padding: 0)),
              Column(
                spacing: kDefaultPadding / 4,
                children: [
                  Text(
                    context.t.notifTopicsTitle,
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    context.t.notifTopicsDesc,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: Theme.of(context).highlightColor,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              SwitchRow(
                title: context.t.notifDigestTitle,
                desc: context.t.notifDigestDesc,
                val: digest.value,
                onSwitched: (value) => digest.value = value,
              ),
              SwitchRow(
                title: context.t.notifNewsTitle,
                desc: context.t.notifNewsDesc,
                val: news.value,
                onSwitched: (value) => news.value = value,
              ),
              Row(
                spacing: kDefaultPadding / 2,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        context.t.cmNotNow,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      style: _turnOnStyle(context, isActive: hasChoice),
                      onPressed: hasChoice
                          ? () {
                              NotificationTopics.save(
                                digest: digest.value,
                                news: news.value,
                              );
                              Navigator.pop(context);
                            }
                          : null,
                      child: Text(
                        context.t.notifTurnOn,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _turnOnStyle(BuildContext context, {required bool isActive}) {
    final theme = Theme.of(context);
    final background = isActive ? theme.primaryColor : theme.cardColor;
    final foreground = isActive ? kWhite : theme.highlightColor;

    return isFluid()
        ? TbuttonsTheme.solidTextButtonStyle(
            background,
            foregroundColor: foreground,
          )
        : TextButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: background,
            disabledForegroundColor: foreground,
          );
  }
}
