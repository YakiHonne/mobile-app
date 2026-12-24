import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../logic/community_room_cubit/community_room_cubit.dart';
import '../../logic/community_threads_cubit/community_threads_cubit.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../widgets/fluid_scaffold.dart';
import 'widgets/community_common.dart';
import 'widgets/threads/community_thread_helpers.dart';

class NewCommunityThreadPage extends HookWidget {
  const NewCommunityThreadPage({super.key});

  @override
  Widget build(BuildContext context) {
    final title = useTextEditingController();
    final text = useTextEditingController();
    final isSending = useState(false);
    useListenable(title);

    final name = context.select<CommunityRoomCubit, String>(
      (cubit) => cubit.state.name,
    );
    final canSend = title.text.trim().isNotEmpty && !isSending.value;

    Future<void> post() async {
      if (!context
          .read<CommunityRoomCubit>()
          .state
          .canPost(EventKind.THREAD)) {
        BotToastUtils.showError(context.t.cmNoPosting);
        return;
      }

      isSending.value = true;
      final result = await context.read<CommunityThreadsCubit>().post(
            title: title.text,
            text: text.text,
          );
      if (!context.mounted) {
        return;
      }
      isSending.value = false;
      if (showCommunitySendError(context, result)) {
        Navigator.pop(context, result.event);
      }
    }

    return FluidScaffold(
      title: context.t.cmNewThread,
      description: name,
      actions: const [],
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  communitySideInset(context, min: kDefaultPadding),
                  kDefaultPadding + fluidScaffoldTopInset(context),
                  communitySideInset(context, min: kDefaultPadding),
                  kDefaultPadding,
                ),
                children: [
                  TextField(
                    controller: title,
                    enabled: !isSending.value,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: context.t.cmThreadTitle,
                    ),
                  ),
                  const SizedBox(height: kDefaultPadding / 1.5),
                  TextField(
                    controller: text,
                    enabled: !isSending.value,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    minLines: 6,
                    maxLines: null,
                    decoration: InputDecoration(
                      hintText: context.t.cmThreadText,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                communitySideInset(context, min: kDefaultPadding),
                kDefaultPadding / 2,
                communitySideInset(context, min: kDefaultPadding),
                kDefaultPadding / 2,
              ),
              child: SizedBox(
                width: double.infinity,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: canSend || isSending.value ? 1 : 0.5,
                  child: TextButton(
                    style: communityPrimaryButtonStyle(context),
                    onPressed: canSend ? post : null,
                    child: isSending.value
                        ? SpinKitCircle(
                            color: Theme.of(context).primaryColorDark,
                            size: 20,
                          )
                        : Text(context.t.cmPost),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
