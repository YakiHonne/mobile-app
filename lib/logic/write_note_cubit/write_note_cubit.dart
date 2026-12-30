// ignore_for_file: public_member_api_docs, sort_constructors_first

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/schedule_dvm_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../common/nostr_features/custom_emojis.dart';
import '../../common/notifications/notification_topics.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/article_model.dart';
import '../../models/curation_model.dart';
import '../../models/detailed_note_model.dart';
import '../../models/flash_news_model.dart';
import '../../models/smart_widgets_components.dart';
import '../../models/unpaid_note.dart';
import '../../models/video_model.dart';
import '../../repositories/http_functions_repository.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../../views/write_note_view/write_note_view.dart';

part 'write_note_state.dart';

class WriteNoteCubit extends Cubit<WriteNoteState> {
  WriteNoteCubit(
    BaseEventModel? quotedNote, {
    required bool isMention,
    required bool isQuote,
  }) : super(
          WriteNoteState(
            medias: const [],
            imetas: const [],
            isQuotedContentAvailable: quotedNote != null,
            quotedContent: quotedNote,
            isMention: isMention,
            isQuote: isQuote,
          ),
        );

  static const _statusAttempts = 3;
  static const _statusRetryDelay = Duration(seconds: 1);

  Event? toBeSubmittedEvent;
  DateTime? scheduledPaid;
  List<String>? relays;

  /// Identifies the in-flight SSE verification; superseded runs (reset or
  /// restarted) are detected by identity and their results discarded.
  CancelToken _verificationToken = CancelToken();

  void addImage(List<Map<String, String>> mediaData) {
    if (!isClosed) {
      final links = mediaData.map((e) => e['url'] ?? '').toList();
      emit(
        state.copyWith(
          medias: List.from(state.medias)..addAll(links),
          imetas: List.from(state.imetas)..addAll(mediaData),
        ),
      );
    }
  }

  void removeImage(int index) {
    if (!isClosed) {
      emit(
        state.copyWith(
          medias: List.from(state.medias)..removeAt(index),
          imetas: List.from(state.imetas)..removeAt(index),
        ),
      );
    }
  }

  void removeQuotedNote() {
    if (!isClosed) {
      emit(
        state.copyWith(
          isQuotedContentAvailable: false,
        ),
      );
    }
  }

  final _customEmojis = <String, CustomEmoji>{};

  Future<List<CustomEmoji>> _resolveCustomEmojis(
    String content,
    EventSigner signer, {
    Duration? loadTimeout,
  }) async {
    final typed = CustomEmoji.shortcodesIn(content)
      ..removeAll(_customEmojis.keys);
    final matches = <CustomEmoji>[];
    if (typed.isNotEmpty) {
      try {
        final pubkey = signer.getPublicKey();
        final cached = CustomEmojiRepository.cachedLibrary(pubkey);
        final loadFuture = cached != null
            ? Future.value(cached)
            : CustomEmojiRepository.load(pubkey);
        final library = loadTimeout == null
            ? await loadFuture
            : await loadFuture.timeout(loadTimeout);
        for (final emoji in CustomEmojiRepository.loadedEmojis(library)) {
          if (typed.remove(emoji.shortcode)) {
            matches.add(emoji);
          }
        }
      } catch (_) {
        // The draft can still be previewed/published with the emojis selected in it.
      }
    }
    return [...matches, ..._customEmojis.values];
  }

  Future<Iterable<List<String>>> _emojiTags(
      String content, EventSigner signer) async {
    return CustomEmoji.usedTags(
      content,
      await _resolveCustomEmojis(content, signer),
    );
  }

  Future<Map<String, String>> previewEmojis(
    String content,
    EventSigner signer,
  ) async {
    final resolved = await _resolveCustomEmojis(
      content,
      signer,
      loadTimeout: const Duration(seconds: 2),
    );
    final used = CustomEmoji.shortcodesIn(content);
    return {
      for (final emoji in resolved)
        if (used.contains(emoji.shortcode)) emoji.shortcode: emoji.image,
    };
  }

  CustomEmoji addCustomEmoji(CustomEmoji emoji) {
    final entry = emoji.withAvailableShortcode({
      for (final selected in _customEmojis.values)
        selected.shortcode: selected.image,
    });
    _customEmojis[entry.shortcode] = entry;
    return entry;
  }

