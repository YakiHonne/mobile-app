import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/static_properties.dart';

import '../../globals.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/detailed_note_model.dart';
import '../../repositories/localdatabase_repository.dart' show prefs;
import 'nspam_feature_extractor.dart';
import 'nspam_model_worker.dart';
import 'nspam_trust.dart';

/// A reversible partition of a thread's replies by the local nspam score.
class NSpamReplyPartition {
  const NSpamReplyPartition({
    required this.visibleReplies,
    required this.potentialSpamReplies,
  });

  final List<DetailedNoteModel> visibleReplies;
  final List<DetailedNoteModel> potentialSpamReplies;
}

class NSpamNote extends NSpamNoteInput {
  const NSpamNote({
    required this.id,
    required this.pubkey,
    required super.content,
    required super.tags,
    required super.createdAt,
  });

  final String id;
  final String pubkey;
}

/// Applies account-local spam settings and scores cached author histories.
///
/// The model runs in a background isolate. Its only inputs are the received
/// notes and the author's notes in the local Nostr database; no content is sent
/// elsewhere.
class NSpamSafetyService extends ChangeNotifier {
  NSpamSafetyService._();

  static final NSpamSafetyService instance = NSpamSafetyService._();

  static const double spamThreshold = 0.7;
  static const int _maxCachedAuthors = 2000;
  static const int _maxNotesPerAuthor = 10;
  static const int _maxNoteLength = 10000;
  static const int _scoresPerRequest = 40;
  static const Duration _authorScoreCacheDuration = Duration(minutes: 30);
  static const Duration _partialAnswerDuration = Duration(minutes: 1);
  static const Duration _followsRetryDelay = Duration(seconds: 30);
  static const Duration _scoreTimeout = Duration(seconds: 10);
  static const Duration _lookupDelay = Duration(milliseconds: 500);
  static const String _noteKeyPrefix = 'note:';
  static const String _enabledKeyPrefix = 'nspam_filter_enabled_';
  static const String _safeAuthorsKeyPrefix = 'nspam_safe_authors_';

  final LinkedHashMap<String, _NSpamAuthorScore> _scores =
      LinkedHashMap<String, _NSpamAuthorScore>();
  final LinkedHashMap<String, _NSpamAuthorTrust> _trust =
      LinkedHashMap<String, _NSpamAuthorTrust>();
  final LinkedHashMap<String, double> _noteScores =
      LinkedHashMap<String, double>();
  final Set<String> _queuedAuthors = <String>{};
  final Map<String, Future<void>> _lookups = <String, Future<void>>{};
  Future<void>? _queuedLookup;
  int _trustEpoch = 0;
  final Map<String, Future<bool>> _pendingScores = <String, Future<bool>>{};
  Set<String> _safeAuthors = <String>{};
  String? _loadedAccountPubkey;
  DateTime? _followsAskedAt;
  Future<ContactList?>? _followsLoad;
  bool _hasLoadedAccount = false;
  bool _enabled = true;
  int _revision = 0;

  Future<void> Function()? onEnabledChanged;

  @visibleForTesting
  Future<Map<String, double>> Function(Map<String, List<NSpamNoteInput>>)
      scoreAuthors = _scoreWithModel;

  @visibleForTesting
  NSpamFollowersLookup savedFollowers = NSpamTrust.savedFollowers;

  @visibleForTesting
  NSpamRelayLookup relayFollowers = NSpamTrust.relayFollowers;

  static Future<Map<String, double>> _scoreWithModel(
    Map<String, List<NSpamNoteInput>> histories,
  ) =>
      NSpamModelWorker.instance.scoreAuthors(histories);

  bool get isEnabled {
    _ensureAccountLoaded(notify: false);
    return _enabled;
  }

  int get revision => _revision;

  /// Loads the current account's local setting and not-spam safelist.
  void initializeForCurrentAccount() {
    _ensureAccountLoaded();
  }

  /// Enables or disables the reply filter for the signed-in account.
  Future<void> setEnabled(bool enabled) async {
    _ensureAccountLoaded();
    if (_enabled == enabled) {
      return;
    }
    _enabled = enabled;
    _notifyChanged();
    final pubkey = _loadedAccountPubkey;
    if (pubkey != null) {
      await prefs.setBool('$_enabledKeyPrefix$pubkey', enabled);
    }
    await onEnabledChanged?.call();
  }

  /// Safelists an author after the user marks one of their replies as not spam.
  Future<void> markAuthorNotSpam(String pubkey) async {
    _ensureAccountLoaded();
    if (pubkey.isEmpty || !_safeAuthors.add(pubkey)) {
      return;
    }
    _scores.remove(pubkey);
    _notifyChanged();
    final accountPubkey = _loadedAccountPubkey;
    if (accountPubkey != null) {
      await prefs.setStringList(
        '$_safeAuthorsKeyPrefix$accountPubkey',
        _safeAuthors.toList(),
      );
    }
  }

