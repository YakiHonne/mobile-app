import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../common/common_regex.dart';
import '../../common/nostr_features/event_queries.dart';
import '../../common/nostr_features/zap_goals.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/article_model.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../second_reader_cubit/second_reader_cubit.dart';

part 'write_article_state.dart';

class WriteArticleCubit extends Cubit<WriteArticleState> {
  WriteArticleCubit({
    this.article,
  }) : super(
          WriteArticleState(
            content: article?.content ?? '',
            excerpt: article?.summary ?? '',
            isZapSplitEnabled: article?.zapsSplits.isNotEmpty ?? false,
            zapsSplits: article?.zapsSplits ??
                [
                  ZapSplit(
                    pubkey: currentSigner!.getPublicKey(),
                    percentage: 95,
                  ),
                  const ZapSplit(
                    pubkey: yakihonneHex,
                    percentage: 5,
                  ),
                ],
            isSensitive: article?.isSensitive ?? false,
            keywords: article?.hashTags.toSet() ?? {},
            title: article?.title ?? '',
            imageLink: article?.image ?? '',
            isDraft: article?.isDraft ?? false,
            deleteDraft: true,
            forwardedAsDraft: false,
            suggestions: const [],
            tryToLoad: false,
            imetas: const [],
          ),
        ) {
    setSuggestions();

    if (article == null &&
        nostrRepository.userDrafts!.articleDraft.isNotEmpty) {
      loadArticleAutoSaveModel();
    } else {
      articleAutoSaveModel = ArticleAutoSaveModel(
        content: article?.content ?? '',
        title: article?.title ?? '',
        description: article?.summary ?? '',
        isSensitive: article?.isSensitive ?? false,
        tags: article?.hashTags ?? [],
      );
    }
  }

  final Article? article;
  late ArticleAutoSaveModel articleAutoSaveModel;
  bool _isPublishing = false;
  late final String _identifier = article?.identifier ?? randomHexString(16);
  Event? _pendingGoal;
  String? _pendingGoalRelay;
  (String, BigInt, String, int?)? _pendingGoalKey;