  Future<void> postNote({
    required String content,
    required Function(Event) onSuccess,
    required bool isPaid,
    required bool useSourceRelay,
    required EventSigner signer,
    required Function() onPaymentProcess,
    Map<String, dynamic>? replyContent,
    String? selectedExternalRelay,
    DateTime? scheduled,
  }) async {
    toBeSubmittedEvent = null;
    final ae = state.quotedContent;

    if (content.trim().isEmpty && !state.isQuotedContentAvailable) {
      BotToastUtils.showError(
        t.writeValidNote.capitalizeFirst(),
      );
      return;
    }

    final relay = selectedExternalRelay ??
        (useSourceRelay ? appSettingsManagerCubit.getNoteSourceRelay() : null);

    String updatedContent = content;
    final pTags = <String>[];
    final mentions = getPtags(content);

    List<List<String>>? replyData;

    if (replyContent != null) {
      if (replyContent['pTags'] != null) {
        pTags.addAll(
          (replyContent['pTags'] as List<String>?)?.where(
                (element) => element.isNotEmpty,
              ) ??
              [],
        );
      }

      final rPubkey = replyContent['pubkey'];

      if (rPubkey != null &&
          (rPubkey as String).isNotEmpty &&
          rPubkey != signer.getPublicKey()) {
        pTags.add(rPubkey);
      }

      if (replyContent['replyData'] != null) {
        replyData = replyContent['replyData'];
      }
    }

    String? qTag;

    if (state.isQuotedContentAvailable && state.isQuote) {
      qTag = getBaseEventModelId(ae!);

      updatedContent = '$updatedContent \nnostr:${ae.getScheme()}';

      if (!pTags.contains(ae.pubkey)) {
        pTags.add(ae.pubkey);
      }
    }

    updatedContent = sanitizeContent(updatedContent);

    final hashtags = getTtags(content);

    final nadresses = getNaddr(content);

    bool hasSmartWidget = false;

    for (final naddr in nadresses) {
      if (naddr.pubkey.isNotEmpty) {
        pTags.add(naddr.pubkey);
      }

      if (naddr.kind == EventKind.SMART_WIDGET_ENH) {
        hasSmartWidget = true;
      }
    }

    pTags.removeWhere(
      (p) => mentions.contains(p),
    );

    final tags = [
      getClientTag(),
      if (relay != null && useSourceRelay) ['-'],
      if (qTag != null) ['q', qTag],
      if (hasSmartWidget) ['l', 'smart-widget'],
      if (pTags.isNotEmpty) ...pTags.map((p) => ['p', p]),
      if (mentions.isNotEmpty) ...mentions.map((m) => ['p', m, '', 'mention']),
      if (hashtags.isNotEmpty) ...hashtags.map((t) => ['t', t.split('#')[1]]),
      if (nadresses.isNotEmpty)
        ...Nip33.coordinatesToTagsWithMentions(nadresses),
      if (replyData != null) ...replyData,
      if (isPaid) [FN_SEARCH_KEY, FN_SEARCH_VALUE],
    ];

    for (final imeta in state.imetas) {
      if (imeta['url'] != null &&
          (state.medias.contains(imeta['url']) ||
              updatedContent.contains(imeta['url']!))) {
        final imetaTag = <String>['imeta'];

        imeta.forEach((key, value) {
          if (value.isNotEmpty) {
            if (key == 'url' ||
                key == 'm' ||
                key == 'x' ||
                key == 'size' ||
                key == 'dim' ||
                key == 'blurhash' ||
                key == 'duration') {
              imetaTag.add('$key $value');
            }
          }
        });

        tags.add(imetaTag);
      }
    }

    const kind = EventKind.TEXT_NOTE;

    final cancel = BotToastUtils.showLoading();

    try {
      final event = await Event.genEvent(
        kind: kind,
        tags: [...tags, ...await _emojiTags(updatedContent, signer)],
        content: updatedContent,
        signer: signer,
        createdAt: scheduled?.toSecondsSinceEpoch() ?? 0,
      );

      if (event == null) {
        BotToastUtils.showError(
          t.errorGeneratingEvent.capitalizeFirst(),
        );
        return;
      }

      final isFree = subscriptionCubit.isPremium &&
          event.pubkey == currentSigner?.getPublicKey();
      if (!isPaid || isFree) {
        await sendEventAndVerify(
          event: event,
          onSuccess: onSuccess,
          replyContent: replyContent,
          relay: relay,
          scheduled: scheduled,
        );
      } else {
        toBeSubmittedEvent = event;
        scheduledPaid = scheduled;
        relays = relay != null ? [relay] : null;

        localDatabaseRepository.saveUnpaidNote(
          signer.getPublicKey(),
          UnpaidNote(event: event, relays: relays),
        );

        onPaymentProcess.call();
      }
    } catch (e, stack) {
      lg.e('postNote failed: $e\n$stack');
    } finally {
      cancel.call();
    }
  }