  /// Removes an author from the local not-spam safelist so they can be filtered
  /// again by the on-device model.
  Future<void> markAuthorSpam(String pubkey) async {
    _ensureAccountLoaded();
    if (pubkey.isEmpty || !_safeAuthors.remove(pubkey)) {
      return;
    }
    _scores.remove(pubkey);
    _notifyChanged();
    final accountPubkey = _loadedAccountPubkey;
    if (accountPubkey != null) {
      await prefs.setStringList(
        '$_safeAuthorsKeyPrefix$accountPubkey',
        _safeAuthors.toList(),
      );
    }
  }

  /// Whether the signed-in account has locally marked this author as not spam.
  bool isAuthorSafelisted(String pubkey) {
    _ensureAccountLoaded(notify: false);
    return _safeAuthors.contains(pubkey);
  }

  void onFollowsChanged() {
    _resetTrust();
    _notifyChanged();
  }

  Future<NSpamReplyPartition> partitionReplies(
    List<DetailedNoteModel> replies, {
    void Function(List<DetailedNoteModel> visibleReplies)? onChecking,
  }) async {
    final spamIds = await findSpamNotes(
      replies.map(
        (reply) => NSpamNote(
          id: reply.id,
          pubkey: reply.pubkey,
          content: reply.content,
          tags: reply.eventTags,
          createdAt: reply.createdAt.millisecondsSinceEpoch ~/ 1000,
        ),
      ),
      onChecking: onChecking == null
          ? null
          : (suspects) => onChecking(
                replies.where((reply) => !suspects.contains(reply.id)).toList(),
              ),
    );

    return NSpamReplyPartition(
      visibleReplies:
          replies.where((reply) => !spamIds.contains(reply.id)).toList(),
      potentialSpamReplies:
          replies.where((reply) => spamIds.contains(reply.id)).toList(),
    );
  }

  static bool isCheckedKind(int kind) =>
      kind == EventKind.TEXT_NOTE || kind == EventKind.COMMENT;

  Future<Set<String>> findSpamEvents(
    Iterable<Event> events, {
    void Function(Set<String> suspectIds)? onChecking,
  }) =>
      findSpamNotes(
        events.where((event) => isCheckedKind(event.kind)).map(
              (note) => NSpamNote(
                id: note.id,
                pubkey: note.pubkey,
                content: note.content,
                tags: note.tags,
                createdAt: note.createdAt,
              ),
            ),
        onChecking: onChecking,
      );

  Future<Set<String>> findSpamNotes(
    Iterable<NSpamNote> notes, {
    void Function(Set<String> suspectIds)? onChecking,
  }) async {
    _ensureAccountLoaded(notify: false);
    if (notes.isEmpty || !_enabled || !canSign()) {
      return const <String>{};
    }

    final account = currentSigner!.getPublicKey();
    bool isCurrent() =>
        canSign() && currentSigner!.getPublicKey() == account && _enabled;

    try {
      final follows = await _loadFollows(account);
      if (follows == null || !isCurrent()) {
        return const <String>{};
      }

      final notesByAuthor = <String, List<NSpamNote>>{};
      for (final note in notes) {
        if (note.pubkey != account &&
            !follows.contains(note.pubkey) &&
            !_safeAuthors.contains(note.pubkey)) {
          (notesByAuthor[note.pubkey] ??= <NSpamNote>[]).add(note);
        }
      }
      if (notesByAuthor.isEmpty) {
        return const <String>{};
      }

      final suspectNotes = await _findSuspectNotes(notesByAuthor);
      if (suspectNotes.isEmpty || !isCurrent()) {
        return const <String>{};
      }

      Set<String> idsWithout(Set<String> trusted) => {
            for (final note in suspectNotes)
              if (!trusted.contains(note.pubkey) &&
                  !_safeAuthors.contains(note.pubkey))
                note.id,
          };

      final trusted = await _findTrustedAuthors(
        suspectNotes.map((note) => note.pubkey).toSet(),
        follows,
        onChecking == null
            ? null
            : (trustedSoFar) => onChecking(idsWithout(trustedSoFar)),
      );

      return isCurrent() ? idsWithout(trusted) : const <String>{};
    } catch (_) {
      return const <String>{};
    }
  }

  Future<Set<String>?> _loadFollows(String account) async {
    final saved = await contactListCubit.getContactList(account);
    if (saved != null) {
      return saved.contacts.toSet();
    }

    final running = _followsLoad;
    if (running != null) {
      return (await running)?.contacts.toSet();
    }
    final askedAt = _followsAskedAt;
    if (askedAt != null &&
        DateTime.now().difference(askedAt) < _followsRetryDelay) {
      return null;
    }
    _followsAskedAt = DateTime.now();
    final load = _followsLoad = contactListCubit.loadContactList(account);
    try {
      return (await load)?.contacts.toSet();
    } finally {
      if (identical(_followsLoad, load)) {
        _followsLoad = null;
      }
    }
  }