  Future<void> loadArticleAutoSaveModel() async {
    articleAutoSaveModel = ArticleAutoSaveModel.fromJson(
      nostrRepository.userDrafts!.articleDraft,
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          content: articleAutoSaveModel.content,
          isSensitive: articleAutoSaveModel.isSensitive,
          title: articleAutoSaveModel.title,
          keywords: articleAutoSaveModel.tags.toSet(),
          excerpt: articleAutoSaveModel.description,
          tryToLoad: !state.tryToLoad,
        ),
      );
    }
  }

  void deleteDraft() {
    nostrRepository.deleteArticleDraft();
    SecondReaderCubit.clearAllPersisted();
    if (!isClosed) {
      emit(
        state.copyWith(
          content: '',
          isSensitive: false,
          title: '',
          keywords: {},
          excerpt: '',
          tryToLoad: !state.tryToLoad,
        ),
      );
    }
  }

  void setZapPropertion({
    required int index,
    required ZapSplit zapSplit,
    required int newPercentage,
  }) {
    final zaps = List<ZapSplit>.from(state.zapsSplits);

    zaps[index] = ZapSplit(
      pubkey: zapSplit.pubkey,
      percentage: newPercentage,
    );
    if (!isClosed) {
      emit(
        state.copyWith(
          zapsSplits: zaps,
        ),
      );
    }
  }

  void addZapSplit(String pubkey) {
    final zaps = List<ZapSplit>.from(state.zapsSplits);
    final doesNotExist =
        zaps.where((element) => element.pubkey == pubkey).toList().isEmpty;

    if (doesNotExist) {
      zaps.add(
        ZapSplit(
          pubkey: pubkey,
          percentage: 1,
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            zapsSplits: zaps,
          ),
        );
      }
    }
  }

  void addImeta(Map<String, String> data) {
    if (!isClosed) {
      emit(
        state.copyWith(
          imetas: List.from(state.imetas)..add(data),
        ),
      );
    }
  }

  void onRemoveZapSplit(String pubkey) {
    if (state.zapsSplits.length > 1) {
      final zaps = List<ZapSplit>.from(state.zapsSplits);
      zaps.removeWhere(
        (element) => element.pubkey == pubkey,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            zapsSplits: zaps,
          ),
        );
      }
    } else {
      BotToastUtils.showError(
        t.zapSplitsMessage.capitalizeFirst(),
      );
    }
  }

  void deleteArticleAutoSaveModel() {
    if (!isClosed) {
      emit(
        state.copyWith(
          content: '',
          isSensitive: false,
          title: '',
          keywords: {},
          excerpt: '',
        ),
      );
    }

    nostrRepository.saveArticleDraft(article: '');

    BotToastUtils.showSuccess(
      t.autoSavedArticleDeleted.capitalizeFirst(),
    );
  }

  void setSuggestions() {
    final Set<String> suggestions = {};
    for (final topic in nostrRepository.topics) {
      suggestions.addAll([topic.topic, ...topic.subTopics]);
      suggestions.addAll(nostrRepository.userTopics);
    }
    if (!isClosed) {
      emit(
        state.copyWith(suggestions: suggestions.toList()),
      );
    }
  }

  void toggleDraftDeletion() {
    if (!isClosed) {
      emit(
        state.copyWith(
          deleteDraft: !state.deleteDraft,
        ),
      );
    }
  }

  void toggleSensitive() {
    if (!isClosed) {
      emit(
        state.copyWith(
          isSensitive: !state.isSensitive,
        ),
      );
    }

    articleAutoSaveModel = articleAutoSaveModel.copyWith(
      isSensitive: state.isSensitive,
    );

    nostrRepository.saveArticleDraft(
      article: articleAutoSaveModel.toJson(),
    );
  }

  void toggleZapsSplits() {
    if (!isClosed) {
      emit(
        state.copyWith(
          isZapSplitEnabled: !state.isZapSplitEnabled,
        ),
      );
    }
  }

  void setTitleText(String title) {
    if (!isClosed) {
      emit(
        state.copyWith(
          title: title,
        ),
      );
    }

    articleAutoSaveModel = articleAutoSaveModel.copyWith(
      title: title,
    );

    nostrRepository.saveArticleDraft(
      article: articleAutoSaveModel.title.trim().isEmpty &&
              articleAutoSaveModel.content.trim().isEmpty
          ? ''
          : articleAutoSaveModel.toJson(),
    );
  }

  void setContentText(String content) {
    if (!isClosed) {
      emit(
        state.copyWith(
          content: content,
        ),
      );
    }

    articleAutoSaveModel = articleAutoSaveModel.copyWith(
      content: content,
    );

    nostrRepository.saveArticleDraft(
      article: articleAutoSaveModel.toJson(),
    );
  }

  void setDescription(String description) {
    if (!isClosed) {
      emit(
        state.copyWith(excerpt: description),
      );
    }

    articleAutoSaveModel = articleAutoSaveModel.copyWith(
      description: description,
    );

    nostrRepository.saveArticleDraft(
      article: articleAutoSaveModel.toJson(),
    );
  }

  void setImage(String image) {
    if (!isClosed) {
      emit(
        state.copyWith(
          imageLink: image,
        ),
      );
    }
  }

  void deleteImage() {
    if (!isClosed) {
      emit(
        state.copyWith(
          imageLink: '',
        ),
      );
    }
  }

  void setContentKeywords() {
    final matches = hashtagsRegExp.allMatches(state.content).toList();
    if (matches.isNotEmpty) {
      final keywords = {
        ...state.keywords,
        ...matches.map(
          (e) => e.group(1)!,
        )
      };
      if (!isClosed) {
        emit(
          state.copyWith(
            keywords: keywords,
          ),
        );
      }
    }
  }

  void addKeyword(String keyword) {
    if (!state.keywords.contains(keyword.trim())) {
      final keywords = {...state.keywords, keyword.trim()};

      if (!isClosed) {
        emit(
          state.copyWith(
            keywords: keywords,
          ),
        );
      }

      articleAutoSaveModel = articleAutoSaveModel.copyWith(
        tags: keywords.toList(),
      );

      nostrRepository.saveArticleDraft(
        article: articleAutoSaveModel.toJson(),
      );
    }
  }

  void deleteKeyword(String keyword) {
    if (state.keywords.contains(keyword)) {
      final keywords = Set<String>.from(state.keywords)..remove(keyword);

      if (!isClosed) {
        emit(
          state.copyWith(
            keywords: keywords,
          ),
        );
      }

      articleAutoSaveModel = articleAutoSaveModel.copyWith(
        tags: keywords.toList(),
      );

      nostrRepository.saveArticleDraft(
        article: articleAutoSaveModel.toJson(),
      );
    }
  }

  Future<void> setArticle({
    required bool isDraft,
    required Function(Article?) onSuccess,
    required EventSigner signer,
    bool removeZapGoal = false,
    ZapGoalDraft? zapGoal,
  }) async {
    if (_isPublishing) {
      return;
    }
    _isPublishing = true;
    final cancel = BotToastUtils.showLoading();

    try {
      final version = await articleVersionForEdit(signer, isDraft: isDraft);
      final existingGoalTags = version.tags;
      if (isClosed) {
        return;
      }

      final relayList = currentUserRelayList.urls.toList();
      final goalTags = [...existingGoalTags];
      final changeGoal = !isDraft && (removeZapGoal || zapGoal != null);
      if (changeGoal) {
        goalTags.clear();
      }
      if (!isDraft && zapGoal != null) {
        final goalTag = await _publishGoal(zapGoal, signer);
        if (goalTag == null || isClosed) {
          return;
        }
        goalTags.add(goalTag);
      }
      final content = sanitizeContent(state.content);

      final eventTags = <List<String>>[
        getClientTag(),
        ['d', _identifier],
        ['image', state.imageLink],
        ['title', state.title],
        ['summary', state.excerpt],
        ...goalTags,
        [
          'published_at',
          if (article != null)
            article!.publishedAt.toSecondsSinceEpoch().toString()
          else
            currentUnixTimestampSeconds().toString(),
        ],
        if (state.isSensitive) ...[
          ['content-warning', ''],
          ['L', 'content-warning']
        ],
        ...state.keywords.map((tag) => ['t', tag]),
        if (state.isZapSplitEnabled)
          ...state.zapsSplits.map(
            (e) => [
              'zap',
              e.pubkey,
              mandatoryRelays.first,
              e.percentage.toString(),
            ],
          ),
      ];

      for (final imeta in state.imetas) {
        if (imeta['url'] != null &&
            (content.contains(imeta['url']!) ||
                state.imageLink == imeta['url'])) {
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

          eventTags.add(imetaTag);
        }
      }

      final now = currentUnixTimestampSeconds();
      final event = await Event.genEvent(
        content: content,
        createdAt: version.timestamp >= now ? version.timestamp + 1 : now,
        kind: isDraft ? EventKind.LONG_FORM_DRAFT : EventKind.LONG_FORM,
        signer: signer,
        tags: eventTags,
      );

      if (event == null) {
        return;
      }

      final isSuccessful = await NostrFunctionsRepository.sendEvent(
        event: event,
        relays:
            changeGoal && relayList.isEmpty ? featureWriteRelays() : relayList,
        setProgress: true,
        relyOnUnsentEvents: !changeGoal,
      );

      if (isSuccessful) {
        if (changeGoal) {
          for (final tag in existingGoalTags) {
            if (!goalTags.any((goal) => goal[1] == tag[1])) {
              unawaited(ZapGoals.delete(tag[1], signer, tag.skip(2)).then((ok) {
                if (!ok) {
                  BotToastUtils.showUnreachableRelaysError();
                }
              }).catchError((Object error) {
                lg.w('Could not delete article zap goal: $error');
              }));
            }
          }
        }
        nostrRepository.refreshSelfArticlesController.add(true);
        nostrRepository.saveArticleDraft(
          article: '',
        );
        BotToastUtils.showSuccess(
          t.articlePublished.capitalizeFirst(),
        );
        onSuccess.call(!isDraft ? Article.fromEvent(event) : null);
      } else {
        BotToastUtils.showUnreachableRelaysError();
      }

      if (isSuccessful &&
          article != null &&
          article!.isDraft &&
          !isDraft &&
          state.deleteDraft) {
        deleteArticle(
          article!.id,
          () {},
        );
      }
    } catch (e) {
      BotToastUtils.showError(
        t.errorAddingArticle.capitalizeFirst(),
      );
    } finally {
      _isPublishing = false;
      cancel.call();
    }
  }

  Future<({List<List<String>> tags, int timestamp})> articleVersionForEdit(
    EventSigner signer, {
    required bool isDraft,
  }) async {
    final original = article;
    if (original == null || original.pubkey != signer.getPublicKey()) {
      return (tags: const <List<String>>[], timestamp: 0);
    }
    final timestamp = original.createdAt.toSecondsSinceEpoch();
    if (isDraft) {
      return (tags: original.goalTags, timestamp: timestamp);
    }

    final hints = {...original.relays};
    try {
      hints.addAll(await getEventSeenOnRelays(
        id: original.id,
        isReplaceable: false,
      ));
    } catch (error) {
      lg.w('Could not load article relay hints: $error');
    }
    try {
      final result = await loadLatestEvent(
        kind: EventKind.LONG_FORM,
        pubkey: original.pubkey,
        identifier: original.identifier,
        relays: featureRelays(hints),
      );
      final remote = result.event;
      if (remote != null &&
          (original.isDraft ||
              remote.createdAt > timestamp ||
              (remote.createdAt == timestamp &&
                  remote.id.compareTo(original.id) <= 0))) {
        return (
          tags: remote.tags
              .where((tag) => tag.length >= 2 && tag.first == 'goal')
              .toList(),
          timestamp: remote.createdAt,
        );
      }
    } catch (error) {
      lg.w('Could not refresh article goal tags: $error');
    }
    return (tags: original.goalTags, timestamp: timestamp);
  }

  Future<List<String>?> _publishGoal(
    ZapGoalDraft draft,
    EventSigner signer,
  ) async {
    final pubkey = signer.getPublicKey();
    if (!ZapGoals.canCreate(draft.sats, pubkey)) {
      BotToastUtils.showError(t.zapGoalUpgrade);
      return null;
    }
    final key = (pubkey, draft.sats, draft.description, draft.closedAt);
    if (_pendingGoalKey != key) {
      final metadata = pubkey == currentSigner?.getPublicKey()
          ? nostrRepository.currentMetadata
          : await nc.db.loadMetadata(pubkey);
      if (metadata == null || !await ZapGoals.hasCompatibleWallet(metadata)) {
        BotToastUtils.showError(t.zapGoalWalletRequired);
        return null;
      }
      _pendingGoal = await ZapGoals.sign(
        draft,
        signer,
        featureWriteRelays(),
        articleAddress: '${EventKind.LONG_FORM}:$pubkey:$_identifier',
      );
      _pendingGoalKey = key;
      _pendingGoalRelay = null;
    }
    final goal = _pendingGoal;
    if (goal == null) {
      _pendingGoalKey = null;
      BotToastUtils.showError(t.errorGeneratingEvent.capitalizeFirst());
      return null;
    }
    _pendingGoalRelay ??= await NostrFunctionsRepository.sendEventToRelay(
      event: goal,
      relays: ZapGoal.parse(goal)?.relays ?? featureWriteRelays(),
    );
    if (_pendingGoalRelay == null) {
      BotToastUtils.showUnreachableRelaysError();
      return null;
    }
    return ['goal', goal.id, _pendingGoalRelay!];
  }

  Future<void> deleteArticle(
    String eventId,
    Function() onSuccess,
  ) async {
    final isSuccessful = await NostrFunctionsRepository.deleteEvent(
      eventId: eventId,
    );

    if (isSuccessful) {
      onSuccess.call();
    }
  }
}