  Future<void> sendEventAndVerify({
    required Event event,
    Function(Event)? onSuccess,
    Map<String, dynamic>? replyContent,
    String? relay,
    DateTime? scheduled,
  }) async {
    String? pubkey;
    if (state.isQuotedContentAvailable) {
      pubkey = state.quotedContent!.pubkey;
    }

    if (replyContent != null) {
      pubkey = replyContent['pubkey'];
    }

    final relays = relay != null
        ? [relay]
        : pubkey != null
            ? await broadcastRelays(pubkey)
            : currentUserRelayList.writes;

    if (relays.isEmpty) {
      BotToastUtils.showError(
        t.setOutboxRelays.capitalizeFirst(),
      );
      return;
    }

    bool isSuccessful;

    if (scheduled != null) {
      isSuccessful = await submitEventScheduled(
        event: event,
        relays: relays,
      );
    } else {
      isSuccessful = await NostrFunctionsRepository.sendEvent(
        event: event,
        relays: relays,
        setProgress: true,
        destinationPubkey: pubkey,
      );
    }

    if (isSuccessful) {
      BotToastUtils.showSuccess(
        scheduled != null
            ? t.noteScheduled.capitalizeFirst()
            : t.notePublished.capitalizeFirst(),
      );
      resetDraft(replyContent);
      if (replyContent != null && scheduled == null) {
        NotificationTopics.askLater();
      }
      onSuccess?.call(event);
    } else {
      BotToastUtils.showError(
        t.errorSendingEvent.capitalizeFirst(),
      );
    }
  }

  void resetDraft(Map<String, dynamic>? replyContent) {
    if (replyContent != null) {
      final replyId = getReplyId(replyContent);
      if (replyId != null) {
        nostrRepository.deleteNoteReplyDraft(id: replyId);
      }
    } else {
      nostrRepository.deleteNoteDraft();
    }
  }

  Future<void> verifyAndPublish() async {
    if (toBeSubmittedEvent == null ||
        state.verification == PaidNoteVerification.verifying ||
        state.verification == PaidNoteVerification.publishing) {
      return;
    }

    _verificationToken = CancelToken();
    final token = _verificationToken;

    emit(state.copyWith(
      verification: PaidNoteVerification.verifying,
      paymentStatus: '',
    ));

    final note = toBeSubmittedEvent!;
    final hasPayment = await HttpFunctionsRepository.waitForPaidNotePayment(
      note.id,
      cancelToken: token,
      onEvent: (status) {
        if (!isClosed &&
            identical(token, _verificationToken) &&
            state.verification == PaidNoteVerification.verifying) {
          emit(state.copyWith(paymentStatus: status));
        }
      },
    );
    final isChecked = hasPayment && await _isPaidByAuthor(note, token);

    // A reset or a newer run superseded this one — drop the stale result.
    if (!identical(token, _verificationToken)) {
      return;
    }

    if (!isChecked) {
      if (!isClosed) {
        emit(state.copyWith(
          verification: PaidNoteVerification.awaitingConfirm,
        ));
      }
      return;
    }

    await publishVerifiedNote();
  }

  Future<bool> _isPaidByAuthor(Event note, CancelToken token) async {
    for (var attempt = 0; attempt < _statusAttempts; attempt++) {
      if (attempt > 0) {
        await Future<void>.delayed(_statusRetryDelay);
      }
      if (!identical(token, _verificationToken)) {
        return false;
      }
      final isPaid = await HttpFunctionsRepository.getPaidNoteStatus(
        (id: note.id, pubkey: note.pubkey),
      );
      if (isPaid) {
        return true;
      }
    }
    return false;
  }

  /// Cancels any in-flight SSE wait and clears the verification state. Used
  /// when the user backs out of a payment view or closes the sheet.
  void resetVerification() {
    if (state.verification == PaidNoteVerification.publishing ||
        state.verification == PaidNoteVerification.published) {
      return;
    }

    _verificationToken = CancelToken();

    if (!isClosed &&
        (state.verification == PaidNoteVerification.verifying ||
            state.verification == PaidNoteVerification.awaitingConfirm ||
            state.paymentStatus.isNotEmpty)) {
      emit(state.copyWith(
        verification: PaidNoteVerification.idle,
        paymentStatus: '',
      ));
    }
  }