  Future<List<NSpamNote>> _findSuspectNotes(
    Map<String, List<NSpamNote>> notesByAuthor,
  ) async {
    final now = DateTime.now();
    final notes = notesByAuthor.values.expand((notes) => notes).toList();
    final histories = <String, List<NSpamNoteInput>>{
      for (final note in notes)
        if (!_noteScores.containsKey(note.id))
          '$_noteKeyPrefix${note.id}': <NSpamNoteInput>[note],
    };

    await Future.wait(
      notesByAuthor.entries.map((entry) async {
        final author = entry.key;
        final cached = _scores[author];
        if (!NSpamTrust.isPubkey(author) ||
            (cached != null &&
                now.difference(cached.scoredAt) < _authorScoreCacheDuration &&
                entry.value
                    .every((note) => cached.noteIds.contains(note.id)))) {
          return;
        }
        histories[author] = await _historyOf(author, entry.value);
      }),
    );
    await _score(histories, notesByAuthor);

    return notes
        .where(
          (note) =>
              (_noteScores[note.id] ?? 0) >= spamThreshold ||
              (_scores[note.pubkey]?.score ?? 0) >= spamThreshold,
        )
        .toList();
  }

  Future<void> _score(
    Map<String, List<NSpamNoteInput>> histories,
    Map<String, List<NSpamNote>> notesByAuthor,
  ) async {
    final keys = histories.keys
        .where((key) => !_pendingScores.containsKey(key))
        .toList();
    for (var i = 0; i < keys.length; i += _scoresPerRequest) {
      final chunk = keys.sublist(i, min(i + _scoresPerRequest, keys.length));
      final request = _scoreChunk(
        {for (final key in chunk) key: histories[key]!.map(_shorten).toList()},
        notesByAuthor,
      );
      for (final key in chunk) {
        _pendingScores[key] = request;
      }
      unawaited(
        request.whenComplete(() {
          for (final key in chunk) {
            if (identical(_pendingScores[key], request)) {
              _pendingScores.remove(key);
            }
          }
        }),
      );
    }

    final requests = {
      for (final key in histories.keys) _pendingScores[key]!,
    };
    if (requests.isEmpty) {
      return;
    }
    final account = _loadedAccountPubkey;
    final all = Future.wait(requests);
    try {
      await all.timeout(_scoreTimeout);
    } on TimeoutException {
      unawaited(
        all.then((results) {
          if (results.contains(true) && account == _loadedAccountPubkey) {
            _notifyChanged();
          }
        }),
      );
    }
  }

