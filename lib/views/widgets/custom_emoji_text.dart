import 'dart:typed_data';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../common/nostr_features/custom_emojis.dart';

class CustomEmojiImage extends StatelessWidget {
  const CustomEmojiImage(this.emoji,
      {super.key, this.size = 20, this.showFallback = true, this.onError});

  final CustomEmoji emoji;
  final double size;
  final bool showFallback;
  final VoidCallback? onError;

  @override
  Widget build(BuildContext context) {
    final fallback =
        showFallback ? Text(emoji.token) : SizedBox.square(dimension: size);
    Widget failed() {
      if (onError != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onError!());
      }
      return fallback;
    }

    if (Uri.parse(emoji.image).path.toLowerCase().endsWith('.svg')) {
      final loader = _CachedSvgEmojiLoader(emoji.image);
      return FutureBuilder(
        future: loader.loadBytes(context),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return failed();
          }
          return snapshot.hasData
              ? SvgPicture(loader,
                  width: size, height: size, semanticsLabel: emoji.token)
              : SizedBox.square(dimension: size);
        },
      );
    }
    return ExtendedImage.network(
      emoji.image,
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: (size * 3).round(),
      semanticLabel: emoji.token,
      loadStateChanged: (state) => switch (state.extendedImageLoadState) {
        LoadState.loading => SizedBox.square(dimension: size),
        LoadState.failed => failed(),
        LoadState.completed => null,
      },
    );
  }
}

class _CachedSvgEmojiLoader extends SvgNetworkLoader {
  const _CachedSvgEmojiLoader(super.url);

  @override
  Future<Uint8List?> prepareMessage(BuildContext? context) =>
      getNetworkImageData(url);
}

class CustomEmojiText extends StatelessWidget {
  const CustomEmojiText(
    this.text, {
    super.key,
    required this.emojis,
    this.style,
    this.maxLines,
  });

  final String text;
  final Map<String, CustomEmoji> emojis;
  final TextStyle? style;
  final int? maxLines;

  static List<InlineSpan> spans(
    String text,
    Map<String, CustomEmoji> emojis, {
    double size = 20,
  }) {
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final match in CustomEmoji.pattern.allMatches(text)) {
      final emoji = emojis[match.group(1)];
      if (emoji == null) {
        continue;
      }
      spans.add(TextSpan(text: text.substring(offset, match.start)));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: CustomEmojiImage(emoji, size: size),
      ));
      offset = match.end;
    }
    spans.add(TextSpan(text: text.substring(offset)));
    return spans;
  }

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: spans(text, emojis, size: style?.fontSize ?? 20)),
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
}