  /// Broadcasts [toBeSubmittedEvent] after a confirmed payment. Shared by the
  /// `paid` the note is published; otherwise the user is told the invoice is
  /// still unpaid and the fallback stays on screen.
  Future<void> checkPaymentStatus() async {
    if (toBeSubmittedEvent == null ||
        state.verification == PaidNoteVerification.verifying ||
        state.verification == PaidNoteVerification.publishing) {
      return;
    }

    final hasPayment = state.paymentStatus == 'paid';
    emit(state.copyWith(
      verification: PaidNoteVerification.verifying,
      paymentStatus: hasPayment ? 'paid' : '',
    ));

    final isPaid = await HttpFunctionsRepository.getPaidNoteStatus(
      (id: toBeSubmittedEvent!.id, pubkey: toBeSubmittedEvent!.pubkey),
    );

    if (!isPaid) {
      if (!isClosed) {
        if (!hasPayment) {
          BotToastUtils.showError(
            t.invoiceNotPayed.capitalizeFirst(),
          );
        }
        emit(state.copyWith(
          verification: PaidNoteVerification.awaitingConfirm,
        ));
      }
      return;
    }

    await publishVerifiedNote();
  }

  /// Broadcasts [toBeSubmittedEvent] after a confirmed payment. Shared by the
  /// lightning (SSE) and points paths.
  Future<void> publishVerifiedNote() async {
    if (toBeSubmittedEvent == null) {
      return;
    }

    if (!isClosed) {
      emit(state.copyWith(verification: PaidNoteVerification.publishing));
    }

    final rs = relays ?? currentUserRelayList.writes;

    bool isSuccessful;
    if (scheduledPaid != null) {
      isSuccessful = await submitEventScheduled(
        event: toBeSubmittedEvent!,
        relays: rs,
      );
    } else {
      isSuccessful = await NostrFunctionsRepository.sendEvent(
        event: toBeSubmittedEvent!,
        relays: rs,
        setProgress: true,
      );
    }

    if (isClosed) {
      return;
    }

    if (isSuccessful) {
      localDatabaseRepository.removeUnpaidNote(
        toBeSubmittedEvent!.pubkey,
        toBeSubmittedEvent!.id,
      );

      resetDraft(null);
      emit(state.copyWith(verification: PaidNoteVerification.published));
    } else {
      BotToastUtils.showError(
        t.errorSendingEvent.capitalizeFirst(),
      );
      emit(state.copyWith(
        verification: PaidNoteVerification.awaitingConfirm,
      ));
    }
  }

  // Redeems points then publishes — no invoice/SSE check needed.
  Future<void> redeemPointsAndPublish(
    Function(String) onError,
  ) async {
    if (toBeSubmittedEvent == null ||
        state.verification == PaidNoteVerification.publishing) {
      return;
    }

    try {
      final redeemed = await HttpFunctionsRepository.publishPaidNoteWithPoints(
          toBeSubmittedEvent!.id);
      lg.i(redeemed);
      if (!redeemed) {
        onError(t.points_insufficient);
        return;
      }

      unawaited(pointsManagementCubit.getCurrenUserStats());

      await publishVerifiedNote();
    } on DioException catch (e) {
      onError(
        (e.response?.data as Map<String, dynamic>?)?['message'] as String? ??
            t.points_insufficient,
      );
    }
  }

  Future<bool> submitEventScheduled({
    required Event event,
    required List<String> relays,
  }) async {
    final signer = currentSigner;

    if (signer == null) {
      return false;
    }

    final result = await NostrFunctionsRepository.scheduleDvm
        .schedule(
      signer: signer,
      event: event,
      relays: relays,
    )
        .timeout(
      const Duration(seconds: 60),
      onTimeout: () {
        lg.e('schedule timed out after 60s');
        return const ScheduleDvmResult(ScheduleDvmStatus.unavailable);
      },
    );

    return result.isSuccess;
  }