  Future<bool> _scoreChunk(
    Map<String, List<NSpamNoteInput>> histories,
    Map<String, List<NSpamNote>> notesByAuthor,
  ) async {
    final account = _loadedAccountPubkey;
    try {
      final scores = await scoreAuthors(histories);
      if (account != _loadedAccountPubkey) {
        return false;
      }
      for (final entry in scores.entries) {
        if (entry.key.startsWith(_noteKeyPrefix)) {
          _remember(
            _noteScores,
            entry.key.substring(_noteKeyPrefix.length),
            entry.value,
          );
        } else {
          _remember(
            _scores,
            entry.key,
            _NSpamAuthorScore(
              entry.value,
              DateTime.now(),
              {
                ...?_scores[entry.key]?.noteIds,
                for (final note in notesByAuthor[entry.key]!) note.id,
              },
            ),
          );
        }
      }
      return scores.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static NSpamNoteInput _shorten(NSpamNoteInput note) =>
      note.content.length <= _maxNoteLength
          ? note
          : NSpamNoteInput(
              content: note.content.substring(0, _maxNoteLength),
              tags: note.tags,
              createdAt: note.createdAt,
            );

  Future<List<NSpamNoteInput>> _historyOf(
    String author,
    List<NSpamNote> received,
  ) async {
    final history = <String, NSpamNoteInput>{
      for (final note in received) note.id: note,
    };
    try {
      final saved = await nc.db.loadEvents(
        f: Filter(
          authors: <String>[author],
          kinds: <int>[EventKind.TEXT_NOTE],
          limit: _maxNotesPerAuthor,
        ),
      );
      for (final event in saved) {
        history[event.id] = NSpamNoteInput(
          content: event.content,
          tags: event.tags,
          createdAt: event.createdAt,
        );
      }
    } catch (_) {}
    final newest = history.values.toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return newest.take(_maxNotesPerAuthor).toList();
  }

  Future<Set<String>> _findTrustedAuthors(
    Set<String> suspects,
    Set<String> follows,
    void Function(Set<String> trustedSoFar)? onChecking,
  ) async {
    final followed = follows.where(NSpamTrust.isPubkey).toList();
    if (followed.length < NSpamTrust.minFollowers) {
      return const <String>{};
    }

    Set<String> trusted() => {
          for (final author in suspects)
            if (_trust[author]?.isKnown ?? false) author,
        };
    Set<String> unchecked() => suspects
        .where(
          (author) =>
              NSpamTrust.isPubkey(author) &&
              !(_trust[author]?.isFresh ?? false),
        )
        .toSet();

    if (unchecked().isNotEmpty) {
      final epoch = _trustEpoch;
      try {
        final saved = await savedFollowers(unchecked().toList(), followed);
        if (epoch == _trustEpoch && saved != null) {
          for (final entry in saved.entries) {
            if (entry.value >= NSpamTrust.minFollowers) {
              _rememberTrust(entry.key, isKnown: true);
            }
          }
        }
      } catch (_) {}
    }

    if (unchecked().isNotEmpty) {
      onChecking?.call(trusted());
      await _lookUpFollowers(unchecked(), followed);
    }

    return trusted()
      ..addAll(suspects.where(
        (author) => NSpamTrust.isPubkey(author) && !_trust.containsKey(author),
      ));
  }

  Future<void> _lookUpFollowers(Set<String> authors, List<String> followed) {
    final newAuthors =
        authors.where((author) => !_lookups.containsKey(author)).toList();
    if (newAuthors.isNotEmpty) {
      _queuedAuthors.addAll(newAuthors);
      final lookup = _queuedLookup ??= _runQueuedLookup(followed);
      for (final author in newAuthors) {
        _lookups[author] = lookup;
      }
    }
    return Future.wait({for (final author in authors) _lookups[author]!});
  }

  Future<void> _runQueuedLookup(List<String> followed) async {
    final epoch = _trustEpoch;
    await Future<void>.delayed(_lookupDelay);
    if (epoch != _trustEpoch) {
      return;
    }

    final authors = _queuedAuthors.toList();
    _queuedAuthors.clear();
    _queuedLookup = null;
    NSpamRelayAnswer? answer;
    try {
      answer = await relayFollowers(authors, followed);
    } catch (_) {}
    if (epoch != _trustEpoch) {
      return;
    }

    authors.forEach(_lookups.remove);
    if (answer == null) {
      return;
    }
    for (final author in authors) {
      final isKnown =
          (answer.followers[author] ?? 0) >= NSpamTrust.minFollowers;
      _rememberTrust(
        author,
        isKnown: isKnown,
        isPartial: !isKnown && !answer.isComplete,
      );
    }
  }

  void _rememberTrust(
    String author, {
    required bool isKnown,
    bool isPartial = false,
  }) {
    _remember(
      _trust,
      author,
      _NSpamAuthorTrust(
        isKnown,
        DateTime.now().add(
          isPartial ? _partialAnswerDuration : _authorScoreCacheDuration,
        ),
      ),
    );
  }

  void _ensureAccountLoaded({bool notify = true}) {
    final accountPubkey = canSign() ? currentSigner!.getPublicKey() : null;
    if (_hasLoadedAccount && _loadedAccountPubkey == accountPubkey) {
      return;
    }
    _hasLoadedAccount = true;
    _loadedAccountPubkey = accountPubkey;
    _scores.clear();
    _noteScores.clear();
    _resetTrust();
    _followsAskedAt = null;
    _followsLoad = null;
    _pendingScores.clear();
    _enabled = accountPubkey == null ||
        (prefs.getBool('$_enabledKeyPrefix$accountPubkey') ?? true);
    _safeAuthors = accountPubkey == null
        ? <String>{}
        : (prefs.getStringList('$_safeAuthorsKeyPrefix$accountPubkey') ??
                <String>[])
            .toSet();
    if (notify) {
      _notifyChanged();
    }
  }

  void _resetTrust() {
    _trustEpoch++;
    _trust.clear();
    _queuedAuthors.clear();
    _lookups.clear();
    _queuedLookup = null;
  }

  void _remember<T>(LinkedHashMap<String, T> cache, String pubkey, T value) {
    cache
      ..remove(pubkey)
      ..[pubkey] = value;
    while (cache.length > _maxCachedAuthors) {
      cache.remove(cache.keys.first);
    }
  }

  void _notifyChanged() {
    _revision++;
    notifyListeners();
  }
}

class _NSpamAuthorScore {
  const _NSpamAuthorScore(this.score, this.scoredAt, this.noteIds);

  final double score;
  final DateTime scoredAt;
  final Set<String> noteIds;
}

class _NSpamAuthorTrust {
  const _NSpamAuthorTrust(this.isKnown, this.expiresAt);

  final bool isKnown;
  final DateTime expiresAt;

  bool get isFresh => DateTime.now().isBefore(expiresAt);
}
