import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/nostr/event_signer/event_signer.dart';

import '../../../common/nostr_features/zap_goals.dart';
import '../../../logic/write_article_cubit/write_article_cubit.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../widgets/content_published_modal.dart';
import '../../widgets/dotted_container.dart';
import '../../widgets/modal_sheet_container.dart';
import '../../widgets/zap_goal_fields.dart';
import '../related_adding_views/article_widgets/article_details.dart';
import '../related_adding_views/article_widgets/article_zap_goal_editor.dart';

class AddArticleSpecificationView extends HookWidget {
  const AddArticleSpecificationView({required this.signer, super.key});

  final EventSigner signer;

  @override
  Widget build(BuildContext context) {
    final amount = useTextEditingController();
    final description = useTextEditingController();
    final endDate = useState<DateTime?>(null);
    final action = useState(ArticleGoalAction.keep);
    final cubit = context.read<WriteArticleCubit>();
    final article = cubit.article;
    final pubkey = signer.getPublicKey();
    final goalFuture = useMemoized(
      () => article?.pubkey == pubkey
          ? cubit.articleVersionForEdit(signer, isDraft: false)
          : null,
      [article?.id, pubkey],
    );
    final goalResult = useFuture(goalFuture, preserveState: false);
    final goalTag = goalResult.hasData
        ? goalResult.data?.tags.firstOrNull
        : article?.pubkey == pubkey
            ? article?.goalTags.firstOrNull
            : null;

    return BlocBuilder<WriteArticleCubit, WriteArticleState>(
      builder: (context, state) {
        return ModalSheetContainer(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: DraggableScrollableSheet(
            initialChildSize: 0.95,
            minChildSize: 0.60,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) => Column(
              children: [
                const ModalBottomSheetHandle(),
                Expanded(
                  child: ArticleDetails(
                    scrollController: scrollController,
                    zapGoalEditor: ArticleZapGoalEditor(
                      pubkey: pubkey,
                      goalTag: goalTag,
                      action: action,
                      amount: amount,
                      description: description,
                      endDate: endDate,
                    ),
                  ),
                ),
                Container(
                  height: kBottomNavigationBarHeight +
                      MediaQuery.of(context).padding.bottom,
                  padding: EdgeInsets.only(
                    left: kDefaultPadding / 2,
                    right: kDefaultPadding / 2,
                    bottom: MediaQuery.of(context).padding.bottom / 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _saveDraft(context),
                      const SizedBox(
                        width: kDefaultPadding / 4,
                      ),
                      _publish(
                          context,
                          action.value,
                          () => ZapGoalFields.read(
                              amount, description, endDate.value)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Expanded _publish(
    BuildContext context,
    ArticleGoalAction action,
    ZapGoalDraft? Function() readGoal,
  ) {
    return Expanded(
      child: TextButton(
        onPressed: () {
          final goal = action == ArticleGoalAction.create ? readGoal() : null;
          if (action == ArticleGoalAction.create && goal == null) {
            BotToastUtils.showError(context.t.invalidZapGoal);
            return;
          }
          context.read<WriteArticleCubit>().setArticle(
                isDraft: false,
                removeZapGoal: action == ArticleGoalAction.remove,
                zapGoal: goal,
                signer: signer,
                onSuccess: (article) {
                  Navigator.pop(context);
                  Navigator.pop(context);

                  if (article != null) {
                    showContentPublishedModalSheet(
                      context,
                      event: article,
                      contentType: AppContentType.article,
                    );
                  }
                },
              );
        },
        child: Text(
          context.t.publish.capitalize(),
        ),
      ),
    );
  }

  Expanded _saveDraft(BuildContext context) {
    return Expanded(
      child: TextButton(
        onPressed: () {
          context.read<WriteArticleCubit>().setArticle(
                isDraft: true,
                signer: signer,
                onSuccess: (article) {
                  Navigator.pop(context);
                  Navigator.pop(context);

                  if (article != null) {
                    showContentPublishedModalSheet(
                      context,
                      event: article,
                      contentType: AppContentType.article,
                    );
                  }
                },
              );
        },
        child: Text(
          context.t.saveDraft.capitalize(),
        ),
      ),
    );
  }
}
