import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

import '../../../../common/nostr_features/zap_goals.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/zap_goal_fields.dart';
import 'article_publish_sections.dart';

enum ArticleGoalAction { keep, remove, create }

class ArticleZapGoalEditor extends HookWidget {
  const ArticleZapGoalEditor({
    super.key,
    required this.pubkey,
    required this.goalTag,
    required this.action,
    required this.amount,
    required this.description,
    required this.endDate,
  });

  final String pubkey;
  final List<String>? goalTag;
  final ValueNotifier<ArticleGoalAction> action;
  final TextEditingController amount;
  final TextEditingController description;
  final ValueNotifier<DateTime?> endDate;

  @override
  Widget build(BuildContext context) {
    final tag = goalTag;
    final future = useMemoized(
      () => tag == null
          ? Future<ZapGoal?>.value()
          : ZapGoals.find(pubkey,
              id: tag[1], relay: tag.length > 2 ? tag[2] : null),
      [pubkey, tag?[1], tag?.length],
    );
    final goal = useFuture(future, preserveState: false).data;
    final strings = context.t;
    final theme = Theme.of(context);
    final hasGoal = tag != null;
    final value = action.value;
    final removing = hasGoal && value == ArticleGoalAction.remove;
    final creating = value == ArticleGoalAction.create;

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
            value: creating || (hasGoal && !removing),
            onChanged: () {
              action.value = hasGoal
                  ? removing
                      ? ArticleGoalAction.keep
                      : ArticleGoalAction.remove
                  : creating
                      ? ArticleGoalAction.keep
                      : ArticleGoalAction.create;
            },
          ),
          if (hasGoal || creating)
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
                            onPressed: () => action.value = creating
                                ? ArticleGoalAction.keep
                                : ArticleGoalAction.create,
                            child: Text(creating
                                ? strings.keepZapGoal
                                : strings.replaceZapGoal),
                          ),
                      ],
                    ),
                  if (removing || (creating && hasGoal))
                    Text(
                      removing
                          ? strings.zapGoalWillRemove
                          : strings.zapGoalWillReplace,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.hintColor),
                    ),
                  if (creating)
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
