// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import '../../utils/utils.dart';

class AppCustomization {
  String pubkey;
  bool showLeadingSuggestions;
  bool showTrendingUsers;
  bool showRelatedContent;
  bool showSuggestedInterests;
  bool showDonationBox;
  bool showShareBox;
  bool useSingleColumnFeed;
  bool enableProfilePreview;
  bool hideNonFollowingMedia;
  bool enableLinkPreview;
  bool collapsedNote;
  bool openPromptedUrl;
  bool enablePushNotification;
  bool enableAutoPlay;
  bool notifMentionsReplies;
  bool notifHighlights;
  bool notifReactions;
  bool notifReposts;
  bool notifZaps;
  bool notifFollowings;
  bool notifPrivateMessage;
  bool notifMaxMentions;
  bool notifDigest;
  bool notifNews;
  bool askedNotifTopics;
  bool enableActionsPopups;
  String writingContentType;
  Map<String, bool> actionsArrangement;
  Map<String, bool> leadingFeedCustomization;

  AppCustomization({
    required this.pubkey,
    this.showLeadingSuggestions = true,
    this.showTrendingUsers = true,
    this.showRelatedContent = true,
    this.showSuggestedInterests = true,
    this.showDonationBox = true,
    this.showShareBox = true,
    this.useSingleColumnFeed = false,
    this.enableProfilePreview = true,
    this.collapsedNote = true,
    this.enablePushNotification = true,
    this.enableAutoPlay = true,
    this.notifPrivateMessage = true,
    this.notifMentionsReplies = true,
    this.notifHighlights = true,
    this.notifReactions = true,
    this.notifReposts = true,
    this.notifZaps = true,
    this.openPromptedUrl = true,
    this.hideNonFollowingMedia = true,
    this.enableLinkPreview = true,
    this.notifFollowings = false,
    this.notifMaxMentions = true,
    this.notifDigest = false,
    this.notifNews = false,
    this.askedNotifTopics = false,
    this.enableActionsPopups = true,
    this.writingContentType = 'note',
    this.actionsArrangement = defaultActionsArrangement,
    this.leadingFeedCustomization = defaultLeadingFeedCustomization,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'pubkey': pubkey,
      'showLeadingSuggestions': showLeadingSuggestions,
      'showFastAccessProfile': enableProfilePreview,
      'leadingFeedCustomization': leadingFeedCustomization,
      'showTrendingUsers': showTrendingUsers,
      'showRelatedContent': showRelatedContent,
      'showSuggestedInterests': showSuggestedInterests,
      'showDonationBox': showDonationBox,
      'showShareBox': showShareBox,
      'useSingleColumnFeed': useSingleColumnFeed,
      'enableAutoPlay': enableAutoPlay,
      'writingContentType': writingContentType,
      'collapsedNote': collapsedNote,
      'openPromptedUrl': openPromptedUrl,
      'hideNonFollowingMedia': hideNonFollowingMedia,
      'enableLinkPreview': enableLinkPreview,
      'enablePushNotification': enablePushNotification,
      'notifPrivateMessage': notifPrivateMessage,
      'notifMentionsReplies': notifMentionsReplies,
      'notifHighlights': notifHighlights,
      'notifReactions': notifReactions,
      'notifReposts': notifReposts,
      'notifZaps': notifZaps,
      'actionsArrangement': actionsArrangement,
      'notifFollowings': notifFollowings,
      'notifMaxMentions': notifMaxMentions,
      'notifDigest': notifDigest,
      'notifNews': notifNews,
      'askedNotifTopics': askedNotifTopics,
      'enableActionsPopups': enableActionsPopups,
    };
  }

  factory AppCustomization.fromMap(Map<String, dynamic> map) {
    return AppCustomization(
      pubkey: map['pubkey'] as String,
      showLeadingSuggestions: map['showLeadingSuggestions'] as bool? ?? true,
      enableProfilePreview: map['showFastAccessProfile'] as bool? ?? true,
      showTrendingUsers: map['showTrendingUsers'] as bool? ?? true,
      showRelatedContent: map['showRelatedContent'] as bool? ?? true,
      showSuggestedInterests: map['showSuggestedInterests'] as bool? ?? true,
      showDonationBox: map['showDonationBox'] as bool? ?? true,
      useSingleColumnFeed: map['useSingleColumnFeed'] as bool? ?? false,
      enableAutoPlay: map['enableAutoPlay'] as bool? ?? true,
      collapsedNote: map['collapsedNote'] as bool? ?? true,
      showShareBox: map['showShareBox'] as bool? ?? true,
      openPromptedUrl: map['openPromptedUrl'] as bool? ?? true,
      hideNonFollowingMedia: map['hideNonFollowingMedia'] as bool? ?? true,
      enableLinkPreview: map['enableLinkPreview'] as bool? ?? true,
      notifMentionsReplies: map['notifMentionsReplies'] as bool? ?? true,
      notifHighlights: map['notifHighlights'] as bool? ?? true,
      notifReactions: map['notifReactions'] as bool? ?? true,
      notifReposts: map['notifReposts'] as bool? ?? true,
      notifZaps: map['notifZaps'] as bool? ?? true,
      notifFollowings: map['notifFollowings'] as bool? ?? true,
      notifPrivateMessage: map['notifPrivateMessage'] as bool? ?? true,
      enablePushNotification: map['enablePushNotification'] as bool? ?? true,
      writingContentType:
          map['writingContentType'] as String? ?? AppContentType.note.name,
      leadingFeedCustomization: {
        ...defaultLeadingFeedCustomization,
        ...Map<String, bool>.from(
          map['leadingFeedCustomization'] as Map<String, dynamic>,
        ),
      },
      actionsArrangement: map['actionsArrangement'] is List
          ? defaultActionsArrangement
          : Map<String, bool>.from(
              map['actionsArrangement'] as Map<String, dynamic>,
            ),
      notifMaxMentions: map['notifMaxMentions'] as bool? ?? true,
      notifDigest: map['notifDigest'] as bool? ?? false,
      notifNews: map['notifNews'] as bool? ?? false,
      askedNotifTopics: map['askedNotifTopics'] as bool? ?? false,
      enableActionsPopups: map['enableActionsPopups'] as bool? ?? true,
    );
  }

  String toJson() => json.encode(toMap());

  factory AppCustomization.fromJson(String source) => AppCustomization.fromMap(
        json.decode(source) as Map<String, dynamic>,
      );
}

const defaultLeadingFeedCustomization = {
  'recent': true,
  'recentWithReplies': true,
  'trending': true,
  'highlights': true,
  'paid': true,
  'nip84Highlights': true,
  'widgets': true,
};

const defaultCommenLeadingType = [
  CommonFeedTypes.recent,
  CommonFeedTypes.recentWithReplies,
  CommonFeedTypes.trending,
  CommonFeedTypes.highlights,
  CommonFeedTypes.paid,
  CommonFeedTypes.nip84Highlights,
  CommonFeedTypes.widgets,
];
