import 'package:flutter/material.dart';

import '../../utils/utils.dart';
import 'data_providers.dart';
import 'profile_picture.dart';

class OverlappingAvatars extends StatelessWidget {
  const OverlappingAvatars({
    super.key,
    required this.pubkeys,
    this.onTap,
    this.tooltip = '',
  });

  static const int _maxVisible = 5;

  final List<String> pubkeys;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    const diameter = kDefaultPadding * 1.1;
    const offset = kDefaultPadding * 0.65;
    final visible = pubkeys.take(_maxVisible).toList();
    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: kDefaultPadding / 4,
          children: [
            SizedBox(
              height: diameter,
              width: diameter + (visible.length - 1) * offset,
              child: Stack(
                children: [
                  for (final (index, pubkey) in visible.indexed)
                    PositionedDirectional(
                      start: index * offset,
                      child: MetadataProvider(
                        pubkey: pubkey,
                        child: (metadata, _) => ProfilePicture2(
                          image: metadata.picture,
                          pubkey: metadata.pubkey,
                          size: diameter,
                          padding: 0,
                          strokeWidth: 1,
                          strokeColor:
                              Theme.of(context).scaffoldBackgroundColor,
                          onClicked: () => onTap?.call(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (pubkeys.length > visible.length)
              Text(
                '+${pubkeys.length - visible.length}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
          ],
        ),
      ),
    );
  }
}
