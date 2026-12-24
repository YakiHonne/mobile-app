import 'package:flutter/material.dart';

import '../../models/flash_news_model.dart';
import '../../utils/utils.dart';
import 'dotted_container.dart';
import 'modal_sheet_container.dart';

class ParsedContentDisplay extends StatelessWidget {
  const ParsedContentDisplay({
    super.key,
    required this.content,
    this.baseEventModel,
    this.emojis,
  });

  final String content;
  final BaseEventModel? baseEventModel;
  final Map<String, String>? emojis;

  @override
  Widget build(BuildContext context) {
    return ModalSheetContainer(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: AdaptiveDraggableSheet(
        initialChildSize: 0.95,
        minChildSize: 0.60,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            const ModalBottomSheetHandle(),
            Text(
              context.t.preview,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(
              height: kDefaultPadding,
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(kDefaultPadding / 2),
                child: SizedBox(
                  width: double.infinity,
                  child: ParsedText(
                    text: _getParsedContent(),
                    emojis: emojis,
                  ),
                ),
              ),
            ),
            const SizedBox(
              height: kBottomNavigationBarHeight,
            ),
          ],
        ),
      ),
    );
  }

  String _getParsedContent() {
    if (baseEventModel == null) {
      return content;
    }

    return '$content \n${baseEventModel!.getScheme()}';
  }
}
