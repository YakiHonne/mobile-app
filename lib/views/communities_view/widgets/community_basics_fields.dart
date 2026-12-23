import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../common/media_handler/media_handler.dart';
import '../../../utils/utils.dart';
import '../../widgets/common_thumbnail.dart';
import '../../widgets/dotted_container.dart';

class CommunityBasicsFields extends HookWidget {
  const CommunityBasicsFields({
    super.key,
    required this.initialName,
    required this.initialAbout,
    required this.picture,
    required this.banner,
    required this.onName,
    required this.onAbout,
    required this.onPicture,
    required this.onBanner,
  });

  static const double _bannerHeight = 124;
  static const double _pictureSize = 72;

  final String initialName;
  final String initialAbout;
  final String picture;
  final String banner;
  final ValueChanged<String> onName;
  final ValueChanged<String> onAbout;
  final ValueChanged<String> onPicture;
  final ValueChanged<String> onBanner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = useTextEditingController(text: initialName);
    final about = useTextEditingController(text: initialAbout);
    final uploading = useState<String?>(null);

    Future<void> pick(String target, ValueChanged<String> onUploaded) async {
      if (uploading.value != null) {
        return;
      }
      final file = await MediaHandler.selectMedia(MediaType.image);
      if (file == null || !context.mounted) {
        return;
      }
      uploading.value = target;
      final result = await MediaHandler.uploadMediaWithData(file);
      if (!context.mounted) {
        return;
      }
      uploading.value = null;
      final url = result['url'] ?? '';
      if (url.isNotEmpty) {
        onUploaded(url);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _bannerHeight + _pictureSize / 2,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: _bannerHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(pick('banner', onBanner)),
                  child: _banner(
                    context,
                    isUploading: uploading.value == 'banner',
                  ),
                ),
              ),
              PositionedDirectional(
                start: kDefaultPadding,
                bottom: 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(pick('picture', onPicture)),
                  child: _picture(
                    theme,
                    isUploading: uploading.value == 'picture',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kDefaultPadding),
        _label(theme, context.t.name.capitalizeFirst()),
        TextField(
          controller: name,
          onChanged: onName,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: kDefaultPadding / 1.5),
        _label(theme, context.t.cmAbout),
        TextField(
          controller: about,
          onChanged: onAbout,
          textCapitalization: TextCapitalization.sentences,
          keyboardType: TextInputType.multiline,
          minLines: 3,
          maxLines: 6,
        ),
        const SizedBox(height: kDefaultPadding / 2),
        Text(
          context.t.cmPicturesNote,
          style: theme.textTheme.labelMedium!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      ],
    );
  }

  Widget _label(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(bottom: kDefaultPadding / 4),
        child: Text(
          text,
          style: theme.textTheme.labelMedium!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      );

  Widget _banner(BuildContext context, {required bool isUploading}) {
    final theme = Theme.of(context);
    if (banner.isNotEmpty && !isUploading) {
      return CommonThumbnail(
        image: banner,
        width: double.infinity,
        height: _bannerHeight,
        radius: kDefaultPadding / 1.25,
        isRound: true,
      );
    }
    return DottedBorder(
      color: theme.highlightColor,
      strokeWidth: 0.5,
      borderType: BorderType.rRect,
      radius: const Radius.circular(kDefaultPadding / 1.25),
      dashPattern: const [4, 4],
      padding: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        height: _bannerHeight,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        ),
        child: isUploading
            ? SpinKitCircle(color: theme.primaryColorDark, size: 24)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: kDefaultPadding / 4,
                children: [
                  Icon(LucideIcons.imagePlus, color: theme.highlightColor),
                  Text(
                    context.t.cmAddBanner,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _picture(ThemeData theme, {required bool isUploading}) => Container(
        width: _pictureSize,
        height: _pictureSize,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            theme.cardColor,
            theme.scaffoldBackgroundColor,
          ),
          borderRadius: BorderRadius.circular(kDefaultPadding),
          border: Border.all(color: theme.scaffoldBackgroundColor, width: 3),
        ),
        child: isUploading
            ? SpinKitCircle(color: theme.primaryColorDark, size: 20)
            : picture.isEmpty
                ? Icon(LucideIcons.camera, color: theme.primaryColorDark)
                : CommonThumbnail(
                    image: picture,
                    width: _pictureSize,
                    height: _pictureSize,
                    isPfp: true,
                  ),
      );
}
