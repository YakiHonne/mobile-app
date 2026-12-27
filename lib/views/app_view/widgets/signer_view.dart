import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../logic/smart_widget_app_cubit/mini_app_bridge.dart';
import '../../../utils/utils.dart';
import '../../widgets/dotted_container.dart';
import '../../widgets/modal_sheet_container.dart';

class SignerView extends HookWidget {
  const SignerView({
    super.key,
    required this.request,
    required this.onSign,
    required this.onCancel,
  });

  final MiniAppSignRequest request;
  final Function() onSign;
  final Function() onCancel;

  @override
  Widget build(BuildContext context) {
    final automaticSignIn =
        useState(localDatabaseRepository.getAutomaticSigning());

    return ModalSheetContainer(
      child: AdaptiveDraggableSheet(
        expand: false,
        maxChildSize: 0.85,
        minChildSize: 0.5,
        initialChildSize: 0.85,
        builder: (context, scrollController) => Column(
          children: [
            const ModalBottomSheetHandle(),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(kDefaultPadding / 2),
                children: [
                  SvgPicture.asset(
                    LogosIcons.logoMark,
                    width: 50,
                    height: 50,
                    colorFilter: ColorFilter.mode(
                      Theme.of(context).primaryColorDark,
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(
                    height: kDefaultPadding / 2,
                  ),
                  Text(
                    context.t.signEvent,
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(
                    height: kDefaultPadding / 4,
                  ),
                  Text(
                    context.t.signEventDes,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: Theme.of(context).highlightColor,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(
                    height: kDefaultPadding / 2,
                  ),
                  _site(context),
                  const SizedBox(
                    height: kDefaultPadding / 2,
                  ),
                  _signEventContentContainer(context),
                ],
              ),
            ),
            if (request.canSignAutomatically)
              _automaticSigning(automaticSignIn, context),
            _signButton(context, automaticSignIn),
          ],
        ),
      ),
    );
  }

  Widget _site(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: kDefaultPadding / 4,
      children: [
        Icon(
          LucideIcons.globe,
          size: 16,
          color: Theme.of(context).highlightColor,
        ),
        Flexible(
          child: Text(
            request.site,
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }

  Container _signButton(
      BuildContext context, ValueNotifier<bool> automaticSignIn) {
    return Container(
      height:
          kBottomNavigationBarHeight + MediaQuery.of(context).padding.bottom,
      padding: EdgeInsets.only(
        left: kDefaultPadding / 2,
        right: kDefaultPadding / 2,
        bottom: MediaQuery.of(context).padding.bottom / 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                backgroundBuilder: (_, __, child) => child!,
                backgroundColor: Theme.of(context).cardColor,
                visualDensity: VisualDensity.standard,
              ),
              child: Text(
                context.t.cancel.capitalize(),
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: Theme.of(context).primaryColorDark,
                    ),
              ),
            ),
          ),
          const SizedBox(
            width: kDefaultPadding / 4,
          ),
          Expanded(
            child: TextButton(
              onPressed: () {
                if (request.canSignAutomatically) {
                  localDatabaseRepository
                      .setAutomaticSigning(automaticSignIn.value);
                }
                onSign();
              },
              child: Text(
                request.shouldPublish
                    ? context.t.signPublish.capitalize()
                    : context.t.sign.capitalizeFirst(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  GestureDetector _automaticSigning(
      ValueNotifier<bool> automaticSignIn, BuildContext context) {
    return GestureDetector(
      onTap: () {
        automaticSignIn.value = !automaticSignIn.value;
      },
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: kDefaultPadding / 2,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Theme.of(context).dividerColor,
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Checkbox(
              value: automaticSignIn.value,
              onChanged: (val) {
                automaticSignIn.value = val ?? false;
              },
              activeColor: Theme.of(context).primaryColor,
            ),
            Text(
              context.t.enableAutomaticSigning,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }

  Container _signEventContentContainer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(kDefaultPadding / 2),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).primaryColor,
          width: 0.5,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '{',
              style: TextStyle(
                fontSize: 18,
                color: Theme.of(context).primaryColor,
                fontFamily: 'Courier New',
              ),
            ),
            ...request.preview.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(
                  left: kDefaultPadding,
                  top: kDefaultPadding / 4,
                ),
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '"${entry.key}"',
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                              color: Colors.orange[300], // Keys in orange
                              fontFamily: 'Courier New',
                            ),
                      ),
                      TextSpan(
                        text: ': ',
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                              color: Theme.of(context).highlightColor,
                            ),
                      ),
                      TextSpan(
                        text: '"${entry.value}"',
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                              color: kGreen,
                              fontFamily: 'Courier New',
                            ),
                      ),
                      TextSpan(
                        text: ',',
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                              color: Theme.of(context).highlightColor,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            Padding(
              padding: const EdgeInsets.only(top: kDefaultPadding / 4),
              child: Text(
                '}',
                style: TextStyle(
                  fontSize: 18,
                  color: Theme.of(context).primaryColor,
                  fontFamily: 'Courier New',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