  Future<void> postComment({
    required String content,
    required EventSigner signer,
    Map<String, dynamic>? replyContent,
    String? relay,
    DateTime? scheduled,
    Function(Event)? onSuccess,
  }) async {
    final t = nostrRepository.currentContext().t;
    final ae = state.quotedContent;
    if (ae == null) {
      return;
    }

    final updatedContent = sanitizeContent(content);

    final tags = <List<String>>[
      getClientTag(),
    ];

    // NIP-22 tags
    String? rootId;
    String? rootAddress;
    int? rootKind;
    String? rootPubkey;

    String? parentId;
    String? parentAddress;
    int? parentKind;
    String? parentPubkey;

    final pTags = <String>[];

    if (ae is DetailedNoteModel) {
      rootId = ae.rootId;
      rootAddress = ae.rootAddress;
      rootKind = ae.rootKind;
      rootPubkey = ae.rootPubkey;

      parentId = ae.id;
      parentKind = ae.kind;
      parentPubkey = ae.pubkey;
    } else {
      rootId = ae.id;
      rootPubkey = ae.pubkey;

      if (ae is Article) {
        rootKind = EventKind.LONG_FORM;
        rootAddress = '$rootKind:${ae.pubkey}:${ae.identifier}';
      } else if (ae is VideoModel) {
        rootKind = ae.kind;
        rootAddress = '${ae.kind}:${ae.pubkey}:${ae.identifier}';
      } else if (ae is Curation) {
        rootKind = ae.kind;
        rootAddress = '${ae.kind}:${ae.pubkey}:${ae.identifier}';
      } else if (ae is SmartWidget) {
        rootKind = EventKind.SMART_WIDGET_ENH;
        rootAddress = ae.aTag();
      }

      parentAddress = rootAddress;
      parentId = rootId;
      parentKind = rootKind;
      parentPubkey = rootPubkey;
    }

    if (rootAddress != null) {
      tags.add(['A', rootAddress, '']);
    } else if (rootId != null) {
      tags.add(['E', rootId, '', rootPubkey ?? '']);
    }

    if (rootKind != null) {
      tags.add(['K', rootKind.toString()]);
    }
    if (rootPubkey != null) {
      tags.add(['P', rootPubkey, '']);
    }

    if (parentAddress != null) {
      tags.add(['a', parentAddress, '']);
    }

    tags.add(['e', parentId, '', parentPubkey]);

    if (parentKind != null) {
      tags.add(['k', parentKind.toString()]);
    }

    if (parentPubkey != currentSigner!.getPublicKey()) {
      pTags.add(parentPubkey);
    }

    final hashtags = getTtags(content);
    final nadresses = getNaddr(content);
    String? qTag;
    bool hasSmartWidget = false;

    if (state.isQuotedContentAvailable) {
      qTag = getBaseEventModelId(ae);
    }

    for (final naddr in nadresses) {
      if (naddr.kind == EventKind.SMART_WIDGET_ENH) {
        hasSmartWidget = true;
      }
    }

    if (qTag != null &&
        qTag != rootAddress &&
        qTag != rootId &&
        qTag != parentAddress &&
        qTag != parentId) {
      tags.add(['q', qTag]);
    }

    if (hasSmartWidget) {
      tags.add(['l', 'smart-widget']);
    }

    if (hashtags.isNotEmpty) {
      tags.addAll(hashtags.map((t) => ['t', t.split('#')[1]]));
    }

    if (nadresses.isNotEmpty) {
      tags.addAll(Nip33.coordinatesToTagsWithMentions(nadresses));
    }

    final mentions = getPtags(content);

    if (replyContent != null && replyContent['pTags'] != null) {
      pTags.addAll(((replyContent['pTags'] as List<String>?)
                  ?.where((e) => e.isNotEmpty) ??
              [])
          .toList());
    }

    pTags.removeWhere(
      (p) => mentions.contains(p),
    );

    if (pTags.isNotEmpty) {
      tags.addAll(pTags.map((p) => ['p', p]));
    }

    if (mentions.isNotEmpty) {
      tags.addAll(mentions.map((m) => ['p', m, '', 'mention']));
    }

    for (final imeta in state.imetas) {
      if (imeta['url'] != null &&
          (state.medias.contains(imeta['url']) ||
              updatedContent.contains(imeta['url']!))) {
        final imetaTag = <String>['imeta'];
        imeta.forEach((key, value) {
          if (value.isNotEmpty &&
              (key == 'url' ||
                  key == 'm' ||
                  key == 'x' ||
                  key == 'size' ||
                  key == 'dim' ||
                  key == 'blurhash' ||
                  key == 'duration')) {
            imetaTag.add('$key $value');
          }
        });
        tags.add(imetaTag);
      }
    }

    final cancel = BotToastUtils.showLoading();

    final event = await Event.genEvent(
      kind: EventKind.COMMENT,
      tags: [...tags, ...await _emojiTags(updatedContent, signer)],
      content: updatedContent,
      signer: signer,
      createdAt: scheduled?.toSecondsSinceEpoch() ?? 0,
    );

    if (event == null) {
      BotToastUtils.showError(t.errorGeneratingEvent.capitalizeFirst());
      cancel.call();
      return;
    }

    lg.i(event.toJson());

    await sendEventAndVerify(
      event: event,
      onSuccess: onSuccess,
      replyContent: replyContent,
      relay: relay,
      scheduled: scheduled,
    );

    cancel.call();
  }
}
