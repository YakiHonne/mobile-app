import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;

import '../../common/nostr_features/custom_emojis.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import 'custom_emoji_text.dart';
import 'fluid_sheet.dart';
import 'form_sheet.dart';

Future<bool?> showEmojiPackEditor(BuildContext context,
    {CustomEmojiPack? pack}) {
  final pubkey = currentSigner?.getPublicKey();
  if (pubkey == null) {
    return Future.value();
  }
  return showAppModalSheet<bool>(
    context: context,
    backgroundColor: kTransparent,
    builder: (_) => _EmojiPackEditor(pubkey: pubkey, pack: pack),
  );
}

typedef _EmojiDraft = ({String name, String? url, XFile? file});

class _EmojiPackEditor extends HookWidget {
  const _EmojiPackEditor({required this.pubkey, this.pack});

  final String pubkey;
  final CustomEmojiPack? pack;

  @override
  Widget build(BuildContext context) {
    final strings = context.t;
    final title = useTextEditingController(text: pack?.title);
    final identifier = useMemoized(
        () => pack?.event.dTag ?? CustomEmojiRepository.newPackId());
    final drafts = useState<List<_EmojiDraft>>([
      for (final emoji in pack?.emojis ?? const <CustomEmoji>[])
        (name: emoji.shortcode, url: emoji.image, file: null),
    ]);
    final busy = useState(false);
    final picking = useState(false);
    final published = useState<({CustomEmojiPack pack, String relay})?>(null);
    final uploaded = useRef(<String, String>{});
    final error = useState<String?>(null);
    final disabled = busy.value || picking.value || published.value != null;

    Future<void> addImages() async {
      picking.value = true;
      try {
        final files = await ImagePicker().pickMultiImage();
        if (!context.mounted) {
          return;
        }
        if (drafts.value.length + files.length > 200) {
          error.value = strings.emojiPackTooManyImages;
          return;
        }
        final names = drafts.value.map((draft) => draft.name).toSet();
        final added = <_EmojiDraft>[];
        for (final file in files) {
          var base = p
              .basenameWithoutExtension(file.name)
              .replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
          if (base.isEmpty) {
            base = 'emoji';
          }
          base = base.substring(0, min(base.length, 40));
          var name = base;
          var suffix = 2;
          while (!names.add(name)) {
            final ending = '_${suffix++}';
            name = base.substring(0, min(base.length, 40 - ending.length)) +
                ending;
          }
          added.add((name: name, url: null, file: file));
        }
        drafts.value = [...drafts.value, ...added];
        error.value = null;
      } catch (_) {
        if (context.mounted) {
          error.value = strings.emojiPackImageError;
        }
      } finally {
        if (context.mounted) {
          picking.value = false;
        }
      }
    }

    Future<void> publish() async {
      final signer = currentSigner;
      if (signer == null || signer.getPublicKey() != pubkey || busy.value) {
        return;
      }
      final name = title.text.trim();
      final entries = List.of(drafts.value);
      if (name.isEmpty ||
          entries.isEmpty ||
          entries.any((draft) => !CustomEmoji.isValidShortcode(draft.name)) ||
          entries.map((draft) => draft.name).toSet().length != entries.length) {
        error.value = strings.emojiPackValidation;
        return;
      }
      busy.value = true;
      error.value = null;
      FocusScope.of(context).unfocus();
      try {
        var result = published.value;
        if (result == null) {
          final emojis = <CustomEmoji>[];
          for (final draft in entries) {
            if (!context.mounted || currentSigner?.getPublicKey() != pubkey) {
              return;
            }
            final file = draft.file;
            final url = draft.url ??
                uploaded.value[file!.path] ??
                await _uploadEmoji(file!);
            if (url == null) {
              if (context.mounted) {
                error.value = strings.emojiPackImageError;
              }
              return;
            }
            if (file != null) {
              uploaded.value[file.path] = url;
            }
            emojis.add(CustomEmoji(draft.name, url));
          }
          if (!context.mounted || currentSigner?.getPublicKey() != pubkey) {
            return;
          }
          result = await CustomEmojiRepository.publishPack(
            signer,
            identifier: identifier,
            title: name,
            emojis: emojis,
            previous: pack,
          );
          if (!context.mounted) {
            return;
          }
          if (result == null) {
            BotToastUtils.showUnreachableRelaysError();
            return;
          }
          published.value = result;
        }
        if (pack == null &&
            !await CustomEmojiRepository.updatePack(
              signer,
              result.pack.address,
              add: true,
              relay: result.relay,
            )) {
          if (context.mounted) {
            error.value = strings.emojiListUnavailable;
          }
          return;
        }
        if (context.mounted) {
          Navigator.pop(context, true);
        }
      } on EmojiListUnavailable {
        if (context.mounted) {
          error.value = strings.emojiListUnavailable;
        }
      } catch (_) {
        if (context.mounted) {
          error.value = strings.emojiPackImageError;
        }
      } finally {
        if (context.mounted) {
          busy.value = false;
        }
      }
    }

    return PopScope(
      canPop: !busy.value,
      child: FormSheet(
        title: pack == null ? strings.createEmojiPack : strings.editEmojiPack,
        footer: Row(
          spacing: kDefaultPadding / 2,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: busy.value
                    ? null
                    : () => Navigator.pop(context, published.value != null),
                child: Text(strings.cancel.capitalizeFirst()),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: busy.value || picking.value ? null : publish,
                child: busy.value
                    ? SpinKitCircle(
                        color: Theme.of(context).primaryColorDark, size: 18)
                    : Text(published.value != null && pack == null
                        ? strings.retry
                        : strings.publish.capitalizeFirst()),
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: title,
              maxLength: 80,
              enabled: !disabled,
              decoration: InputDecoration(labelText: strings.emojiPackName),
            ),
            OutlinedButton.icon(
              onPressed: disabled ? null : addImages,
              icon: const Icon(LucideIcons.imagePlus, size: 18),
              label: Text(strings.emojiPackAddImages),
            ),
            if (error.value case final message?)
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: kDefaultPadding / 4),
                child: Text(message,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            for (final (index, draft) in drafts.value.indexed)
              Padding(
                key: ValueKey((draft.file?.path, draft.url, index)),
                padding: const EdgeInsets.only(top: kDefaultPadding / 2),
                child: Row(
                  spacing: kDefaultPadding / 2,
                  children: [
                    if (draft.file case final file?)
                      Image.file(File(file.path),
                          width: 32,
                          height: 32,
                          cacheWidth: 96,
                          errorBuilder: (_, __, ___) =>
                              const Icon(LucideIcons.imageOff, size: 32))
                    else
                      CustomEmojiImage(CustomEmoji(draft.name, draft.url!),
                          size: 32, showFallback: false),
                    Expanded(
                      child: TextFormField(
                        initialValue: draft.name,
                        enabled: !disabled,
                        autocorrect: false,
                        decoration: InputDecoration(
                            labelText: strings.emojiShortcode, isDense: true),
                        onChanged: (name) {
                          drafts.value = List.of(drafts.value)
                            ..[index] =
                                (name: name, url: draft.url, file: draft.file);
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: strings.remove,
                      onPressed: disabled
                          ? null
                          : () => drafts.value = List.of(drafts.value)
                            ..removeAt(index),
                      icon: const Icon(LucideIcons.x, size: 18),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<String?> _uploadEmoji(XFile source) async {
  const sizeLimit = 2 * 1024 * 1024;
  final extension = p.extension(source.path).toLowerCase();
  var file = File(source.path);
  Directory? directory;
  try {
    if ({'.png', '.jpg', '.jpeg'}.contains(extension)) {
      final buffer = await ui.ImmutableBuffer.fromFilePath(source.path);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          final longest = max(descriptor.width, descriptor.height);
          if (longest > 512) {
            final codec = await descriptor.instantiateCodec(
              targetWidth: max(1, (256 * descriptor.width / longest).round()),
              targetHeight: max(1, (256 * descriptor.height / longest).round()),
            );
            try {
              final frame = await codec.getNextFrame();
              try {
                final bytes = await frame.image
                    .toByteData(format: ui.ImageByteFormat.png);
                if (bytes == null) {
                  return null;
                }
                directory =
                    await Directory.systemTemp.createTemp('yaki_emoji_');
                file = await File(p.join(directory.path, 'emoji.png'))
                    .writeAsBytes(bytes.buffer
                        .asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
              } finally {
                frame.image.dispose();
              }
            } finally {
              codec.dispose();
            }
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
    }
    if (await file.length() > sizeLimit) {
      return null;
    }
    return (await mediaServersCubit.uploadMedia(file: file))['url'];
  } finally {
    await directory?.delete(recursive: true);
  }
}
