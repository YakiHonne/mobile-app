///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'translations.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element
class Translations implements BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  $meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		$meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	@override final TranslationMetadata<AppLocale, Translations> $meta;

	/// Access flat map
	dynamic operator[](String key) => $meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations

	/// en: 'No bookmarks list can be found, try to add one!'
	String get addNewBookmark => 'No bookmarks list can be found, try to add one!';

	/// en: 'Set a title & a description for your bookmark list.'
	String get setBookmarkTitleDescription => 'Set a title & a description for your bookmark list.';

	/// en: 'title'
	String get title => 'title';

	/// en: 'description'
	String get description => 'description';

	/// en: 'description (optional)'
	String get descriptionOptional => 'description (optional)';

	/// en: 'Bookmark lists'
	String get bookmarkLists => 'Bookmark lists';

	/// en: 'submit'
	String get submit => 'submit';

	/// en: 'Add bookmark list'
	String get addBookmarkList => 'Add bookmark list';

	/// en: 'Submit bookmark list'
	String get submitBookmarkList => 'Submit bookmark list';

	/// en: 'next'
	String get next => 'next';

	/// en: 'Save draft'
	String get saveDraft => 'Save draft';

	/// en: 'Delete draft'
	String get deleteDraft => 'Delete draft';

	/// en: 'publish'
	String get publish => 'publish';

	/// en: 'Publish article'
	String get publishArticle => 'Publish article';

	/// en: 'The smart widget should have atleast one component.'
	String get smHaveOneWidget => 'The smart widget should have atleast one component.';

	/// en: 'The smart widget should at least have a title'
	String get smHaveTitle => 'The smart widget should at least have a title';

	/// en: 'What's on your mind?'
	String get whatsOnYourMind => 'What\'s on your mind?';

	/// en: 'This is a sensitive content'
	String get sensitiveContent => 'This is a sensitive content';

	/// en: 'Add your topics'
	String get addYourTopics => 'Add your topics';

	/// en: 'article'
	String get article => 'article';

	/// en: 'articles'
	String get articles => 'articles';

	/// en: 'video'
	String get video => 'video';

	/// en: 'videos'
	String get videos => 'videos';

	/// en: 'curation'
	String get curation => 'curation';

	/// en: 'curations'
	String get curations => 'curations';

	/// en: 'Thumbnail preview'
	String get thumbnailPreview => 'Thumbnail preview';

	/// en: 'Select & upload a local image'
	String get selectAndUploadLocaleImage => 'Select & upload a local image';

	/// en: 'Issue occured while selecting the image.'
	String get issueOccuredSelectingImage => 'Issue occured while selecting the image.';

	/// en: 'Images upload history'
	String get imageUploadHistory => 'Images upload history';

	/// en: 'No images history has been found'
	String get noImageHistory => 'No images history has been found';

	/// en: 'cancel'
	String get cancel => 'cancel';

	/// en: 'Upload & use'
	String get uploadAndUse => 'Upload & use';

	/// en: 'Publish and remove the draft'
	String get publishRemoveDraft => 'Publish and remove the draft';

	/// en: 'Clear chat'
	String get clearChat => 'Clear chat';

	/// en: 'There are data to show from GPT.'
	String get noDataFromGpt => 'There are data to show from GPT.';

	/// en: 'Ask me something!'
	String get askMeSomething => 'Ask me something!';

	/// en: 'copy'
	String get copy => 'copy';

	/// en: 'Text successfully copied!'
	String get textSuccesfulyCopied => 'Text successfully copied!';

	/// en: 'Insert text'
	String get insertText => 'Insert text';

	/// en: 'Search {{type}} by title'
	String searchContentByTitle({required Object type}) => 'Search ${type} by title';

	/// en: 'No {{type}} can be found'
	String noContentCanBeFound({required Object type}) => 'No ${type} can be found';

	/// en: 'No {{type}} belong to this curation'
	String noContentBelongToCuration({required Object type}) => 'No ${type} belong to this curation';

	/// en: 'By {{name}}'
	String byPerson({required Object name}) => 'By ${name}';

	/// en: 'All relays'
	String get allRelays => 'All relays';

	/// en: 'My articles'
	String get myArticles => 'My articles';

	/// en: 'My videos'
	String get myVideos => 'My videos';

	/// en: 'Curation type'
	String get curationType => 'Curation type';

	/// en: 'update'
	String get update => 'update';

	/// en: 'Make sure to set a valid invoice or lnurl'
	String get invalidInvoiceLnurl => 'Make sure to set a valid invoice or lnurl';

	/// en: 'Make sure to add a valid url'
	String get addValidUrl => 'Make sure to add a valid url';

	/// en: 'Layout customization'
	String get layoutCustomization => 'Layout customization';

	/// en: 'Duolayout'
	String get duoLayout => 'Duolayout';

	/// en: 'MonoLayout'
	String get monoLayout => 'MonoLayout';

	/// en: 'warning'
	String get warning => 'warning';

	/// en: 'You're switching to a mono layout whilst having elements on both sides, this will erase the container content, do you wish to proceed?'
	String get switchToMonolayout => 'You\'re switching to a mono layout whilst having elements on both sides, this will erase the container content, do you wish to proceed?';

	/// en: 'erase'
	String get erase => 'erase';

	/// en: 'Text customization'
	String get textCustomization => 'Text customization';

	/// en: 'Write your text'
	String get writeYourText => 'Write your text';

	/// en: 'size'
	String get size => 'size';

	/// en: 'weight'
	String get weight => 'weight';

	/// en: 'color'
	String get color => 'color';

	/// en: 'Video customization'
	String get videoCustomization => 'Video customization';

	/// en: 'Video url'
	String get videoUrl => 'Video url';

	/// en: 'Zap poll customization'
	String get zapPollCustomization => 'Zap poll customization';

	/// en: 'Content text color'
	String get contentTextColor => 'Content text color';

	/// en: 'Option text color'
	String get optionTextColor => 'Option text color';

	/// en: 'Option background color'
	String get optionBackgroundColor => 'Option background color';

	/// en: 'Fill color'
	String get fillColor => 'Fill color';

	/// en: 'Image customization'
	String get imageCustomization => 'Image customization';

	/// en: 'Image url'
	String get imageUrl => 'Image url';

	/// en: 'Image aspect ratio'
	String get imageAspectRatio => 'Image aspect ratio';

	/// en: 'Button customization'
	String get buttonCustomization => 'Button customization';

	/// en: 'Button text'
	String get buttonText => 'Button text';

	/// en: 'type'
	String get type => 'type';

	/// en: 'Use invoice'
	String get useInvoice => 'Use invoice';

	/// en: 'invoice'
	String get invoice => 'invoice';

	/// en: 'Lightning address'
	String get lightningAddress => 'Lightning address';

	/// en: 'Select a user to zap (optional)'
	String get selectUserToZap => 'Select a user to zap (optional)';

	/// en: 'Zap poll nevent'
	String get zapPollNevent => 'Zap poll nevent';

	/// en: 'Text color'
	String get textColor => 'Text color';

	/// en: 'Button color'
	String get buttonColor => 'Button color';

	/// en: 'Url'
	String get url => 'Url';

	/// en: 'Invoice or Lightning address'
	String get invoiceOrLN => 'Invoice or Lightning address';

	/// en: 'Youtube url'
	String get youtubeUrl => 'Youtube url';

	/// en: 'Telegram Url'
	String get telegramUrl => 'Telegram Url';

	/// en: 'X url'
	String get xUrl => 'X url';

	/// en: 'Discord url'
	String get discordUrl => 'Discord url';

	/// en: 'Nostr Scheme'
	String get nostrScheme => 'Nostr Scheme';

	/// en: 'Container customization'
	String get containerCustomization => 'Container customization';

	/// en: 'Background color'
	String get backgroundColor => 'Background color';

	/// en: 'Border color'
	String get borderColor => 'Border color';

	/// en: 'value'
	String get value => 'value';

	/// en: 'Pick your component'
	String get pickYourComponent => 'Pick your component';

	/// en: 'Select the component at convience and edit it.'
	String get selectComponent => 'Select the component at convience and edit it.';

	/// en: 'text'
	String get text => 'text';

	/// en: 'image'
	String get image => 'image';

	/// en: 'button'
	String get button => 'button';

	/// en: 'Summary (Optional)'
	String get summaryOptional => 'Summary (Optional)';

	/// en: 'Summary'
	String get summary => 'Summary';

	/// en: 'Smart widgets drafts'
	String get smartWidgetsDrafts => 'Smart widgets drafts';

	/// en: 'No smart widgets drafts can be found'
	String get noSmartWidget => 'No smart widgets drafts can be found';

	/// en: 'No smart widgets can be found'
	String get noSmartWidgetCanBeFound => 'No smart widgets can be found';

	/// en: 'This smart widget does not follow the agreed on convention.'
	String get smartWidgetConvention => 'This smart widget does not follow the agreed on convention.';

	/// en: 'Monolayout is required'
	String get monolayoutRequired => 'Monolayout is required';

	/// en: 'Zap poll'
	String get zapPoll => 'Zap poll';

	/// en: 'layout'
	String get layout => 'layout';

	/// en: 'container'
	String get container => 'container';

	/// en: 'edit'
	String get edit => 'edit';

	/// en: 'Move up'
	String get moveUp => 'Move up';

	/// en: 'Move down'
	String get moveDown => 'Move down';

	/// en: 'delete'
	String get delete => 'delete';

	/// en: 'Edit to add zap poll'
	String get editToAddZapPoll => 'Edit to add zap poll';

	/// en: 'options'
	String get options => 'options';

	/// en: 'Smart widget builder'
	String get smartWidgetBuilder => 'Smart widget builder';

	/// en: 'Start building and customize your smart widget to use on the Nostr network'
	String get startBuildingSmartWidget => 'Start building and customize your smart widget to use on the Nostr network';

	/// en: 'Blank widget'
	String get blankWidget => 'Blank widget';

	/// en: 'My drafts'
	String get myDrafts => 'My drafts';

	/// en: 'templates'
	String get templates => 'templates';

	/// en: 'Community polls'
	String get communityPolls => 'Community polls';

	/// en: 'My polls'
	String get myPolls => 'My polls';

	/// en: 'No polls can be found'
	String get noPollsCanBeFound => 'No polls can be found';

	/// en: 'Total: {{number}}'
	String totalNumber({required Object number}) => 'Total: ${number}';

	/// en: 'Smart widgets templates'
	String get smartWidgetsTemplates => 'Smart widgets templates';

	/// en: 'No templates can be found in this category.'
	String get noTemplatesCanBeFound => 'No templates can be found in this category.';

	/// en: 'Use template'
	String get useTemplate => 'Use template';

	/// en: 'Pick your video'
	String get pickYourVideo => 'Pick your video';

	/// en: 'You can upload, paste a link or choose a kind 1063 nevent to your video.'
	String get canUploadPastLink => 'You can upload, paste a link or choose a kind 1063 nevent to your video.';

	/// en: 'Gallery'
	String get gallery => 'Gallery';

	/// en: 'Link'
	String get link => 'Link';

	/// en: 'File sharing'
	String get fileSharing => 'File sharing';

	/// en: 'Set up your link'
	String get setUpYourLink => 'Set up your link';

	/// en: 'Set up your nevent'
	String get setUpYourNevent => 'Set up your nevent';

	/// en: 'Paste your link and submit it'
	String get pasteYourLink => 'Paste your link and submit it';

	/// en: 'Paste your kind 1063 nevent and submit it'
	String get pasteKind1063 => 'Paste your kind 1063 nevent and submit it';

	/// en: 'Add a proper url/nevent'
	String get addUrlNevent => 'Add a proper url/nevent';

	/// en: 'nevent'
	String get nevent => 'nevent';

	/// en: 'Add a proper url/nevent'
	String get addProperUrlNevent => 'Add a proper url/nevent';

	/// en: 'Horizontal video'
	String get horizontalVideo => 'Horizontal video';

	/// en: 'Preview'
	String get preview => 'Preview';

	/// en: 'Write a summary'
	String get writeSummary => 'Write a summary';

	/// en: 'Upload image'
	String get uploadImage => 'Upload image';

	/// en: 'Add to curation'
	String get addToCuration => 'Add to curation';

	/// en: 'Submit curation'
	String get submitCuration => 'Submit curation';

	/// en: 'Select a valid url image.'
	String get selectValidUrlImage => 'Select a valid url image.';

	/// en: 'No curations have been found. Try to create one in order to be able to add content to it.'
	String get noCurationsFound => 'No curations have been found. Try to create one in order to be able to add content to it.';

	/// en: '{{number}} available article(s)'
	String availableArticles({required Object number}) => '${number} available article(s)';

	/// en: '{{number}} available video(s)'
	String availableVideos({required Object number}) => '${number} available video(s)';

	/// en: '{{number}} article(s)'
	String articlesNum({required Object number}) => '${number} article(s)';

	/// en: '{{number}} video(s)'
	String videosNum({required Object number}) => '${number} video(s)';

	/// en: 'Articles available on this curation'
	String get articlesAvailableCuration => 'Articles available on this curation';

	/// en: 'Videos available on this curation'
	String get videosAvailableCuration => 'Videos available on this curation';

	/// en: 'Article has been added to your curation.'
	String get articleAddedCuration => 'Article has been added to your curation.';

	/// en: 'Video has been added to your curation.'
	String get videoAddedCuration => 'Video has been added to your curation.';

	/// en: 'Make sure to add a valid title for this curation'
	String get validTitleCuration => 'Make sure to add a valid title for this curation';

	/// en: 'Make sure to add a valid description for this curation'
	String get validDescriptionCuration => 'Make sure to add a valid description for this curation';

	/// en: 'Make sure to add a valid image for this curation'
	String get validImageCuration => 'Make sure to add a valid image for this curation';

	/// en: 'Add curation'
	String get addCuration => 'Add curation';

	/// en: 'Posted by'
	String get postedBy => 'Posted by';

	/// en: 'follow'
	String get follow => 'follow';

	/// en: 'unfollow'
	String get unfollow => 'unfollow';

	/// en: 'posted from'
	String get postedFrom => 'posted from';

	/// en: 'No title'
	String get noTitle => 'No title';

	/// en: '{{number}} item(s)'
	String itemsNumber({required Object number}) => '${number} item(s)';

	/// en: 'No articles on this curation have been found'
	String get noArticlesInCuration => 'No articles on this curation have been found';

	/// en: 'No videos on this curation have been found'
	String get noVideosInCuration => 'No videos on this curation have been found';

	/// en: 'add'
	String get add => 'add';

	/// en: 'No booksmarks list were found, try to add one!'
	String get noBookmarksListFound => 'No booksmarks list were found, try to add one!';

	/// en: 'Delete bookmark list'
	String get deleteBookmarkList => 'Delete bookmark list';

	/// en: 'You're about to delete this bookmarks list, do you wish to proceed?'
	String get confirmDeleteBookmarkList => 'You\'re about to delete this bookmarks list, do you wish to proceed?';

	/// en: 'Bookmarks'
	String get bookmarks => 'Bookmarks';

	/// en: '{{number}} bookmarks lists'
	String bookmarksListCount({required Object number}) => '${number} bookmarks lists';

	/// en: 'No description'
	String get noDescription => 'No description';

	/// en: 'Edited on: {{date}}'
	String editedOn({required Object date}) => 'Edited on: ${date}';

	/// en: 'Published on: {{date}}'
	String publishedOn({required Object date}) => 'Published on: ${date}';

	/// en: 'Published on'
	String get publishedOnText => 'Published on';

	/// en: 'Last updated on: {{date}}'
	String lastUpdatedOn({required Object date}) => 'Last updated on: ${date}';

	/// en: 'Joined on: {{date}}'
	String joinedOn({required Object date}) => 'Joined on: ${date}';

	/// en: 'list'
	String get list => 'list';

	/// en: 'No elements can be found in bookmarks list'
	String get noElementsInBookmarks => 'No elements can be found in bookmarks list';

	/// en: 'draft'
	String get draft => 'draft';

	/// en: 'note'
	String get note => 'note';

	/// en: 'notes'
	String get notes => 'notes';

	/// en: 'Smart Widget'
	String get smartWidget => 'Smart Widget';

	/// en: 'widgets'
	String get widgets => 'widgets';

	/// en: 'Post note'
	String get postNote => 'Post note';

	/// en: 'Post article'
	String get postArticle => 'Post article';

	/// en: 'Post curation'
	String get postCuration => 'Post curation';

	/// en: 'Post video'
	String get postVideo => 'Post video';

	/// en: 'Post smart widget'
	String get postSmartWidget => 'Post smart widget';

	/// en: 'ongoing'
	String get ongoing => 'ongoing';

	/// en: '{{number}} components in this widget'
	String componentsSMCount({required Object number}) => '${number} components in this widget';

	/// en: 'share'
	String get share => 'share';

	/// en: 'Copy note ID'
	String get copyNoteId => 'Copy note ID';

	/// en: 'Note id was copied! 👏'
	String get noteIdCopied => 'Note id was copied! 👏';

	/// en: 'You're about to delete this draft, do you wish to proceed?'
	String get confirmDeleteDraft => 'You\'re about to delete this draft, do you wish to proceed?';

	/// en: 'You're about to delete this draft along with your AI assistant chat and second reader chat, do you wish to proceed?'
	String get confirmDeleteDraftChats => 'You\'re about to delete this draft along with your AI assistant chat and second reader chat, do you wish to proceed?';

	/// en: 'reposted'
	String get reposted => 'reposted';

	/// en: 'Post in note'
	String get postInNote => 'Post in note';

	/// en: 'clone'
	String get clone => 'clone';

	/// en: 'Check validity'
	String get checkValidity => 'Check validity';

	/// en: 'copy naddr'
	String get copyNaddr => 'copy naddr';

	/// en: 'Delete {{type}}'
	String deleteContent({required Object type}) => 'Delete ${type}';

	/// en: 'You're about to delete this {{type}}, do you wish to proceed?'
	String confirmDeleteContent({required Object type}) => 'You\'re about to delete this ${type}, do you wish to proceed?';

	/// en: 'Home'
	String get home => 'Home';

	/// en: 'Followings'
	String get followings => 'Followings';

	/// en: 'Followers'
	String get followers => 'Followers';

	/// en: 'replies'
	String get replies => 'replies';

	/// en: 'Zaps received'
	String get zapReceived => 'Zaps received';

	/// en: 'Total amount'
	String get totalAmount => 'Total amount';

	/// en: 'Zaps sent'
	String get zapSent => 'Zaps sent';

	/// en: 'latest'
	String get latest => 'latest';

	/// en: 'saved'
	String get saved => 'saved';

	/// en: 'See all'
	String get seeAll => 'See all';

	/// en: 'Popular notes'
	String get popularNotes => 'Popular notes';

	/// en: 'Get started now'
	String get getStartedNow => 'Get started now';

	/// en: 'Expand the world by adding what fascinates you. Select your interests and let the journey begins'
	String get expandWorld => 'Expand the world by adding what fascinates you. Select your interests and let the journey begins';

	/// en: 'Add interests'
	String get addInterests => 'Add interests';

	/// en: 'Manage interests'
	String get manageInterests => 'Manage interests';

	/// en: 'interests'
	String get interests => 'interests';

	/// en: 'YakiHonne's improvements'
	String get yakihonneImprovements => 'YakiHonne\'s improvements';

	/// en: 'YakiHonne's note'
	String get yakihonneNote => 'YakiHonne\'s note';

	/// en: 'Our app guarantees the utmost privacy by securely storing sensitive data locally on users' devices, employing stringent encryption. Rest assured, we uphold a strict no-sharing policy, ensuring that sensitive information remains confidential and never leaves the user's device.'
	String get privacyNote => 'Our app guarantees the utmost privacy by securely storing sensitive data locally on users\' devices, employing stringent encryption. Rest assured, we uphold a strict no-sharing policy, ensuring that sensitive information remains confidential and never leaves the user\'s device.';

	/// en: 'Pick your media'
	String get pickYourMedia => 'Pick your media';

	/// en: 'You can upload and send media right after your selection or taking them.'
	String get uploadSendMedia => 'You can upload and send media right after your selection or taking them.';

	/// en: 'No messages to be displayed.'
	String get noMessagesToDisplay => 'No messages to be displayed.';

	/// en: 'For more security & privacy, consider enabling Secure DMs.'
	String get enableSecureDmsMessage => 'For more security & privacy, consider enabling Secure DMs.';

	/// en: 'Replying to: {{name}}'
	String replyingTo({required Object name}) => 'Replying to: ${name}';

	/// en: 'Write a message'
	String get writeYourMessage => 'Write a message';

	/// en: 'zap'
	String get zap => 'zap';

	/// en: 'Disable Secure DMs'
	String get disableSecureDms => 'Disable Secure DMs';

	/// en: 'Enable Secure DMs'
	String get enableSecureDms => 'Enable Secure DMs';

	/// en: 'You are no longer using Secure Dms'
	String get notUsingSecureDms => 'You are no longer using Secure Dms';

	/// en: 'You are now using Secure Dms'
	String get usingSecureDms => 'You are now using Secure Dms';

	/// en: 'mute'
	String get mute => 'mute';

	/// en: 'unmute'
	String get unmute => 'unmute';

	/// en: 'Mute user'
	String get muteUser => 'Mute user';

	/// en: 'Unmute user'
	String get unmuteUser => 'Unmute user';

	/// en: 'Your are about to mute {{name}}, do you wish to proceed?'
	String muteUserDesc({required Object name}) => 'Your are about to mute ${name}, do you wish to proceed?';

	/// en: 'Your are about to unmute {{name}}, do you wish to proceed?'
	String unmuteUserDesc({required Object name}) => 'Your are about to unmute ${name}, do you wish to proceed?';

	/// en: 'Message successfully copied!'
	String get messageCopied => 'Message successfully copied!';

	/// en: 'Message has not been decrypted yet!'
	String get messageNotDecrypted => 'Message has not been decrypted yet!';

	/// en: 'reply'
	String get reply => 'reply';

	/// en: 'New message'
	String get newMessage => 'New message';

	/// en: 'Search by name, npub, nprofile'
	String get searchNameNpub => 'Search by name, npub, nprofile';

	/// en: 'Search by username'
	String get searchByUserName => 'Search by username';

	/// en: 'Known'
	String get known => 'Known';

	/// en: 'Unknown'
	String get unknown => 'Unknown';

	/// en: 'No messages can be found'
	String get noMessageCanBeFound => 'No messages can be found';

	/// en: 'You: '
	String get you => 'You: ';

	/// en: 'Decrypting message'
	String get decrMessage => 'Decrypting message';

	/// en: 'gifs'
	String get gifs => 'gifs';

	/// en: 'stickers'
	String get stickers => 'stickers';

	/// en: 'Customize your feed'
	String get customizeYourFeed => 'Customize your feed';

	/// en: 'Feed options'
	String get feedOptions => 'Feed options';

	/// en: 'recent'
	String get recent => 'recent';

	/// en: 'Recent with replies'
	String get recentWithReplies => 'Recent with replies';

	/// en: 'explore'
	String get explore => 'explore';

	/// en: 'following'
	String get following => 'following';

	/// en: 'trending'
	String get trending => 'trending';

	/// en: 'highlights'
	String get highlights => 'highlights';

	/// en: 'highlight'
	String get highlight => 'highlight';

	/// en: 'Highlighted'
	String get highlighted => 'Highlighted';

	/// en: 'Highlighted from'
	String get highlightedFrom => 'Highlighted from';

	/// en: 'Untitled article'
	String get untitledArticle => 'Untitled article';

	/// en: 'Untitled note'
	String get untitledNote => 'Untitled note';

	/// en: 'Loading source…'
	String get loadingSource => 'Loading source…';

	/// en: 'paid'
	String get paid => 'paid';

	/// en: 'others'
	String get others => 'others';

	/// en: 'Suggestions box'
	String get suggestionsBox => 'Suggestions box';

	/// en: 'Show suggestions'
	String get showSuggestions => 'Show suggestions';

	/// en: 'Show suggested people to follow'
	String get showSuggestedPeople => 'Show suggested people to follow';

	/// en: 'Show articles/notes suggestions'
	String get showArticlesNotesSuggestions => 'Show articles/notes suggestions';

	/// en: 'Show suggested interests'
	String get showSuggestedInterests => 'Show suggested interests';

	/// en: '{{time}}m read'
	String readTime({required Object time}) => '${time}m read';

	/// en: '{{count}} words'
	String wordsCount({required Object count}) => '${count} words';

	/// en: 'watch now'
	String get watchNow => 'watch now';

	/// en: 'bookmark'
	String get bookmark => 'bookmark';

	/// en: 'Suggestions'
	String get suggestions => 'Suggestions';

	/// en: 'Hide suggestions'
	String get hideSuggestions => 'Hide suggestions';

	/// en: 'Enjoy the experience of owning your own data!'
	String get enjoyExpOwnData => 'Enjoy the experience of owning\nyour own data!';

	/// en: 'Sign in'
	String get signIn => 'Sign in';

	/// en: 'Create account'
	String get createAccount => 'Create account';

	/// en: 'By continuing you agree with our '
	String get byContinuing => 'By continuing you agree with our\n';

	/// en: 'End User Licence Agreement (EULA)'
	String get eula => 'End User Licence Agreement (EULA)';

	/// en: 'Continue as a guest'
	String get continueAsGuest => 'Continue as a guest';

	/// en: 'Hey, Welcome Back'
	String get heyWelcomeBack => 'Hey,\nWelcome\nBack';

	/// en: 'npub, nsec or hex'
	String get npubNsecHex => 'npub, nsec or hex';

	/// en: 'Use Amber'
	String get useAmber => 'Use Amber';

	/// en: 'Set a valid key'
	String get setValidKey => 'Set a valid key';

	/// en: 'Paste your key'
	String get pasteYourKey => 'Paste your key';

	/// en: 'Tailor your experience by selecting your top interests'
	String get taylorExperienceInterests => 'Tailor your experience by selecting your top interests';

	/// en: '+{{number}} people'
	String peopleCountPlus({required Object number}) => '+${number} people';

	/// en: 'Follow all'
	String get followAll => 'Follow all';

	/// en: 'Unfollow all'
	String get unfollowAll => 'Unfollow all';

	/// en: 'details'
	String get details => 'details';

	/// en: 'Share a glimpse of you, in words that feel true.'
	String get shareGlimps => 'Share a glimpse of you, in words that feel true.';

	/// en: 'Add cover'
	String get addCover => 'Add cover';

	/// en: 'Edit cover'
	String get editCover => 'Edit cover';

	/// en: 'Your name'
	String get yourName => 'Your name';

	/// en: 'Set a proper name'
	String get setProperName => 'Set a proper name';

	/// en: 'About you'
	String get aboutYou => 'About you';

	/// en: 'You can find your account secret key in your settings. This key is essential to secure access to your account. Please keep it safe and private.'
	String get secKeyDesc => 'You can find your account secret key in your settings. This key is essential to secure access to your account. Please keep it safe and private.';

	/// en: 'You can find your account secret key and wallet connection secret in your settings. These keys are essential to secure access to your account and wallet. Please keep them safe and private.'
	String get secKeyWalletDesc => 'You can find your account secret key and wallet connection secret in your settings. These keys are essential to secure access to your account and wallet. Please keep them safe and private.';

	/// en: 'Initializing account...'
	String get initializingAccount => 'Initializing account...';

	/// en: 'Let's get started!'
	String get letsGetStarted => 'Let\'s get started!';

	/// en: 'Don't have a wallet?'
	String get dontHaveWallet => 'Don\'t have a wallet?';

	/// en: 'Create a wallet to send and receive sats'
	String get createWalletSendRecSats => 'Create a wallet to send and receive sats';

	/// en: 'Create wallet'
	String get createWallet => 'Create wallet';

	/// en: 'You're all set'
	String get youreAllSet => 'You\'re all set';

	/// en: 'dashboard'
	String get dashboard => 'dashboard';

	/// en: 'Verify notes'
	String get verifyNotes => 'Verify notes';

	/// en: 'settings'
	String get settings => 'settings';

	/// en: 'Manage accounts'
	String get manageAccounts => 'Manage accounts';

	/// en: 'Login'
	String get login => 'Login';

	/// en: 'Switch accounts'
	String get switchAccounts => 'Switch accounts';

	/// en: 'Add account'
	String get addAccount => 'Add account';

	/// en: 'Logout all accounts'
	String get logoutAllAccounts => 'Logout all accounts';

	/// en: 'search'
	String get search => 'search';

	/// en: 'Smart widgets'
	String get smartWidgets => 'Smart widgets';

	/// en: 'notifications'
	String get notifications => 'notifications';

	/// en: 'inbox'
	String get inbox => 'inbox';

	/// en: 'discover'
	String get discover => 'discover';

	/// en: 'wallet'
	String get wallet => 'wallet';

	/// en: 'Public key'
	String get publicKey => 'Public key';

	/// en: 'Profile link'
	String get profileLink => 'Profile link';

	/// en: 'Profile link was copied! 👏'
	String get profileCopied => 'Profile link was copied! 👏';

	/// en: 'Public key was copied! 👏'
	String get publicKeyCopied => 'Public key was copied! 👏';

	/// en: 'lightning address was copied! 👏'
	String get lnCopied => 'lightning address was copied! 👏';

	/// en: 'Scan QR code'
	String get scanQrCode => 'Scan QR code';

	/// en: 'View QR code'
	String get viewQrCode => 'View QR code';

	/// en: 'Copy pubkey'
	String get copyNpub => 'Copy pubkey';

	/// en: 'Visit profile'
	String get visitProfile => 'Visit profile';

	/// en: 'Follow me on Nostr'
	String get followMeOnNostr => 'Follow me on Nostr';

	/// en: 'close'
	String get close => 'close';

	/// en: 'Loading previous post(s)...'
	String get loadingPreviousPosts => 'Loading previous post(s)...';

	/// en: 'No replies for this note can be found'
	String get noRepliesDesc => 'No replies for this note can be found';

	/// en: 'thread'
	String get thread => 'thread';

	/// en: 'all'
	String get all => 'all';

	/// en: 'mentions'
	String get mentions => 'mentions';

	/// en: 'zaps'
	String get zaps => 'zaps';

	/// en: 'No notifications can be found'
	String get noNotificationCanBeFound => 'No notifications can be found';

	/// en: 'Redeem a subscription plan'
	String get consumablePointsPerks1 => 'Redeem a subscription plan';

	/// en: 'Publish paid notes'
	String get consumablePointsPerks2 => 'Publish paid notes';

	/// en: 'Redeem points for SATs'
	String get consumablePointsPerks3 => 'Redeem points for SATs';

	/// en: 'Yakihonne's Consumable Points'
	String get yakihonneConsPoints => 'Yakihonne\'s Consumable Points';

	/// en: 'Your points are consumable and can be spent across the platform. Here's what you can do with them:'
	String get soonUsers => 'Your points are consumable and can be spent across the platform. Here\'s what you can do with them:';

	/// en: 'Start earning and make the most of your Yaki Points 🎉'
	String get startEarningPoints => 'Start earning and make the most of your Yaki Points 🎉';

	/// en: 'Got it!'
	String get gotIt => 'Got it!';

	/// en: 'Engagement chart'
	String get engagementChart => 'Engagement chart';

	/// en: 'Last gained: {{date}}'
	String lastGained({required Object date}) => 'Last gained: ${date}';

	/// en: 'Attempts remained '
	String get attemptsRemained => 'Attempts remained ';

	/// en: 'Congratulations'
	String get congratulations => 'Congratulations';

	/// en: 'You have been rewarded {{number}} xp for the following actions, be active and earn rewards!'
	String congratsDesc({required Object number}) => 'You have been rewarded ${number} xp for the following actions, be active and earn rewards!';

	/// en: 'YakiHonne's Chest!'
	String get yakihonneChest => 'YakiHonne\'s Chest!';

	/// en: 'No, I'm good'
	String get noImGood => 'No, I\'m good';

	/// en: 'Points'
	String get points => 'Points';

	/// en: 'Unlocked'
	String get unlocked => 'Unlocked';

	/// en: 'Locked'
	String get locked => 'Locked';

	/// en: 'What's this?'
	String get whatsThis => 'What\'s this?';

	/// en: 'Level {{number}}'
	String levelNumber({required Object number}) => 'Level ${number}';

	/// en: 'Points system'
	String get pointsSystem => 'Points system';

	/// en: 'One time rewards'
	String get oneTimeRewards => 'One time rewards';

	/// en: 'Repeated rewards'
	String get repeatedRewards => 'Repeated rewards';

	/// en: 'Consumable points'
	String get consumablePoints => 'Consumable points';

	/// en: '{{number}} remaining'
	String pointsRemaining({required Object number}) => '${number} remaining';

	/// en: 'Gain'
	String get gain => 'Gain';

	/// en: 'for {{name}}'
	String forName({required Object name}) => 'for ${name}';

	/// en: 'min'
	String get min => 'min';

	/// en: '{{number}} levels required'
	String levelsRequiredNum({required Object number}) => '${number} levels required';

	/// en: 'See more'
	String get seeMore => 'See more';

	/// en: 'Delete cover picture!'
	String get deleteCoverPic => 'Delete cover picture!';

	/// en: 'You're about to delete your cover picture, do you wish to proceed?'
	String get deleteCoverPicDesc => 'You\'re about to delete your cover picture, do you wish to proceed?';

	/// en: 'Edit profile'
	String get editProfile => 'Edit profile';

	/// en: 'Uploading image...'
	String get uploadingImage => 'Uploading image...';

	/// en: 'Update Profile'
	String get updateProfile => 'Update Profile';

	/// en: 'User name'
	String get userName => 'User name';

	/// en: 'Display name'
	String get displayName => 'Display name';

	/// en: 'Your display name'
	String get yourDisplayName => 'Your display name';

	/// en: 'Write something about you!'
	String get writeSomethingAboutYou => 'Write something about you!';

	/// en: 'Website'
	String get website => 'Website';

	/// en: 'Your website'
	String get yourWebsite => 'Your website';

	/// en: 'Verified Nostr Address (NIP 05)'
	String get verifyNip05 => 'Verified Nostr Address (NIP 05)';

	/// en: 'Enter your NIP-05 address'
	String get enterNip05 => 'Enter your NIP-05 address';

	/// en: 'Enter your address LUD-06 or LUD-16'
	String get enterLn => 'Enter your address LUD-06 or LUD-16';

	/// en: 'Less'
	String get less => 'Less';

	/// en: 'More'
	String get more => 'More';

	/// en: 'Picture url'
	String get pictureUrl => 'Picture url';

	/// en: 'Cover url'
	String get coverUrl => 'Cover url';

	/// en: 'Cover image'
	String get coverImage => 'Cover image';

	/// en: 'Enter your picture url'
	String get enterPictureUrl => 'Enter your picture url';

	/// en: 'Enter your cover url'
	String get enterCoverUrl => 'Enter your cover url';

	/// en: '{{name}} has no articles'
	String userNoArticles({required Object name}) => '${name} has no articles';

	/// en: '{{name}} has no curations'
	String userNoCurations({required Object name}) => '${name} has no curations';

	/// en: '{{name}} has no notes'
	String userNoNotes({required Object name}) => '${name} has no notes';

	/// en: '{{name}} has no videos'
	String userNoVideos({required Object name}) => '${name} has no videos';

	/// en: 'Loading followings'
	String get loadingFollowings => 'Loading followings';

	/// en: 'loading followers'
	String get loadingFollowers => 'loading followers';

	/// en: '{{number}} followers'
	String followersNum({required Object number}) => '${number} followers';

	/// en: 'Not followed by anyone you follow.'
	String get notFollowedByAnyoneYouFollow => 'Not followed by anyone you follow.';

	/// en: 'mutual(s)'
	String get mutuals => 'mutual(s)';

	/// en: '+ {{number}} mutual(s)'
	String mutualsNum({required Object number}) => '+ ${number} mutual(s)';

	/// en: 'Follows you'
	String get followsYou => 'Follows you';

	/// en: 'User name was successfully copied!'
	String get userNameCopied => 'User name was successfully copied!';

	/// en: 'Profile recommended relays - {{number}}'
	String profileRelays({required Object number}) => 'Profile recommended relays - ${number}';

	/// en: 'No relays for this user were found.'
	String get noUserRelays => 'No relays for this user were found.';

	/// en: '{{name}} has no smart widgets'
	String userNoSmartWidgets({required Object name}) => '${name} has no smart widgets';

	/// en: 'Ratings of Not Helpful on notes that ended up with a status of Helpful'
	String get un1 => 'Ratings of Not Helpful on notes that ended up with a status of Helpful';

	/// en: 'These ratings are counted twice because they often indicate support for notes that others deemed helpful.'
	String get un1Desc => 'These ratings are counted twice because they often indicate support for notes that others deemed helpful.';

	/// en: 'Notes with ongoing ratings'
	String get un2 => 'Notes with ongoing ratings';

	/// en: 'Ratings on notes that don't currently have a status of Helpful or Not Helpful'
	String get un2Desc => 'Ratings on notes that don\'t currently have a status of Helpful or Not Helpful';

	/// en: 'Notes that earned the status of Helpful'
	String get unTextW1 => 'Notes that earned the status of Helpful';

	/// en: 'These notes are now showing to everyone who sees the post, adding context and helping keep people informed.'
	String get unTextW1Desc => 'These notes are now showing to everyone who sees the post, adding context and helping keep people informed.';

	/// en: 'Ratings that helped a note earn the status of Helpful'
	String get unTextR1 => 'Ratings that helped a note earn the status of Helpful';

	/// en: 'These ratings identified Helpful notes that gets shown to everyone, adding context and helping keep people informed.'
	String get unTextR1Desc => 'These ratings identified Helpful notes that gets shown to everyone, adding context and helping keep people informed.';

	/// en: 'Notes that reached the status of Not Helpful'
	String get unTextW2 => 'Notes that reached the status of Not Helpful';

	/// en: 'These notes have been rated Not Helpful by enough contributors, including those who sometimes disagree in their past ratings.'
	String get unTextW2Desc => 'These notes have been rated Not Helpful by enough contributors, including those who sometimes disagree in their past ratings.';

	/// en: 'Ratings that helped a note earn the status of Not Helpful'
	String get unTextR2 => 'Ratings that helped a note earn the status of Not Helpful';

	/// en: 'These ratings improve Verified Notes by giving feedback to note authors, and allowing contributors to focus on the most promising notes'
	String get unTextR2Desc => 'These ratings improve Verified Notes by giving feedback to note authors, and allowing contributors to focus on the most promising notes';

	/// en: 'Notes that need more ratings'
	String get unTextW3 => 'Notes that need more ratings';

	/// en: 'Notes that don't yet have a status of Helpful or Not Helpful.'
	String get unTextW3Desc => 'Notes that don\'t yet have a status of Helpful or Not Helpful.';

	/// en: 'Ratings of Not Helpful on notes that ended up with a status of Helpful'
	String get unTextR3 => 'Ratings of Not Helpful on notes that ended up with a status of Helpful';

	/// en: 'Don't worry, everyone gets some of these! These ratings are common and can lead to status changes if enough people agree that a 'Helpful' note isn't sufficiently helpful.'
	String get unTextR3Desc => 'Don\'t worry, everyone gets some of these! These ratings are common and can lead to status changes if enough people agree that a \'Helpful\' note isn\'t sufficiently helpful.';

	/// en: 'refresh'
	String get refresh => 'refresh';

	/// en: 'User's impact'
	String get userImpact => 'User\'s impact';

	/// en: 'User's relays'
	String get userRelays => 'User\'s relays';

	/// en: 'rewards'
	String get rewards => 'rewards';

	/// en: 'You have no rewards, interact with or write verified notes in order to obtain them.'
	String get noRewards => 'You have no rewards, interact with or write verified notes in order to obtain them.';

	/// en: 'On {{date}}'
	String onDate({required Object date}) => 'On ${date}';

	/// en: 'You have rated'
	String get youHaveRated => 'You have rated';

	/// en: 'the following note:'
	String get theFollowingNote => 'the following note:';

	/// en: 'You have left a note on this paid note:'
	String get youHaveLeftNote => 'You have left a note on this paid note:';

	/// en: 'Paid note loading'
	String get paidNoteLoading => 'Paid note loading';

	/// en: 'Your following note just got sealed:'
	String get yourNoteSealed => 'Your following note just got sealed:';

	/// en: 'You have rated the following note which got sealed:'
	String get ratedNoteSealed => 'You have rated the following note which got sealed:';

	/// en: 'Claim in {{time}}'
	String claimTime({required Object time}) => 'Claim in ${time}';

	/// en: 'Claim'
	String get claim => 'Claim';

	/// en: 'Request in progress'
	String get requestInProgress => 'Request in progress';

	/// en: 'Granted'
	String get granted => 'Granted';

	/// en: 'Interested'
	String get interested => 'Interested';

	/// en: 'Not interested'
	String get notInterested => 'Not interested';

	/// en: 'No result for this keyword'
	String get noResKeyword => 'No result for this keyword';

	/// en: 'No results have been found using this keyword, try to use another keywords in order to get a better results.'
	String get noResKeywordDesc => 'No results have been found using this keyword, try to use another keywords in order to get a better results.';

	/// en: 'Start searching for people'
	String get startSearchPeople => 'Start searching for people';

	/// en: 'Start searching for content'
	String get startSearchContent => 'Start searching for content';

	/// en: 'Keys'
	String get keys => 'Keys';

	/// en: 'My public key'
	String get myPublicKey => 'My public key';

	/// en: 'My secret key'
	String get mySecretKey => 'My secret key';

	/// en: 'show'
	String get show => 'show';

	/// en: 'Show secret key!'
	String get showSecret => 'Show secret key!';

	/// en: 'Make sure to keep it safe as it gives a full access to your account.'
	String get showSecretDesc => 'Make sure to keep it safe as it gives a full access to your account.';

	/// en: 'Using an external signer'
	String get usingExternalSign => 'Using an external signer';

	/// en: 'You are using an external signer'
	String get usingExternalSignDesc => 'You are using an external signer';

	/// en: 'Private key was copied! 👏'
	String get privKeyCopied => 'Private key was copied! 👏';

	/// en: 'Mute list'
	String get muteList => 'Mute list';

	/// en: 'No muted users have been found.'
	String get noMutedUserFound => 'No muted users have been found.';

	/// en: 'Search relay'
	String get searchRelay => 'Search relay';

	/// en: 'Delete account'
	String get deleteAccount => 'Delete account';

	/// en: 'Clear app cache'
	String get clearAppCache => 'Clear app cache';

	/// en: 'You are about to clear the app cache, do you wish to proceed?'
	String get clearAppCacheDesc => 'You are about to clear the app cache, do you wish to proceed?';

	/// en: 'clear'
	String get clear => 'clear';

	/// en: 'Font Size'
	String get fontSize => 'Font Size';

	/// en: 'App theme'
	String get appTheme => 'App theme';

	/// en: 'Content moderation'
	String get contentModeration => 'Content moderation';

	/// en: 'Media uploader'
	String get mediaUploader => 'Media uploader';

	/// en: 'Secure direct messaging'
	String get secureDirectMessaging => 'Secure direct messaging';

	/// en: 'Customization'
	String get customization => 'Customization';

	/// en: 'Home feed customization'
	String get hfCustomization => 'Home feed customization';

	/// en: 'New post long press gesture'
	String get newPostGesture => 'New post long press gesture';

	/// en: 'Profile preview'
	String get profilePreview => 'Profile preview';

	/// en: 'Relay settings {{number}}'
	String relaySettings({required Object number}) => 'Relay settings ${number}';

	/// en: 'YakiHonne'
	String get yakihonne => 'YakiHonne';

	/// en: 'wallets'
	String get wallets => 'wallets';

	/// en: 'Add wallet'
	String get addWallet => 'Add wallet';

	/// en: 'External wallet'
	String get externalWallet => 'External wallet';

	/// en: 'Yaki chest'
	String get yakiChest => 'Yaki chest';

	/// en: 'Connected'
	String get connected => 'Connected';

	/// en: 'Connect'
	String get connect => 'Connect';

	/// en: 'Owner'
	String get owner => 'Owner';

	/// en: 'Contact'
	String get contact => 'Contact';

	/// en: 'Software'
	String get software => 'Software';

	/// en: 'Version'
	String get version => 'Version';

	/// en: 'Supported Nips'
	String get supportedNips => 'Supported Nips';

	/// en: 'Instant connect to relay'
	String get instantConntect => 'Instant connect to relay';

	/// en: 'Invalid relay url'
	String get invalidRelayUrl => 'Invalid relay url';

	/// en: 'Relays'
	String get relays => 'Relays';

	/// en: 'Read only'
	String get readOnly => 'Read only';

	/// en: 'Write only'
	String get writeOnly => 'Write only';

	/// en: 'Read/Write'
	String get readWrite => 'Read/Write';

	/// en: 'Default'
	String get defaultKey => 'Default';

	/// en: 'View profile'
	String get viewProfile => 'View profile';

	/// en: 'Appearance'
	String get appearance => 'Appearance';

	/// en: 'Untitled'
	String get untitled => 'Untitled';

	/// en: 'Smart widget checker'
	String get smartWidgetChecker => 'Smart widget checker';

	/// en: 'naddr'
	String get naddr => 'naddr';

	/// en: 'No components can be displayed'
	String get noComponentsDisplayed => 'No components can be displayed';

	/// en: 'metadata'
	String get metadata => 'metadata';

	/// en: 'Created at'
	String get createdAt => 'Created at';

	/// en: 'Identifier'
	String get identifier => 'Identifier';

	/// en: 'Enter a smart widget naddr to check for its validity.'
	String get enterSMaddr => 'Enter a smart widget naddr to check for its validity.';

	/// en: 'Could not find smart widget with such address'
	String get notFindSMwithAddr => 'Could not find smart widget with such address';

	/// en: 'Unable to open url'
	String get unableToOpenUrl => 'Unable to open url';

	/// en: 'You should vote to be able to see stats'
	String get voteToSeeStats => 'You should vote to be able to see stats';

	/// en: 'Votes by zaps'
	String get votesByZaps => 'Votes by zaps';

	/// en: 'Votes by users'
	String get votesByUsers => 'Votes by users';

	/// en: 'You have already voted on this poll'
	String get alreadyVoted => 'You have already voted on this poll';

	/// en: 'User cannot be found'
	String get userCannotBeFound => 'User cannot be found';

	/// en: 'Votes: {{number}}'
	String votesNumber({required Object number}) => 'Votes: ${number}';

	/// en: 'Vote is required to display stats.'
	String get voteRequired => 'Vote is required to display stats.';

	/// en: 'Show stats'
	String get showStats => 'Show stats';

	/// en: 'Closes at: {{date}}'
	String pollClosesAt({required Object date}) => 'Closes at: ${date}';

	/// en: 'Closed at: {{date}}'
	String pollClosedAt({required Object date}) => 'Closed at: ${date}';

	/// en: 'Check a smart widget'
	String get checkSmartWidget => 'Check a smart widget';

	/// en: 'Empty verified note content!'
	String get emptyVerifiedNote => 'Empty verified note content!';

	/// en: 'Post'
	String get post => 'Post';

	/// en: 'See anything you want to improve?'
	String get seeAnything => 'See anything you want to improve?';

	/// en: 'Write a note'
	String get writeNote => 'Write a note';

	/// en: 'What do you think about this ?'
	String get whatThinkThis => 'What do you think about this ?';

	/// en: 'Source (recommended)'
	String get sourceRecommended => 'Source (recommended)';

	/// en: 'You find this paid note correct.'
	String get findPaidNoteCorrect => 'You find this paid note correct.';

	/// en: 'You find this paid note misleading.'
	String get findPaidNoteMisleading => 'You find this paid note misleading.';

	/// en: 'Select at least one reason'
	String get selectOneReason => 'Select at least one reason';

	/// en: 'Rate helpful'
	String get rateHelpful => 'Rate helpful';

	/// en: 'Rate not helpful'
	String get rateNotHelpful => 'Rate not helpful';

	/// en: 'Rated helpful'
	String get ratedHelpful => 'Rated helpful';

	/// en: 'Rated not helpful'
	String get ratedNotHelpful => 'Rated not helpful';

	/// en: 'you rated this as helpful'
	String get youRatedHelpful => 'you rated this as helpful';

	/// en: 'you rated this as not helpful'
	String get youRatedNotHelpful => 'you rated this as not helpful';

	/// en: 'Do you find this helpful?'
	String get findThisHelpful => 'Do you find this helpful?';

	/// en: 'Do you find this not helpful?'
	String get findThisNotHelpful => 'Do you find this not helpful?';

	/// en: 'Set your rating'
	String get setYourRating => 'Set your rating';

	/// en: 'What do you think of that?'
	String get whatThinkOfThat => 'What do you think of that?';

	/// en: 'Note: changing your rating will only be valid for 5 minutes, after that you will no longer have the option to undo or change it.'
	String get changeRatingNote => 'Note: changing your rating will only be valid for 5 minutes, after that you will no longer have the option to undo or change it.';

	/// en: 'Paid note'
	String get paidNote => 'Paid note';

	/// en: 'Undo'
	String get undo => 'Undo';

	/// en: 'Undo rating'
	String get undoRating => 'Undo rating';

	/// en: 'You are about to undo your rating, do you wish to proceed?'
	String get undoRatingDesc => 'You are about to undo your rating, do you wish to proceed?';

	/// en: 'See all attempts'
	String get seeAllAttempts => 'See all attempts';

	/// en: 'Add note'
	String get addNote => 'Add note';

	/// en: 'You have already contributed'
	String get alreadyContributed => 'You have already contributed';

	/// en: 'Notes from the community'
	String get notesFromCommunity => 'Notes from the community';

	/// en: 'It's quiet here! No community notes yet.'
	String get noCommunityNotes => 'It\'s quiet here! No community notes yet.';

	/// en: 'Not helpful'
	String get notHelpful => 'Not helpful';

	/// en: 'Sealed'
	String get sealed => 'Sealed';

	/// en: 'Not sealed'
	String get notSealed => 'Not sealed';

	/// en: 'Not sealed yet'
	String get notSealedYet => 'Not sealed yet';

	/// en: 'Needs more rating'
	String get needsMoreRating => 'Needs more rating';

	/// en: 'Source'
	String get source => 'Source';

	/// en: 'this note is awaiting community rating.'
	String get thisNoteAwaitRating => 'this note is awaiting community rating.';

	/// en: 'this note is awaiting community rating.'
	String get yourNoteAwaitRating => 'this note is awaiting community rating.';

	/// en: 'Top reasons selected by raters:'
	String get topReasonsSelected => 'Top reasons selected by raters:';

	/// en: 'No reasons are specified!'
	String get noReasonsSpecified => 'No reasons are specified!';

	/// en: 'Posted on {{date}}'
	String postedOn({required Object date}) => 'Posted on ${date}';

	/// en: 'Explanation'
	String get explanation => 'Explanation';

	/// en: 'Read about verifying notes'
	String get readAboutVerifyingNotes => 'Read about verifying notes';

	/// en: 'We've made an article for you to help you understand our purpose'
	String get readAboutVerifyingNotesDesc => 'We\'ve made an article for you to help you understand our purpose';

	/// en: 'Read article'
	String get readArticle => 'Read article';

	/// en: 'Why the verifying notes?'
	String get whyVerifyingNotes => 'Why the verifying notes?';

	/// en: 'Contribute to build understanding'
	String get contributeUnderstanding => 'Contribute to build understanding';

	/// en: 'Act in good faith'
	String get actGoodFaith => 'Act in good faith';

	/// en: 'Be helpful, even to those who disagree'
	String get beHelpful => 'Be helpful, even to those who disagree';

	/// en: 'Read more'
	String get readMore => 'Read more';

	/// en: 'New'
	String get newKey => 'New';

	/// en: 'Needs your helpful'
	String get needsYourHelp => 'Needs your helpful';

	/// en: 'Community wallet'
	String get communityWallet => 'Community wallet';

	/// en: 'No paid notes can be found.'
	String get noPaidNotesCanBeFound => 'No paid notes can be found.';

	/// en: 'Updates news'
	String get updatesNews => 'Updates news';

	/// en: 'Updates'
	String get updates => 'Updates';

	/// en: 'To be able to send zaps, please make sure to connect your bitcoin lightning wallet.'
	String get toBeAbleSendSats => 'To be able to send zaps, please make sure to connect your bitcoin lightning wallet.';

	/// en: 'Receive sats'
	String get receiveSats => 'Receive sats';

	/// en: 'Message (optional)'
	String get messageOptional => 'Message (optional)';

	/// en: 'Amount in sats'
	String get amountInSats => 'Amount in sats';

	/// en: 'Invoice code copied!'
	String get invoiceCopied => 'Invoice code copied!';

	/// en: 'Copy invoice'
	String get copyInvoice => 'Copy invoice';

	/// en: 'Ensure that your lightning address is well set'
	String get ensureLnSet => 'Ensure that your lightning address is well set';

	/// en: 'Error occured while generating invoice'
	String get errorGeneratingInvoice => 'Error occured while generating invoice';

	/// en: 'Generate invoice'
	String get generateInvoice => 'Generate invoice';

	/// en: 'QR code'
	String get qrCode => 'QR code';

	/// en: 'Scan & pay'
	String get scanPay => 'Scan & pay';

	/// en: 'Slide to pay'
	String get slideToPay => 'Slide to pay';

	/// en: 'Invalid invoice'
	String get invalidInvoice => 'Invalid invoice';

	/// en: 'It seems that the scanned invoice is invalid, re-scan and try again.'
	String get invalidInvoiceDesc => 'It seems that the scanned invoice is invalid, re-scan and try again.';

	/// en: 'Scan again'
	String get scanAgain => 'Scan again';

	/// en: 'Send sats'
	String get sendSats => 'Send sats';

	/// en: 'Send'
	String get send => 'Send';

	/// en: 'Recent transactions'
	String get recentTransactions => 'Recent transactions';

	/// en: 'No transactions can be found'
	String get noTransactionCanBeFound => 'No transactions can be found';

	/// en: 'Select a wallet to obtain latest transactions.'
	String get selectWalletTransactions => 'Select a wallet to obtain latest transactions.';

	/// en: 'No users can be found.'
	String get noUserCanBeFound => 'No users can be found.';

	/// en: 'Balance'
	String get balance => 'Balance';

	/// en: 'We could not retrieve your address from your NWC secret, kindly check your lightning address service provider to copy your address or to update your profile accordinaly.'
	String get noLnInNwc => 'We could not retrieve your address from your NWC secret, kindly check your lightning address service provider to copy your address or to update your profile accordinaly.';

	/// en: 'Copy lightning address'
	String get copyLn => 'Copy lightning address';

	/// en: 'Receive'
	String get receive => 'Receive';

	/// en: 'Click below to connect'
	String get clickBelowToConnect => 'Click below to connect';

	/// en: 'Connect with NWC'
	String get connectWithNwc => 'Connect with NWC';

	/// en: 'Paste NWC address'
	String get pasteNwcAddress => 'Paste NWC address';

	/// en: 'Create YakiHonne's wallet'
	String get createYakiWallet => 'Create YakiHonne\'s wallet';

	/// en: 'YakiHonne's NWC'
	String get yakiNwc => 'YakiHonne\'s NWC';

	/// en: 'Create wallet using YakiHonne's channel'
	String get yakiNwcDesc => 'Create wallet using YakiHonne\'s channel';

	/// en: 'Yaki Points'
	String get yakiPoints => 'Yaki Points';

	/// en: 'Yaki Pro'
	String get yakiPro => 'Yaki Pro';

	/// en: 'Or use your wallet'
	String get orUseYourWallet => 'Or use your wallet';

	/// en: 'Nostr wallet connect'
	String get nostrWalletConnect => 'Nostr wallet connect';

	/// en: 'Native nostr wallet connection'
	String get nostrWalletConnectDesc => 'Native nostr wallet connection';

	/// en: 'Alby'
	String get alby => 'Alby';

	/// en: 'Alby connect'
	String get albyConnect => 'Alby connect';

	/// en: 'Note: All the data related to your wallet will be safely and securely stored locally and are never shared outside the confines of the application.'
	String get walletDataNote => 'Note: All the data related to your wallet will be safely and securely stored locally and are never shared outside the confines of the application.';

	/// en: 'Available wallets'
	String get availableWallets => 'Available wallets';

	/// en: 'You have no wallet linked to your profile.'
	String get noWalletLinkedToYouProfile => 'You have no wallet linked to your profile.';

	/// en: 'None of the connected wallets are linked to your profile.'
	String get noWalletConnectedToYourProfile => 'None of the connected wallets are linked to your profile.';

	/// en: 'Click'
	String get click => 'Click';

	/// en: 'on your selected wallet & link it.'
	String get onSelectedWalletLinkIt => 'on your selected wallet & link it.';

	/// en: 'No wallet can be found'
	String get noWalletCanBeFound => 'No wallet can be found';

	/// en: 'Currently linked with your profile for zaps receiving'
	String get currentlyLinkedMessage => 'Currently linked with your profile for zaps receiving';

	/// en: 'Linked'
	String get linked => 'Linked';

	/// en: 'Link wallet'
	String get linkWallet => 'Link wallet';

	/// en: 'You are about to override your previous wallet and link a new one to your profile, do you wish to proceed?'
	String get linkWalletDesc => 'You are about to override your previous wallet and link a new one to your profile, do you wish to proceed?';

	/// en: 'Copy NWC'
	String get copyNwc => 'Copy NWC';

	/// en: 'NWC has been successfuly copied!'
	String get nwcCopied => 'NWC has been successfuly copied!';

	/// en: 'Delete wallet'
	String get deleteWallet => 'Delete wallet';

	/// en: 'You are about to delete this wallet, do you wish to proceed?'
	String get deleteWalletDesc => 'You are about to delete this wallet, do you wish to proceed?';

	/// en: '{{name}} sent you {{number}} Sats'
	String userSentSat({required Object name, required Object number}) => '${name} sent you ${number} Sats';

	/// en: '{{name}} received from you {{number}} Sats'
	String userReceivedSat({required Object name, required Object number}) => '${name} received from you ${number} Sats';

	/// en: 'You sent {{number}} Sats'
	String ownSentSat({required Object number}) => 'You sent ${number} Sats';

	/// en: 'You received {{number}} Sats'
	String ownReceivedSat({required Object number}) => 'You received ${number} Sats';

	/// en: 'Comment'
	String get comment => 'Comment';

	/// en: 'Support YakiHonne'
	String get supportYakihonne => 'Support YakiHonne';

	/// en: 'Fuel YakiHonne's growth! Your support drives new features and a better experience for everyone.'
	String get fuelYakihonne => 'Fuel YakiHonne\'s growth! Your support drives new features and a better experience for everyone.';

	/// en: '❤︎ Support us'
	String get supportUs => '❤︎ Support us';

	/// en: 'People to follow'
	String get peopleToFollow => 'People to follow';

	/// en: 'Donations'
	String get donations => 'Donations';

	/// en: 'In {{name}}'
	String inTag({required Object name}) => 'In ${name}';

	/// en: 'Share profile'
	String get shareProfile => 'Share profile';

	/// en: 'Share your profile to reach more people, connect with others, and grow your network'
	String get shareProfileDesc => 'Share your profile to reach more people, connect with others, and grow your network';

	/// en: 'more...'
	String get moreDots => 'more...';

	/// en: 'Comments'
	String get comments => 'Comments';

	/// en: 'No comments can be found'
	String get noCommentsCanBeFound => 'No comments can be found';

	/// en: 'Be the first to comment on this video !'
	String get beFirstCommentThisVideo => 'Be the first to comment on this video !';

	/// en: 'Error while loading the video'
	String get errorLoadingVideo => 'Error while loading the video';

	/// en: 'See also'
	String get seeAlso => 'See also';

	/// en: '{{number}} view'
	String viewsNumber({required Object number}) => '${number} view';

	/// en: 'Upvotes'
	String get upvotes => 'Upvotes';

	/// en: 'Downvotes'
	String get downvotes => 'Downvotes';

	/// en: 'Views'
	String get views => 'Views';

	/// en: 'created at {{date1}}, edited on {{date2}}'
	String createdAtEditedAt({required Object date1, required Object date2}) => 'created at ${date1}, edited on ${date2}';

	/// en: 'Loading'
	String get loading => 'Loading';

	/// en: 'Loading thread'
	String get loadingThread => 'Loading thread';

	/// en: 'Release to load more'
	String get releaseToLoad => 'Release to load more';

	/// en: 'finished!'
	String get finished => 'finished!';

	/// en: 'No more data'
	String get noMoreData => 'No more data';

	/// en: 'Refreshed'
	String get refreshed => 'Refreshed';

	/// en: 'Refreshing'
	String get refreshing => 'Refreshing';

	/// en: 'Pull to refresh'
	String get pullToRefresh => 'Pull to refresh';

	/// en: 'Suggested interests'
	String get suggestedInterests => 'Suggested interests';

	/// en: 'Reveal'
	String get reveal => 'Reveal';

	/// en: 'I want to share this revenues'
	String get wantToShareRevenues => 'I want to share this revenues';

	/// en: 'Split revenues with users'
	String get splitRevenuesWithUsers => 'Split revenues with users';

	/// en: 'Add user'
	String get addUser => 'Add user';

	/// en: 'Select a date'
	String get selectAdate => 'Select a date';

	/// en: 'Clear date'
	String get clearDate => 'Clear date';

	/// en: 'Oops! Nothing to show here!'
	String get nothingToShowHere => 'Oops! Nothing to show here!';

	/// en: 'Confirm payment'
	String get confirmPayment => 'Confirm payment';

	/// en: 'Pay with NWC'
	String get payWithNwc => 'Pay with NWC';

	/// en: 'Important'
	String get important => 'Important';

	/// en: 'Adjust volume'
	String get adjustVolume => 'Adjust volume';

	/// en: 'Adjust speed'
	String get adjustSpeed => 'Adjust speed';

	/// en: 'Update interests'
	String get updateInterests => 'Update interests';

	/// en: 'You're using view mode'
	String get usingViewMode => 'You\'re using view mode';

	/// en: 'Sign in with your private key and join the community.'
	String get usingViewModeDesc => 'Sign in with your private key and join the community.';

	/// en: 'No internetAccess'
	String get noInternetAccess => 'No internetAccess';

	/// en: 'Check your modem or router'
	String get checkModelRouter => 'Check your modem or router';

	/// en: 'Reconnect to a wifi'
	String get reconnectWifi => 'Reconnect to a wifi';

	/// en: 'Something went wrong !'
	String get somethingWentWrong => 'Something went wrong !';

	/// en: 'It looks like something happened while loading the data, try again!'
	String get somethingWentWrongDesc => 'It looks like something happened while loading the data, try again!';

	/// en: 'Try again'
	String get tryAgain => 'Try again';

	/// en: 'Post could not be found'
	String get postNotFound => 'Post could not be found';

	/// en: 'user'
	String get user => 'user';

	/// en: 'view'
	String get view => 'view';

	/// en: 'It's live!'
	String get itsLive => 'It\'s live!';

	/// en: '{{contentType}} is live!'
	String contentIsLive({required Object contentType}) => '${contentType} is live!';

	/// en: 'just now'
	String get justNow => 'just now';

	/// en: 'Spread the word by sharing your content everywhere.'
	String get spreadWordSharingContent => 'Spread the word by sharing your content everywhere.';

	/// en: 'Successful relays'
	String get successfulRelays => 'Successful relays';

	/// en: 'No relays can be found'
	String get noRelaysCanBeFound => 'No relays can be found';

	/// en: 'dismiss'
	String get dismiss => 'dismiss';

	/// en: 'You are attempting to login to a deleted account.'
	String get deleteAccountMessage => 'You are attempting to login to a deleted account.';

	/// en: 'Exit'
	String get exit => 'Exit';

	/// en: 'Share content'
	String get shareContent => 'Share content';

	/// en: 'Profile'
	String get profile => 'Profile';

	/// en: 'by'
	String get by => 'by';

	/// en: 'Share link'
	String get shareLink => 'Share link';

	/// en: 'Share image'
	String get shareImage => 'Share image';

	/// en: 'Share note id'
	String get shareNoteId => 'Share note id';

	/// en: 'Share nprofile'
	String get shareNprofile => 'Share nprofile';

	/// en: 'Share naddr'
	String get shareNaddr => 'Share naddr';

	/// en: 'Bio: {{content}}'
	String bio({required Object content}) => 'Bio: ${content}';

	/// en: 'Earn SATs'
	String get earnSats => 'Earn SATs';

	/// en: 'Help us provide more decentralized insights to review this paid note.'
	String get earnSatsDesc => 'Help us provide more decentralized insights to review this paid note.';

	/// en: 'Verifying note'
	String get verifyingNote => 'Verifying note';

	/// en: 'Pick your image'
	String get pickYourImage => 'Pick your image';

	/// en: 'You can upload or paste a url for your preffered image'
	String get uploadPasteUrl => 'You can upload or paste a url for your preffered image';

	/// en: 'back'
	String get back => 'back';

	/// en: 'Camera'
	String get camera => 'Camera';

	/// en: 'Community widgets'
	String get communityWidgets => 'Community widgets';

	/// en: 'My widgets'
	String get myWidgets => 'My widgets';

	/// en: 'Unfollowing...'
	String get pendingUnfollowing => 'Unfollowing...';

	/// en: 'Following...'
	String get pendingFollowing => 'Following...';

	/// en: 'Zappers'
	String get zappers => 'Zappers';

	/// en: 'No zappers can be found.'
	String get noZappersCanBeFound => 'No zappers can be found.';

	/// en: 'Pay & Publish'
	String get payPublish => 'Pay & Publish';

	/// en: 'Note: Ensure that all the content that you provided is final since the publishing is deemed irreversible & the spent SATS are non refundable.'
	String get payPublishNote => 'Note: Ensure that all the content that you provided is final since the publishing is deemed irreversible & the spent SATS are non refundable.';

	/// en: '{{name}} has submitted a paid note'
	String userSubmittedPaidNote({required Object name}) => '${name} has submitted a paid note';

	/// en: 'Get invoice'
	String get getInvoice => 'Get invoice';

	/// en: 'Pay'
	String get pay => 'Pay';

	/// en: 'Compose'
	String get compose => 'Compose';

	/// en: 'Write something...'
	String get writeSomething => 'Write something...';

	/// en: 'A highlighted note for more exposure.'
	String get highlightedNote => 'A highlighted note for more exposure.';

	/// en: 'Type a valid poll question!'
	String get typeValidZapQuestion => 'Type a valid poll question!';

	/// en: 'Poll options'
	String get pollOptions => 'Poll options';

	/// en: 'Minimum satoshis'
	String get minimumSatoshis => 'Minimum satoshis';

	/// en: 'Min sats'
	String get minSats => 'Min sats';

	/// en: 'Max sats'
	String get maxSats => 'Max sats';

	/// en: 'Maximum satoshis'
	String get maximumSatoshis => 'Maximum satoshis';

	/// en: 'Poll close date'
	String get pollCloseDate => 'Poll close date';

	/// en: 'Options: {{number}}'
	String optionsNumber({required Object number}) => 'Options: ${number}';

	/// en: 'Zap splits'
	String get zapSplits => 'Zap splits';

	/// en: 'A minimum amount of 1 is required'
	String get minimumOfOneRequired => 'A minimum amount of 1 is required';

	/// en: 'The value should be between the min and max sats amount'
	String get valueBetweenMinMax => 'The value should be between the min and max sats amount';

	/// en: 'Write a comment (optional)'
	String get writeCommentOptional => 'Write a comment (optional)';

	/// en: 'Split zaps with'
	String get splitZapsWith => 'Split zaps with';

	/// en: 'This user cannot be zapped'
	String get useCannotBeZapped => 'This user cannot be zapped';

	/// en: 'Waiting for the generation of invoices.'
	String get waitingGenerationOfInvoice => 'Waiting for the generation of invoices.';

	/// en: 'An invoice for {{name}} has been generated'
	String userInvoiceGenerated({required Object name}) => 'An invoice for ${name} has been generated';

	/// en: 'Could not create an invoice for this user.'
	String get userInvoiceNotGenerated => 'Could not create an invoice for this user.';

	/// en: 'Pay {{number}} sats'
	String payAmount({required Object number}) => 'Pay ${number} sats';

	/// en: 'Generate invoices'
	String get generateInvoices => 'Generate invoices';

	/// en: 'User was zapped successfuly'
	String get userZappedSuccesfuly => 'User was zapped successfuly';

	/// en: 'A valid title needs to be used'
	String get useValidTitle => 'A valid title needs to be used';

	/// en: 'Error occured when adding the bookmark'
	String get errorAddingBookmark => 'Error occured when adding the bookmark';

	/// en: 'Bookmark list has been added'
	String get bookmarkAdded => 'Bookmark list has been added';

	/// en: 'Vote could not be submitted'
	String get voteNotSubmitted => 'Vote could not be submitted';

	/// en: 'For zap splits, there should be at least one person'
	String get zapSplitsMessage => 'For zap splits, there should be at least one person';

	/// en: 'An error occured while updating the curation'
	String get errorUpdatingCuration => 'An error occured while updating the curation';

	/// en: 'An error occured while adding the curation'
	String get errorAddingCuration => 'An error occured while adding the curation';

	/// en: 'Error occured while deleting content'
	String get errorDeletingContent => 'Error occured while deleting content';

	/// en: 'Error occured while signing the event'
	String get errorSigningEvent => 'Error occured while signing the event';

	/// en: 'Error occured while sending the event'
	String get errorSendingEvent => 'Error occured while sending the event';

	/// en: 'error occured while sending the message'
	String get errorSendingMessage => 'error occured while sending the message';

	/// en: 'User has been muted'
	String get userHasBeenMuted => 'User has been muted';

	/// en: 'User has been unmuted'
	String get userHasBeenUnmuted => 'User has been unmuted';

	/// en: 'message could not be decrypted'
	String get messageCouldNotBeDecrypted => 'message could not be decrypted';

	/// en: 'Interest list has been updated successfuly!'
	String get interestsUpdateMessage => 'Interest list has been updated successfuly!';

	/// en: 'Error occured while generating event'
	String get errorGeneratingEvent => 'Error occured while generating event';

	/// en: 'There should be at least one feed option available.'
	String get oneFeedOptionAvailable => 'There should be at least one feed option available.';

	/// en: 'Wallet has been created successfuly'
	String get walletCreated => 'Wallet has been created successfuly';

	/// en: 'Wallet has been linked successfuly'
	String get walletLinked => 'Wallet has been linked successfuly';

	/// en: 'Error occurred while creating wallet'
	String get errorCreatingWallet => 'Error occurred while creating wallet';

	/// en: 'Wallet cannot be linked. Wrong lighting address'
	String get walletNotLinked => 'Wallet cannot be linked. Wrong lighting address';

	/// en: 'Invalid pairing secret'
	String get invalidPairingSecret => 'Invalid pairing secret';

	/// en: 'Error occured while setting up the token'
	String get errorSettingToken => 'Error occured while setting up the token';

	/// en: 'Nostr wallet connect has been initialized'
	String get nwcInitialized => 'Nostr wallet connect has been initialized';

	/// en: 'You have no wallet linked to your profile, do you wish to link this wallet?'
	String get noWalletLinkedMessage => 'You have no wallet linked to your profile, do you wish to link this wallet?';

	/// en: 'Error occured while using wallet!'
	String get errorUsingWallet => 'Error occured while using wallet!';

	/// en: 'Make sure you submit a valid data'
	String get submitValidData => 'Make sure you submit a valid data';

	/// en: 'Make sure you submit a valid invoice'
	String get submitValidInvoice => 'Make sure you submit a valid invoice';

	/// en: 'Payment succeeded'
	String get paymentSucceeded => 'Payment succeeded';

	/// en: 'Payment failed'
	String get paymentFailed => 'Payment failed';

	/// en: 'Not enough balance to make this payment.'
	String get notEnoughBalance => 'Not enough balance to make this payment.';

	/// en: 'Permission to pay invoices is not granted.'
	String get permissionInvoiceNotGranted => 'Permission to pay invoices is not granted.';

	/// en: 'All the users have been zapped!'
	String get allUsersZapped => 'All the users have been zapped!';

	/// en: 'Partial users are zapped!'
	String get partialUsersZapped => 'Partial users are zapped!';

	/// en: 'No user has been zapped!'
	String get noUserZapped => 'No user has been zapped!';

	/// en: 'Error occured while zapping users'
	String get errorZappingUsers => 'Error occured while zapping users';

	/// en: 'Select a default wallet in the settings.'
	String get selectDefaultWallet => 'Select a default wallet in the settings.';

	/// en: 'No invoices are available'
	String get noInvoiceAvailable => 'No invoices are available';

	/// en: 'Invoice has been paid successfuly'
	String get invoicePaid => 'Invoice has been paid successfuly';

	/// en: 'Error occured while paying using invoice'
	String get errorPayingInvoice => 'Error occured while paying using invoice';

	/// en: 'Error while using external wallet.'
	String get errorUsingExternalWallet => 'Error while using external wallet.';

	/// en: 'Payment Surpasses the maximum amount allowed.'
	String get paymentSurpassMax => 'Payment Surpasses the maximum amount allowed.';

	/// en: 'Error occured while sending sats'
	String get errorSendingSats => 'Error occured while sending sats';

	/// en: 'Set a sats amount greater than 0'
	String get setSatsMoreThanZero => 'Set a sats amount greater than 0';

	/// en: 'Process has been completed'
	String get processCompleted => 'Process has been completed';

	/// en: 'Relaying stuff...'
	String get relayingStuff => 'Relaying stuff...';

	/// en: 'Amber app is not installed'
	String get amberNotInstalled => 'Amber app is not installed';

	/// en: 'You are already logged in!'
	String get alreadyLoggedIn => 'You are already logged in!';

	/// en: 'You are logged in!'
	String get loggedIn => 'You are logged in!';

	/// en: 'Attempt to connect with Amber has been rejected.'
	String get attemptConnectAmber => 'Attempt to connect with Amber has been rejected.';

	/// en: 'Error ocurred while uploading image'
	String get errorUploadingImage => 'Error ocurred while uploading image';

	/// en: 'Invalid private key!'
	String get invalidPrivateKey => 'Invalid private key!';

	/// en: 'Invalid hex key!'
	String get invalidHexKey => 'Invalid hex key!';

	/// en: 'Fetching article'
	String get fetchingArticle => 'Fetching article';

	/// en: 'Article could not be found'
	String get articleNotFound => 'Article could not be found';

	/// en: 'Fetching curation'
	String get fetchingCuration => 'Fetching curation';

	/// en: 'Curation could not be found'
	String get curationNotFound => 'Curation could not be found';

	/// en: 'Fetching smart widget'
	String get fetchingSmartWidget => 'Fetching smart widget';

	/// en: 'Smart widget could not be found'
	String get smartWidgetNotFound => 'Smart widget could not be found';

	/// en: 'Fetching video'
	String get fetchingVideo => 'Fetching video';

	/// en: 'Video could not be found'
	String get videoNotFound => 'Video could not be found';

	/// en: 'Fetching note'
	String get fetchingNote => 'Fetching note';

	/// en: 'Note could not be found'
	String get noteNotFound => 'Note could not be found';

	/// en: 'Event could not be found'
	String get eventNotFound => 'Event could not be found';

	/// en: 'Verified note could not be found'
	String get verifiedNoteNotFound => 'Verified note could not be found';

	/// en: 'Event could not be recognized'
	String get eventNotRecognized => 'Event could not be recognized';

	/// en: 'Fetching event from user's relays'
	String get fetchingEventUserRelays => 'Fetching event from user\'s relays';

	/// en: 'Fetching profile'
	String get fetchingProfile => 'Fetching profile';

	/// en: 'Fetching event'
	String get fetchingEvent => 'Fetching event';

	/// en: 'You are logged in to Yakihonne's chest'
	String get loggedToYakiChest => 'You are logged in to Yakihonne\'s chest';

	/// en: 'Error occured while logging in to Yakihonne's chest'
	String get errorLoggingYakiChest => 'Error occured while logging in to Yakihonne\'s chest';

	/// en: 'Relay already in use'
	String get relayInUse => 'Relay already in use';

	/// en: 'This is a community relay. You can add it from Relays settings.'
	String get communityRelayNotAdded => 'This is a community relay. You can add it from Relays settings.';

	/// en: 'Error occured while connecting to relay'
	String get errorConnectingRelay => 'Error occured while connecting to relay';

	/// en: 'Make sure to get a valid lud16/lud06.'
	String get submitValidLud => 'Make sure to get a valid lud16/lud06.';

	/// en: 'Error occured while updating data'
	String get errorUpdatingData => 'Error occured while updating data';

	/// en: 'Updated successfuly'
	String get updatedSuccesfuly => 'Updated successfuly';

	/// en: 'Relays list has been updated'
	String get relaysListUpdated => 'Relays list has been updated';

	/// en: 'Could not update relays list'
	String get couldNotUpdateRelaysList => 'Could not update relays list';

	/// en: 'Error occured while updating relays list'
	String get errorUpdatingRelaysList => 'Error occured while updating relays list';

	/// en: 'Error occured while claimaing a reward'
	String get errorClaimingReward => 'Error occured while claimaing a reward';

	/// en: 'Error occured while decoding data'
	String get errorDecodingData => 'Error occured while decoding data';

	/// en: 'Logging in...'
	String get loggingIn => 'Logging in...';

	/// en: 'Logging out...'
	String get loggingOut => 'Logging out...';

	/// en: 'Disconnecting...'
	String get disconnecting => 'Disconnecting...';

	/// en: 'Your rating has been submitted, check your rewards page to claim your rating reward'
	String get ratingSubmittedCheckReward => 'Your rating has been submitted, check your rewards page to claim your rating reward';

	/// en: 'Error occured while submitting your rating'
	String get errorSubmittingRating => 'Error occured while submitting your rating';

	/// en: 'Your verified note has been added, check your rewards page to claim your writing reward'
	String get verifiedNoteAdded => 'Your verified note has been added, check your rewards page to claim your writing reward';

	/// en: 'Error occured while adding your verified note'
	String get errorAddingVerifiedNote => 'Error occured while adding your verified note';

	/// en: 'Your rating has been deleted'
	String get ratingDeleted => 'Your rating has been deleted';

	/// en: 'Error occured while deleting your rating'
	String get errorDeletingRating => 'Error occured while deleting your rating';

	/// en: 'Auto-saved article has been deleted'
	String get autoSavedArticleDeleted => 'Auto-saved article has been deleted';

	/// en: 'Your article has been published!'
	String get articlePublished => 'Your article has been published!';

	/// en: 'An error occured while adding the article'
	String get errorAddingArticle => 'An error occured while adding the article';

	/// en: 'Write down a valid note!'
	String get writeValidNote => 'Write down a valid note!';

	/// en: 'Make sure to set up your outbox relays'
	String get setOutboxRelays => 'Make sure to set up your outbox relays';

	/// en: 'Note has been published!'
	String get notePublished => 'Note has been published!';

	/// en: 'Paid note has been published!'
	String get paidNotePublished => 'Paid note has been published!';

	/// en: 'It seemse that you didn't pay the invoice, recheck again'
	String get invoiceNotPayed => 'It seemse that you didn\'t pay the invoice, recheck again';

	/// en: 'Auto-saved smart widget has been deleted'
	String get autoSavedSMdeleted => 'Auto-saved smart widget has been deleted';

	/// en: 'Error occured while uploading the media'
	String get errorUploadingMedia => 'Error occured while uploading the media';

	/// en: 'Smart widget has been published successfuly'
	String get smartWidgetPublishedSuccessfuly => 'Smart widget has been published successfuly';

	/// en: 'An error occured while adding the smart widget'
	String get errorAddingWidget => 'An error occured while adding the smart widget';

	/// en: 'Make sure to set all the required content.'
	String get setAllRequiredContent => 'Make sure to set all the required content.';

	/// en: 'No event with this id can be found!'
	String get noEventIdCanBeFound => 'No event with this id can be found!';

	/// en: 'This event is not a valid video event!'
	String get notValidVideoEvent => 'This event is not a valid video event!';

	/// en: 'This nevent has an empty url'
	String get emptyVideoUrl => 'This nevent has an empty url';

	/// en: 'Please submit a valid video event'
	String get submitValidVideoEvent => 'Please submit a valid video event';

	/// en: 'Error occured while uploading the video'
	String get errorUploadingVideo => 'Error occured while uploading the video';

	/// en: 'An error occured while adding the video'
	String get errorAddingVideo => 'An error occured while adding the video';

	/// en: 'Make sure to submit valid minimum & maximum satoshis'
	String get submitMinMaxSats => 'Make sure to submit valid minimum & maximum satoshis';

	/// en: 'Make sure to submit valid close date.'
	String get submitValidCloseDate => 'Make sure to submit valid close date.';

	/// en: 'Make sure to submit valid options.'
	String get submitValidOptions => 'Make sure to submit valid options.';

	/// en: 'Poll zap has been published!'
	String get pollZapPublished => 'Poll zap has been published!';

	/// en: 'Relays could not be reached'
	String get relaysNotReached => 'Relays could not be reached';

	/// en: 'Login to Yakihonne's chest, accumulate points by being active on the platform and win precious awards!'
	String get loginYakiChestPoints => 'Login to Yakihonne\'s chest, accumulate points by being active on the platform and win precious awards!';

	/// en: 'Inaccessible link'
	String get inaccessibleLink => 'Inaccessible link';

	/// en: 'Media exceeds the maximum size which is 21 mb'
	String get mediaExceedsMaxSize => 'Media exceeds the maximum size which is 21 mb';

	/// en: 'Fetching user inbox relays'
	String get fetchingUserInboxRelays => 'Fetching user inbox relays';

	/// en: '{{name}} zapped you {{number}} sats'
	String userZappedYou({required Object name, required Object number}) => '${name} zapped you ${number} sats';

	/// en: '{{name}} reacted {{reaction}} to you'
	String userReactedYou({required Object name, required Object reaction}) => '${name} reacted ${reaction} to you';

	/// en: 'Get notified when someone highlights your content.'
	String get highlightsDesc => 'Get notified when someone highlights your content.';

	/// en: '{{name}} highlighted from your article'
	String userHighlightedFromYourArticle({required Object name}) => '${name} highlighted from your article';

	/// en: '{{name}} highlighted from your note'
	String userHighlightedFromYourNote({required Object name}) => '${name} highlighted from your note';

	/// en: '{{name}} highlighted your content'
	String userHighlightedYourContent({required Object name}) => '${name} highlighted your content';

	/// en: '{{name}} reposted your content'
	String userRepostedYou({required Object name}) => '${name} reposted your content';

	/// en: '{{name}} mentioned you in a comment'
	String userMentionedYouInComment({required Object name}) => '${name} mentioned you in a comment';

	/// en: '{{name}} mentioned you in a note'
	String userMentionedYouInNote({required Object name}) => '${name} mentioned you in a note';

	/// en: '{{name}} mentioned you in a paid note'
	String userMentionedYouInPaidNote({required Object name}) => '${name} mentioned you in a paid note';

	/// en: '{{name}} mentioned you in an article'
	String userMentionedYouInArticle({required Object name}) => '${name} mentioned you in an article';

	/// en: '{{name}} mentioned you in a video'
	String userMentionedYouInVideo({required Object name}) => '${name} mentioned you in a video';

	/// en: '{{name}} mentioned you in a curation'
	String userMentionedYouInCuration({required Object name}) => '${name} mentioned you in a curation';

	/// en: '{{name}} mentioned you in a smart widget'
	String userMentionedYouInSmartWidget({required Object name}) => '${name} mentioned you in a smart widget';

	/// en: '{{name}} mentioned you in a poll'
	String userMentionedYouInPoll({required Object name}) => '${name} mentioned you in a poll';

	/// en: '{{name}} published a paid note'
	String userPublishedPaidNote({required Object name}) => '${name} published a paid note';

	/// en: '{{name}} published a new premium note'
	String userPublishedPremiumNote({required Object name}) => '${name} published a new premium note';

	/// en: '{{name}} published an article'
	String userPublishedArticle({required Object name}) => '${name} published an article';

	/// en: '{{name}} published a new premium article'
	String userPublishedPremiumArticle({required Object name}) => '${name} published a new premium article';

	/// en: '{{name}} published a video'
	String userPublishedVideo({required Object name}) => '${name} published a video';

	/// en: '{{name}} published a curation'
	String userPublishedCuration({required Object name}) => '${name} published a curation';

	/// en: '{{name}} published a smart widget'
	String userPublishedSmartWidget({required Object name}) => '${name} published a smart widget';

	/// en: '{{name}} published a poll'
	String userPublishedPoll({required Object name}) => '${name} published a poll';

	/// en: '{{name}} zapped your article {{number}} sats'
	String userZappedYourArticle({required Object name, required Object number}) => '${name} zapped your article ${number} sats';

	/// en: '{{name}} zapped your curation {{number}} sats'
	String userZappedYourCuration({required Object name, required Object number}) => '${name} zapped your curation ${number} sats';

	/// en: '{{name}} zapped your video {{number}} sats'
	String userZappedYourVideo({required Object name, required Object number}) => '${name} zapped your video ${number} sats';

	/// en: '{{name}} zapped your smart widget {{number}} sats'
	String userZappedYourSmartWidget({required Object name, required Object number}) => '${name} zapped your smart widget ${number} sats';

	/// en: '{{name}} zapped your poll {{number}} sats'
	String userZappedYourPoll({required Object name, required Object number}) => '${name} zapped your poll ${number} sats';

	/// en: '{{name}} zapped your note {{number}} sats'
	String userZappedYourNote({required Object name, required Object number}) => '${name} zapped your note ${number} sats';

	/// en: '{{name}} zapped your paid note {{number}} sats'
	String userZappedYourPaidNote({required Object name, required Object number}) => '${name} zapped your paid note ${number} sats';

	/// en: '{{name}} reacted {{reaction}} to your article'
	String userReactedYourArticle({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your article';

	/// en: '{{name}} reacted {{reaction}} to your curation'
	String userReactedYourCuration({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your curation';

	/// en: '{{name}} reacted {{reaction}} to your video'
	String userReactedYourVideo({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your video';

	/// en: '{{name}} reacted {{reaction}} to your smart widget'
	String userReactedYourSmartWidget({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your smart widget';

	/// en: '{{name}} reacted {{reaction}} to your poll'
	String userReactedYourPoll({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your poll';

	/// en: '{{name}} reacted {{reaction}} to your note'
	String userReactedYourNote({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your note';

	/// en: '{{name}} reacted {{reaction}} to your paid note'
	String userReactedYourPaidNote({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your paid note';

	/// en: '{{name}} reacted {{reaction}} to your message'
	String userReactedYourMessage({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your message';

	/// en: '{{name}} reposted your note'
	String userRepostedYourNote({required Object name}) => '${name} reposted your note';

	/// en: '{{name}} reposted your paid note'
	String userRepostedYourPaidNote({required Object name}) => '${name} reposted your paid note';

	/// en: '{{name}} replied to your article'
	String userRepliedYourArticle({required Object name}) => '${name} replied to your article';

	/// en: '{{name}} replied to your curation'
	String userRepliedYourCuration({required Object name}) => '${name} replied to your curation';

	/// en: '{{name}} replied to your video'
	String userRepliedYourVideo({required Object name}) => '${name} replied to your video';

	/// en: '{{name}} replied to your smart widget'
	String userRepliedYourSmartWidget({required Object name}) => '${name} replied to your smart widget';

	/// en: '{{name}} replied to your poll'
	String userRepliedYourPoll({required Object name}) => '${name} replied to your poll';

	/// en: '{{name}} replied to your note'
	String userRepliedYourNote({required Object name}) => '${name} replied to your note';

	/// en: '{{name}} replied to your paid note'
	String userRepliedYourPaidNote({required Object name}) => '${name} replied to your paid note';

	/// en: '{{name}} commented on your article'
	String userCommentedYourArticle({required Object name}) => '${name} commented on your article';

	/// en: '{{name}} commented on your curation'
	String userCommentedYourCuration({required Object name}) => '${name} commented on your curation';

	/// en: '{{name}} commented on your video'
	String userCommentedYourVideo({required Object name}) => '${name} commented on your video';

	/// en: '{{name}} commented on your smart widget'
	String userCommentedYourSmartWidget({required Object name}) => '${name} commented on your smart widget';

	/// en: '{{name}} commented on your poll'
	String userCommentedYourPoll({required Object name}) => '${name} commented on your poll';

	/// en: '{{name}} commented on your note'
	String userCommentedYourNote({required Object name}) => '${name} commented on your note';

	/// en: '{{name}} commented on your paid note'
	String userCommentedYourPaidNote({required Object name}) => '${name} commented on your paid note';

	/// en: '{{name}} quoted your article'
	String userQuotedYourArticle({required Object name}) => '${name} quoted your article';

	/// en: '{{name}} quoted your curation'
	String userQuotedYourCuration({required Object name}) => '${name} quoted your curation';

	/// en: '{{name}} quoted your video'
	String userQuotedYourVideo({required Object name}) => '${name} quoted your video';

	/// en: '{{name}} quoted your note'
	String userQuotedYourNote({required Object name}) => '${name} quoted your note';

	/// en: '{{name}} quoted your paid note'
	String userQuotedYourPaidNote({required Object name}) => '${name} quoted your paid note';

	/// en: '{{name}} reacted {{reaction}} to an article you were mentioned in'
	String userReactedArticleYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to an article you were mentioned in';

	/// en: '{{name}} reacted {{reaction}} to a curation you were mentioned in'
	String userReactedCurationYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a curation you were mentioned in';

	/// en: '{{name}} reacted {{reaction}} to a video you were mentioned in'
	String userReactedVideoYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a video you were mentioned in';

	/// en: '{{name}} reacted {{reaction}} to a smart widget you were mentioned in'
	String userReactedSmartWidgetYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a smart widget you were mentioned in';

	/// en: '{{name}} reacted {{reaction}} to a poll you were mentioned in'
	String userReactedPollYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a poll you were mentioned in';

	/// en: '{{name}} reacted {{reaction}} to a note you were mentioned in'
	String userReactedNoteYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a note you were mentioned in';

	/// en: '{{name}} reacted {{reaction}} to a paid note you were mentioned in'
	String userReactedPaidNoteYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a paid note you were mentioned in';

	/// en: '{{name}} reposted a note you were mentioned in'
	String userRepostedNoteYouIn({required Object name}) => '${name} reposted a note you were mentioned in';

	/// en: '{{name}} reposted a paid note you were mentioned in'
	String userRepostedPaidNoteYouIn({required Object name}) => '${name} reposted a paid note you were mentioned in';

	/// en: '{{name}} replied to a article you were mentioned in'
	String userRepliedArticleYouIn({required Object name}) => '${name} replied to a article you were mentioned in';

	/// en: '{{name}} replied to a curation you were mentioned in'
	String userRepliedCurationYouIn({required Object name}) => '${name} replied to a curation you were mentioned in';

	/// en: '{{name}} replied to a video you were mentioned in'
	String userRepliedVideoYouIn({required Object name}) => '${name} replied to a video you were mentioned in';

	/// en: '{{name}} replied to a smart widget you were mentioned in'
	String userRepliedSmartWidgetYouIn({required Object name}) => '${name} replied to a smart widget you were mentioned in';

	/// en: '{{name}} replied to a poll you were mentioned in'
	String userRepliedPollYouIn({required Object name}) => '${name} replied to a poll you were mentioned in';

	/// en: '{{name}} replied to a note you were mentioned in'
	String userRepliedNoteYouIn({required Object name}) => '${name} replied to a note you were mentioned in';

	/// en: '{{name}} replied to a paid note you were mentioned in'
	String userRepliedPaidNoteYouIn({required Object name}) => '${name} replied to a paid note you were mentioned in';

	/// en: '{{name}} commented on an article you were mentioned in'
	String userCommentedArticleYouIn({required Object name}) => '${name} commented on an article you were mentioned in';

	/// en: '{{name}} commented on a curation you were mentioned in'
	String userCommentedCurationYouIn({required Object name}) => '${name} commented on a curation you were mentioned in';

	/// en: '{{name}} commented on a video you were mentioned in'
	String userCommentedVideoYouIn({required Object name}) => '${name} commented on a video you were mentioned in';

	/// en: '{{name}} commented on a smart you were mentioned in widget'
	String userCommentedSmartWidgetYouIn({required Object name}) => '${name} commented on a smart you were mentioned in widget';

	/// en: '{{name}} commented on a poll you were mentioned in'
	String userCommentedPollYouIn({required Object name}) => '${name} commented on a poll you were mentioned in';

	/// en: '{{name}} commented on a note you were mentioned in'
	String userCommentedNoteYouIn({required Object name}) => '${name} commented on a note you were mentioned in';

	/// en: '{{name}} commented on a paid you were mentioned in note'
	String userCommentedPaidNoteYouIn({required Object name}) => '${name} commented on a paid you were mentioned in note';

	/// en: '{{name}} quoted an article you were mentioned in'
	String userQuotedArticleYouIn({required Object name}) => '${name} quoted an article you were mentioned in';

	/// en: '{{name}} quoted a curation you were mentioned in'
	String userQuotedCurationYouIn({required Object name}) => '${name} quoted a curation you were mentioned in';

	/// en: '{{name}} quoted a video you were mentioned in'
	String userQuotedVideoYouIn({required Object name}) => '${name} quoted a video you were mentioned in';

	/// en: '{{name}} quoted a note you were mentioned in'
	String userQuotedNoteYouIn({required Object name}) => '${name} quoted a note you were mentioned in';

	/// en: '{{name}} quoted a paid note you were mentioned in'
	String userQuotedPaidNoteYouIn({required Object name}) => '${name} quoted a paid note you were mentioned in';

	/// en: '{{name}} reacted with {{reaction}}'
	String reactedWith({required Object name, required Object reaction}) => '${name} reacted with ${reaction}';

	/// en: 'Your verified note has been sealed.'
	String get verifiedNoteSealed => 'Your verified note has been sealed.';

	/// en: 'An verified note you have rated has been sealed.'
	String get verifiedNoteRateSealed => 'An verified note you have rated has been sealed.';

	/// en: '{{name}}'s video'
	String userNewVideo({required Object name}) => '${name}\'s video';

	/// en: 'Title: {{description}}'
	String titleData({required Object description}) => 'Title: ${description}';

	/// en: 'checkout my video'
	String get checkoutVideo => 'checkout my video';

	/// en: 'YakiHonne's notification'
	String get yakihonneNotification => 'YakiHonne\'s notification';

	/// en: 'Unknown's verified note'
	String get unknownVerifiedNote => 'Unknown\'s verified note';

	/// en: '{{name}}'s replied'
	String userReply({required Object name}) => '${name}\'s replied';

	/// en: '{{name}}'s new paid note'
	String userPaidNote({required Object name}) => '${name}\'s new paid note';

	/// en: 'Content: {{description}}'
	String contentData({required Object description}) => 'Content: ${description}';

	/// en: 'check out my paid note'
	String get checkoutPaidNote => 'check out my paid note';

	/// en: '{{name}}'s new curation'
	String userNewCuration({required Object name}) => '${name}\'s new curation';

	/// en: '{{name}}'s new article'
	String userNewArticle({required Object name}) => '${name}\'s new article';

	/// en: '{{name}}'s new smart widget'
	String userNewSmartWidget({required Object name}) => '${name}\'s new smart widget';

	/// en: 'check out my article'
	String get checkoutArticle => 'check out my article';

	/// en: 'check out my curation'
	String get checkoutCuration => 'check out my curation';

	/// en: 'check out my smart widget'
	String get checkoutSmartWidget => 'check out my smart widget';

	/// en: 'Language preferences'
	String get languagePreferences => 'Language preferences';

	/// en: 'Content Translation'
	String get contentTranslation => 'Content Translation';

	/// en: 'App language'
	String get appLanguage => 'App language';

	/// en: 'Api key (required)'
	String get apiKeyRequired => 'Api key (required)';

	/// en: 'Get API Key'
	String get getApiKey => 'Get API Key';

	/// en: 'See translation'
	String get seeTranslation => 'See translation';

	/// en: 'Seen on'
	String get seenOn => 'Seen on';

	/// en: 'See original'
	String get seeOriginal => 'See original';

	/// en: 'Plan'
	String get plan => 'Plan';

	/// en: 'Free'
	String get free => 'Free';

	/// en: 'Pro'
	String get pro => 'Pro';

	/// en: 'Error occured while translating content.'
	String get errorTranslating => 'Error occured while translating content.';

	/// en: 'Missing API Key or expired subscription. Check Settings -> Language Preferences for more.'
	String get errorMissingKey => 'Missing API Key or expired subscription. Check Settings -> Language Preferences for more.';

	/// en: 'Coming soon'
	String get comingSoon => 'Coming soon';

	/// en: 'Content'
	String get content => 'Content';

	/// en: 'Expires on: {{date}}'
	String expiresOn({required Object date}) => 'Expires on: ${date}';

	/// en: 'Collapse note'
	String get collapseNote => 'Collapse note';

	/// en: 'Reactions'
	String get reactions => 'Reactions';

	/// en: 'Reposts'
	String get reposts => 'Reposts';

	/// en: 'Notifications are disabled!'
	String get notifDisabled => 'Notifications are disabled!';

	/// en: 'Notifications are disabled for this type, you can enable it in the notifications settings.'
	String get notifDisabledMessage => 'Notifications are disabled for this type, you can enable it in the notifications settings.';

	/// en: 'There should be at least one notification option available.'
	String get oneNotifOptionAvailable => 'There should be at least one notification option available.';

	/// en: 'Read all'
	String get readAll => 'Read all';

	/// en: 'Username is taken'
	String get usernameTaken => 'Username is taken';

	/// en: 'Username is required'
	String get usernameRequired => 'Username is required';

	/// en: 'Please ensure you securely save your NWC connection phrase, as we cannot assist with recovering lost wallets.'
	String get deleteWalletConfirmation => 'Please ensure you securely save your NWC connection phrase, as we cannot assist with recovering lost wallets.';

	/// en: 'Unsupported kind'
	String get unsupportedKind => 'Unsupported kind';

	/// en: 'Crashlytics'
	String get analyticsCrashlytics => 'Crashlytics';

	/// en: 'Crashlytics & cache'
	String get analyticsCache => 'Crashlytics & cache';

	/// en: 'Crashlytics have been turned on.'
	String get analyticsCacheOn => 'Crashlytics have been turned on.';

	/// en: 'Crashlytics have been turned off.'
	String get analyticsCacheOff => 'Crashlytics have been turned off.';

	/// en: 'You share no crashlytics with us at the moment.'
	String get shareNoUsage => 'You share no crashlytics with us at the moment.';

	/// en: 'Want to share crashlytics?'
	String get wantShareAnalytics => 'Want to share crashlytics?';

	/// en: 'YakiHonne's crashlytics'
	String get yakihonneAnCr => 'YakiHonne\'s crashlytics';

	/// en: 'Collecting anonymized crashlytics is vital for refining our app's features and user experience. It enables us to identify user preferences, enhance popular features, and make informed optimizations, ensuring a more personalized and efficient app for our users.'
	String get crashlyticsTerms => 'Collecting anonymized crashlytics is vital for refining our app\'s features and user experience. It enables us to identify user preferences, enhance popular features, and make informed optimizations, ensuring a more personalized and efficient app for our users.';

	/// en: 'We collect anonymised crashlytics to improve the app experience.'
	String get collectAnonymised => 'We collect anonymised crashlytics to improve the app experience.';

	/// en: 'Link wallet with your profile'
	String get linkWalletToProfile => 'Link wallet with your profile';

	/// en: 'The linked wallet is going to be used to receive sats'
	String get linkWalletToProfileDesc => 'The linked wallet is going to be used to receive sats';

	/// en: 'You have no wallet linked to your profile consider linking one of yours in the menu above'
	String get noWalletLinked => 'You have no wallet linked to your profile consider linking one of yours in the menu above';

	/// en: 'Add poll'
	String get addPoll => 'Add poll';

	/// en: 'Browse polls'
	String get browsePolls => 'Browse polls';

	/// en: 'MACI poll'
	String get maciPolls => 'MACI poll';

	/// en: 'Beta'
	String get beta => 'Beta';

	/// en: 'Choose a poll type'
	String get choosePollType => 'Choose a poll type';

	/// en: 'Created'
	String get created => 'Created';

	/// en: 'Tallying'
	String get tallying => 'Tallying';

	/// en: 'Ended'
	String get ended => 'Ended';

	/// en: 'Closed'
	String get closed => 'Closed';

	/// en: 'Vote results by'
	String get voteResultsBy => 'Vote results by';

	/// en: 'votes'
	String get votes => 'votes';

	/// en: 'Voice credit'
	String get voiceCredit => 'Voice credit';

	/// en: 'View details'
	String get viewDetails => 'View details';

	/// en: 'Signup'
	String get signup => 'Signup';

	/// en: 'Could not download proofs'
	String get notDownloadProof => 'Could not download proofs';

	/// en: 'Name'
	String get name => 'Name';

	/// en: 'Status'
	String get status => 'Status';

	/// en: 'Circuit'
	String get circuit => 'Circuit';

	/// en: 'Voting system'
	String get votingSystem => 'Voting system';

	/// en: 'Proof system'
	String get proofSystem => 'Proof system';

	/// en: 'Gas station'
	String get gasStation => 'Gas station';

	/// en: '(total fund)'
	String get totalFund => '(total fund)';

	/// en: 'Round start'
	String get roundStart => 'Round start';

	/// en: 'Round end'
	String get roundEnd => 'Round end';

	/// en: 'Operator'
	String get operator => 'Operator';

	/// en: 'Contract creator'
	String get contractCreator => 'Contract creator';

	/// en: 'Contract address'
	String get contractAddress => 'Contract address';

	/// en: 'Block height'
	String get blockHeight => 'Block height';

	/// en: '{{number}} (at contract creation)'
	String atContractCreation({required Object number}) => '${number} (at contract creation)';

	/// en: 'ZK proofs'
	String get zkProofs => 'ZK proofs';

	/// en: 'Download proofs'
	String get downloadZkProofs => 'Download proofs';

	/// en: 'Wallet Connection String'
	String get walletConnectionString => 'Wallet Connection String';

	/// en: 'Please make sure to securely copy or export your wallet connection string. We do not store this information, and if lost, it cannot be recovered.'
	String get walletConnectionStringDesc => 'Please make sure to securely copy or export your wallet connection string. We do not store this information, and if lost, it cannot be recovered.';

	/// en: 'Export'
	String get export => 'Export';

	/// en: 'Log out'
	String get logout => 'Log out';

	/// en: 'Export & log out'
	String get exportAndLogout => 'Export & log out';

	/// en: 'It looks like you have wallets linked to your account. Please download your wallet secrets before logging out.'
	String get exportWalletsDesc => 'It looks like you have wallets linked to your account. Please download your wallet secrets before logging out.';

	/// en: 'Manage wallets'
	String get manageWallets => 'Manage wallets';

	/// en: 'Round duration'
	String get roundDuration => 'Round duration';

	/// en: 'Starts at: {{date}}'
	String startAt({required Object date}) => 'Starts at: ${date}';

	/// en: 'Log in'
	String get loginAction => 'Log in';

	/// en: 'Add picture'
	String get addPicture => 'Add picture';

	/// en: 'Edit picture'
	String get editPicture => 'Edit picture';

	/// en: 'Export keys'
	String get exportKeys => 'Export keys';

	/// en: 'Muted user'
	String get mutedUser => 'Muted user';

	/// en: 'Inaccessible content'
	String get unaccessibleContent => 'Inaccessible content';

	/// en: 'You have muted this user, consider unmuting to view this content'
	String get mutedUserDesc => 'You have muted this user, consider unmuting to view this content';

	/// en: 'This comment is hidden'
	String get commentHidden => 'This comment is hidden';

	/// en: 'Upcoming'
	String get upcoming => 'Upcoming';

	/// en: 'Export credentials'
	String get exportCredentials => 'Export credentials';

	/// en: 'Log in to Yakihonne'
	String get loginToYakihonne => 'Log in to Yakihonne';

	/// en: '✦ Built on Nostr'
	String get loginBuiltOnNostr => '✦ Built on Nostr';

	/// en: 'Your keys. Your voice. Your audience.'
	String get loginTagline => 'Your keys.\nYour voice.\nYour audience.';

	/// en: 'Yakihonne is a social client built on the Nostr protocol. No accounts. No servers holding your content. Just your key.'
	String get loginPlatformDesc => 'Yakihonne is a social client built on the Nostr protocol. No accounts. No servers holding your content. Just your key.';

	/// en: 'Self-sovereign identity'
	String get loginFactSelfSovereign => 'Self-sovereign identity';

	/// en: 'Lightning payments'
	String get loginFactLightning => 'Lightning payments';

	/// en: 'Censorship-resistant'
	String get loginFactCensorshipResistant => 'Censorship-resistant';

	/// en: 'Relay-redundant'
	String get loginFactRelayRedundant => 'Relay-redundant';

	/// en: 'Already a user?'
	String get alreadyUser => 'Already a user?';

	/// en: 'Create poll'
	String get createPoll => 'Create poll';

	/// en: 'Gas station (total funded)'
	String get gasStationTotal => 'Gas station (total funded)';

	/// en: 'Gas station (remaining balance)'
	String get gasStationRemaining => 'Gas station (remaining balance)';

	/// en: 'Paste'
	String get paste => 'Paste';

	/// en: 'Manual'
	String get manual => 'Manual';

	/// en: 'Contacts'
	String get contacts => 'Contacts';

	/// en: 'Type lightning Address, Lightning invoice or LNURL'
	String get typeManualDesc => 'Type lightning Address, Lightning invoice or LNURL';

	/// en: 'Please use valid payment request'
	String get useValidPaymentRequest => 'Please use valid payment request';

	/// en: 'Save'
	String get save => 'Save';

	/// en: 'Image has been downloaded to your gallery'
	String get saveImageGallery => 'Image has been downloaded to your gallery';

	/// en: 'Error occured while downloading the image'
	String get errorSavingImage => 'Error occured while downloading the image';

	/// en: 'Image has been copied to your Clipboard'
	String get copyImageGallery => 'Image has been copied to your Clipboard';

	/// en: 'Error occured while copying the image'
	String get errorCopyImage => 'Error occured while copying the image';

	/// en: 'Scan'
	String get scan => 'Scan';

	/// en: 'Invalid lightning address'
	String get invalidLightningAddress => 'Invalid lightning address';

	/// en: 'You are about to delete your account, do you wish to proceed?'
	String get deleteAccountDesc => 'You are about to delete your account, do you wish to proceed?';

	/// en: 'Payment failed: check the validity of this invoice'
	String get paymentFailedInvoice => 'Payment failed: check the validity of this invoice';

	/// en: 'Set a valid sats amount'
	String get validSatsAmount => 'Set a valid sats amount';

	/// en: 'Placeholder'
	String get placeholder => 'Placeholder';

	/// en: 'Input field customization'
	String get inputFieldCustomization => 'Input field customization';

	/// en: 'Add input field'
	String get addInputField => 'Add input field';

	/// en: 'Add button'
	String get addButton => 'Add button';

	/// en: 'Select image'
	String get selectImage => 'Select image';

	/// en: 'Move left'
	String get moveLeft => 'Move left';

	/// en: 'Move right'
	String get moveRight => 'Move right';

	/// en: 'There should be at least one button available'
	String get buttonRequired => 'There should be at least one button available';

	/// en: 'It looks like you're using one of the custom functions that requires an input field component without embedding one in your smart widget, please add an input field so the function works properly.'
	String get missingInputDesc => 'It looks like you\'re using one of the custom functions that requires an input field component without embedding one in your smart widget, please add an input field so the function works properly.';

	/// en: 'Countdown'
	String get countdown => 'Countdown';

	/// en: 'Content ends at'
	String get contentEndsAt => 'Content ends at';

	/// en: 'Countdown time is mandatory'
	String get countdownTime => 'Countdown time is mandatory';

	/// en: 'Content ends date is mandatory'
	String get contentEndsDate => 'Content ends date is mandatory';

	/// en: 'Lightning address is mandatory'
	String get lnMandatory => 'Lightning address is mandatory';

	/// en: 'At least one profile is mandatory'
	String get pubkeysMandatory => 'At least one profile is mandatory';

	/// en: 'Buttons urls are mandatory'
	String get buttonNoUrl => 'Buttons urls are mandatory';

	/// en: 'Share widget image'
	String get shareWidgetImage => 'Share widget image';

	/// en: 'Input field'
	String get inputField => 'Input field';

	/// en: 'No replies'
	String get noReplies => 'No replies';

	/// en: 'No visible replies'
	String get noVisibleReplies => 'No visible replies';

	/// en: 'Potential spam replies are hidden below.'
	String get spamRepliesHiddenHint => 'Potential spam replies are hidden below.';

	/// en: 'Message'
	String get message => 'Message';

	/// en: 'Chat'
	String get chat => 'Chat';

	/// en: 'Only letters & numbers allowed'
	String get onlyLettersNumber => 'Only letters & numbers allowed';

	/// en: 'App cache'
	String get appCache => 'App cache';

	/// en: 'Cached data'
	String get cachedData => 'Cached data';

	/// en: 'Cached media'
	String get cachedMedia => 'Cached media';

	/// en: 'Cache has been cleared'
	String get cacheCleared => 'Cache has been cleared';

	/// en: 'It is preferable to restart the app upon clearing cache to ensure all changes take effect and the app runs smoothly'
	String get closeAppClearingCache => 'It is preferable to restart the app upon clearing cache to ensure all changes take effect and the app runs smoothly';

	/// en: 'Your app cache is growing in size. To ensure smooth performance, it's recommended to clear old data.'
	String get appCacheNotice => 'Your app cache is growing in size. To ensure smooth performance, it\'s recommended to clear old data.';

	/// en: 'Manage cache'
	String get manageCache => 'Manage cache';

	/// en: 'Filter by time'
	String get filterByTime => 'Filter by time';

	/// en: 'All time'
	String get allTime => 'All time';

	/// en: '1 month'
	String get oneMonth => '1 month';

	/// en: '3 months'
	String get threeMonths => '3 months';

	/// en: '6 months'
	String get sixMonths => '6 months';

	/// en: '1 year'
	String get oneYear => '1 year';

	/// en: 'Default zap amount'
	String get defaultZapAmount => 'Default zap amount';

	/// en: 'Enable one tap zap'
	String get oneTapZap => 'Enable one tap zap';

	/// en: 'Verify'
	String get verify => 'Verify';

	/// en: 'reset'
	String get reset => 'reset';

	/// en: 'App cannot be verified or invalid'
	String get appCannotVerified => 'App cannot be verified or invalid';

	/// en: 'Use a valid app url'
	String get useValidAppUrl => 'Use a valid app url';

	/// en: 'App'
	String get app => 'App';

	/// en: 'User not connected'
	String get userNotConnected => 'User not connected';

	/// en: 'This user cannot sign events.'
	String get userCannotSignEvent => 'This user cannot sign events.';

	/// en: 'Invalid event'
	String get invalidEvent => 'Invalid event';

	/// en: 'Event cannot be signed'
	String get eventCannotBeSigned => 'Event cannot be signed';

	/// en: 'Sign event'
	String get signEvent => 'Sign event';

	/// en: 'Sign'
	String get sign => 'Sign';

	/// en: 'Sign & publish'
	String get signPublish => 'Sign & publish';

	/// en: 'You are about to sign the following event'
	String get signEventDes => 'You are about to sign the following event';

	/// en: 'Automatic signing'
	String get enableAutomaticSigning => 'Automatic signing';

	/// en: 'Tools'
	String get tools => 'Tools';

	/// en: 'Search for smart widgets'
	String get searchSmartWidgets => 'Search for smart widgets';

	/// en: 'No tools available'
	String get noToolsAvailable => 'No tools available';

	/// en: 'Under maintenance'
	String get underMaintenance => 'Under maintenance';

	/// en: 'Smart Widget is down for maintenance. We're fixing it up and will have it back soon!'
	String get smartWidgetMaintenance => 'Smart Widget is down for maintenance. We\'re fixing it up and will have it back soon!';

	/// en: 'My saved tools'
	String get mySavedTools => 'My saved tools';

	/// en: 'Available tools'
	String get availableTools => 'Available tools';

	/// en: 'Remove'
	String get remove => 'Remove';

	/// en: 'You have no tools'
	String get youHaveNoTools => 'You have no tools';

	/// en: 'Discover published tools to help you with your content creation'
	String get discoverTools => 'Discover published tools to help you with your content creation';

	/// en: 'Add widget tools'
	String get addWidgetTools => 'Add widget tools';

	/// en: 'Widget search'
	String get widgetSearch => 'Widget search';

	/// en: 'searching for published smart widgets and what people made'
	String get widgetSearchDesc => 'searching for published smart widgets and what people made';

	/// en: 'Get inspired'
	String get getInspired => 'Get inspired';

	/// en: 'ask our AI to help you build your smart widget'
	String get getInspirtedDesc => 'ask our AI to help you build your smart widget';

	/// en: 'Try out different methods of searching'
	String get trySearch => 'Try out different methods of searching';

	/// en: 'Type / for commands'
	String get typeForCommands => 'Type / for commands';

	/// en: 'Load more'
	String get loadMore => 'Load more';

	/// en: 'Search for: {{name}}'
	String searchingFor({required Object name}) => 'Search for: ${name}';

	/// en: 'Playground'
	String get playground => 'Playground';

	/// en: 'Type keywords (ie: Keyword1, Keyword2..)'
	String get typeKeywords => 'Type keywords (ie: Keyword1, Keyword2..)';

	/// en: 'Gossip model'
	String get enableGossip => 'Gossip model';

	/// en: 'Gossip model is disabled by default. You can enable it, in Settings, under Content moderation.'
	String get enableGossipDesc => 'Gossip model is disabled by default. You can enable it, in Settings, under Content moderation.';

	/// en: 'Use external browser'
	String get enableExternalBrowser => 'Use external browser';

	/// en: 'Restart the app for the action to take effect'
	String get restartAppTakeEffect => 'Restart the app for the action to take effect';

	/// en: 'Tips'
	String get tips => 'Tips';

	/// en: 'Docs'
	String get docs => 'Docs';

	/// en: 'Try out your mini-app with hands-on, interactive testing.'
	String get tryMiniApp => 'Try out your mini-app with hands-on, interactive testing.';

	/// en: 'Explore our repos or check our Smart Widgets docs.'
	String get exploreOurRepos => 'Explore our repos or check our Smart Widgets docs.';

	/// en: 'We're bringing AI!'
	String get bringAi => 'We\'re bringing AI!';

	/// en: 'We're crafting an AI assistant to streamline your work with programmable widgets and mini-app development—keep an eye out!'
	String get bringAiDesc => 'We\'re crafting an AI assistant to streamline your work with programmable widgets and mini-app development—keep an eye out!';

	/// en: '{{number}} note(s)'
	String notesCount({required Object number}) => '${number} note(s)';

	/// en: '{{number}} content'
	String mixedContentCount({required Object number}) => '${number} content';

	/// en: 'No suited app can be found to open the exported file'
	String get noApp => 'No suited app can be found to open the exported file';

	/// en: '& {{number}} other(s)'
	String andMore({required Object number}) => '& ${number} other(s)';

	/// en: 'Add filter'
	String get addFilter => 'Add filter';

	/// en: 'Entitle of filter'
	String get entitleFilter => 'Entitle of filter';

	/// en: 'Included words'
	String get includedWords => 'Included words';

	/// en: 'Excluded words'
	String get excludedWords => 'Excluded words';

	/// en: 'Hide sensitive content'
	String get hideSensitiveContent => 'Hide sensitive content';

	/// en: 'Must include thumbnail'
	String get mustIncludeThumbnail => 'Must include thumbnail';

	/// en: 'For articles'
	String get forArticles => 'For articles';

	/// en: 'For videos'
	String get forVideos => 'For videos';

	/// en: 'For curations'
	String get forCurations => 'For curations';

	/// en: 'Content minimum words count'
	String get articleMinWords => 'Content minimum words count';

	/// en: 'Show only articles with media'
	String get showOnlyArticleMedia => 'Show only articles with media';

	/// en: 'Show only notes with media'
	String get showOnlyNotesMedia => 'Show only notes with media';

	/// en: 'Curations type'
	String get curationsType => 'Curations type';

	/// en: 'Minimum items count'
	String get minItemCount => 'Minimum items count';

	/// en: 'Add a proper word'
	String get addWord => 'Add a proper word';

	/// en: 'Make sure the word is not in the included words'
	String get wordNotInIncluded => 'Make sure the word is not in the included words';

	/// en: 'Make sure the word is not in the excluded words'
	String get wordNotInExcluded => 'Make sure the word is not in the excluded words';

	/// en: 'Field required'
	String get fieldRequired => 'Field required';

	/// en: 'Filter has been added'
	String get filterAdded => 'Filter has been added';

	/// en: 'Filter has been updated'
	String get filterUpdated => 'Filter has been updated';

	/// en: 'Filter has been deleted'
	String get filterDeleted => 'Filter has been deleted';

	/// en: 'Filters'
	String get filters => 'Filters';

	/// en: 'Content feed'
	String get contentFeed => 'Content feed';

	/// en: 'Community feed'
	String get communityFeed => 'Community feed';

	/// en: 'Relays feed'
	String get relaysFeed => 'Relays feed';

	/// en: 'Marketplace feed'
	String get marketplaceFeed => 'Marketplace feed';

	/// en: 'Add your preferred feed'
	String get addYourFeed => 'Add your preferred feed';

	/// en: 'My list'
	String get myList => 'My list';

	/// en: 'All free feeds'
	String get allFreeFeeds => 'All free feeds';

	/// en: 'No relays are present'
	String get noRelays => 'No relays are present';

	/// en: 'Add your relay list to enjoy a clean and custom feed'
	String get addRelays => 'Add your relay list to enjoy a clean and custom feed';

	/// en: 'Adjust your feed list'
	String get adjustYourFeedList => 'Adjust your feed list';

	/// en: 'Add relay url'
	String get addRelayUrl => 'Add relay url';

	/// en: 'At least one feed option should be enabled'
	String get feedOptionEnabled => 'At least one feed option should be enabled';

	/// en: 'Feed set has been updated'
	String get feedSetUpdate => 'Feed set has been updated';

	/// en: 'Global'
	String get global => 'Global';

	/// en: 'From network'
	String get fromNetwork => 'From network';

	/// en: 'Top'
	String get top => 'Top';

	/// en: 'Your current feed is based on someone else's following list, start following people to tailor your feed on your preference'
	String get showFollowingList => 'Your current feed is based on someone else\'s following list, start following people to tailor your feed on your preference';

	/// en: 'From'
	String get from => 'From';

	/// en: 'To'
	String get to => 'To';

	/// en: 'dd/MM/yyyy'
	String get dayMonthYear => 'dd/MM/yyyy';

	/// en: ''From' date must be earlier than 'To' date'
	String get fromDateMessage => '\'From\' date must be earlier than \'To\' date';

	/// en: ''To' date must be later than 'From' date'
	String get toDateMessage => '\'To\' date must be later than \'From\' date';

	/// en: 'No results'
	String get noResults => 'No results';

	/// en: 'It looks like you're applying a custom filter, please adjust the parameters and dates to acquire more data'
	String get noResultsFilterMessage => 'It looks like you\'re applying a custom filter, please adjust the parameters and dates to acquire more data';

	/// en: 'Nothing was found, please change your content source or apply different filter params'
	String get noResultsNoFilterMessage => 'Nothing was found, please change your content source or apply different filter params';

	/// en: 'Add to notes'
	String get addToNotes => 'Add to notes';

	/// en: 'Add to discover'
	String get addToDiscover => 'Add to discover';

	/// en: 'Share relay content'
	String get shareRelayContent => 'Share relay content';

	/// en: 'Share relay URL'
	String get shareRelayUrl => 'Share relay URL';

	/// en: 'Basic'
	String get basic => 'Basic';

	/// en: 'Private messages'
	String get privateMessages => 'Private messages';

	/// en: 'Push notifications'
	String get pushNotifications => 'Push notifications';

	/// en: 'Replies view'
	String get repliesView => 'Replies view';

	/// en: 'Thread'
	String get threadView => 'Thread';

	/// en: 'Box'
	String get boxView => 'Box';

	/// en: 'View as'
	String get viewAs => 'View as';

	/// en: 'Feed settings'
	String get feedSettings => 'Feed settings';

	/// en: 'This note is hidden due to the current applied filter.'
	String get appliedFilterDesc => 'This note is hidden due to the current applied filter.';

	/// en: 'Show note'
	String get showNote => 'Show note';

	/// en: 'All media'
	String get allMedia => 'All media';

	/// en: 'Search in Nostr'
	String get searchInNostr => 'Search in Nostr';

	/// en: 'Find people, notes & content'
	String get findPeopleContent => 'Find people, notes & content';

	/// en: 'Active service'
	String get activeService => 'Active service';

	/// en: 'Regular servers'
	String get regularServers => 'Regular servers';

	/// en: 'BLOSSOM servers'
	String get blossomServers => 'BLOSSOM servers';

	/// en: 'Mirror all servers'
	String get mirrorAllServer => 'Mirror all servers';

	/// en: 'Main server'
	String get mainServer => 'Main server';

	/// en: 'Select'
	String get select => 'Select';

	/// en: 'No server found'
	String get noServerFound => 'No server found';

	/// en: 'Server already exists on your list'
	String get serverExists => 'Server already exists on your list';

	/// en: 'Invalid url format'
	String get invalidUrl => 'Invalid url format';

	/// en: 'Server path'
	String get serverPath => 'Server path';

	/// en: 'Error occured while adding blossom server'
	String get errorAddingBlossom => 'Error occured while adding blossom server';

	/// en: 'Error occured while selecting blossom server'
	String get errorSelectBlossom => 'Error occured while selecting blossom server';

	/// en: 'Error occured while deleting blossom server'
	String get errorDeleteBlossom => 'Error occured while deleting blossom server';

	/// en: 'Web of trust configuration'
	String get wotConfig => 'Web of trust configuration';

	/// en: 'web of trust'
	String get wot => 'web of trust';

	/// en: 'Web of trust threshold'
	String get wotThreshold => 'Web of trust threshold';

	/// en: 'Post actions'
	String get postActions => 'Post actions';

	/// en: 'Enabled for'
	String get enabledFor => 'Enabled for';

	/// en: 'Private messages relays are not configured!'
	String get dmRelayTitle => 'Private messages relays are not configured!';

	/// en: 'Update your relays list accordingly. '
	String get dmRelayDesc => 'Update your relays list accordingly. ';

	/// en: 'You follow'
	String get youFollow => 'You follow';

	/// en: 'You have exceeded your daily quota limit'
	String get quotaLimit => 'You have exceeded your daily quota limit';

	/// en: 'Always use external wallet zaps'
	String get alwaysUseExternal => 'Always use external wallet zaps';

	/// en: 'Use an external Lightning wallet app instead of YakiHonne's built-in wallet for all zap transactions.'
	String get alwaysUseExternalDesc => 'Use an external Lightning wallet app instead of YakiHonne\'s built-in wallet for all zap transactions.';

	/// en: 'Unreachable external wallet'
	String get unreachableExternalWallet => 'Unreachable external wallet';

	/// en: 'Your keys are stored securely on your device and never shared with us or anyone else.'
	String get secureStorageDesc => 'Your keys are stored securely on your device and never shared with us or anyone else.';

	/// en: 'Safe to share - this identifies you on Nostr.'
	String get pubkeySharedDesc => 'Safe to share - this identifies you on Nostr.';

	/// en: 'Keep private - backup securely to access your account elsewhere.'
	String get privKeyDesc => 'Keep private - backup securely to access your account elsewhere.';

	/// en: 'Manage your Nostr keys for network identity, event signing, and post authentication.'
	String get settingsKeysDesc => 'Manage your Nostr keys for network identity, event signing, and post authentication.';

	/// en: 'Configure Nostr relay connections for storing and distributing events.'
	String get settingsRelaysDesc => 'Configure Nostr relay connections for storing and distributing events.';

	/// en: 'Personalize your YakiHonne feed display, gestures, previews, and preferences for better Nostr experience.'
	String get settingsCustomizationDesc => 'Personalize your YakiHonne feed display, gestures, previews, and preferences for better Nostr experience.';

	/// en: 'Control notifications for messages, mentions, reactions, and other Nostr events.'
	String get settingsNotificationsDesc => 'Control notifications for messages, mentions, reactions, and other Nostr events.';

	/// en: 'Control content interactions, privacy settings, media handling, and messaging preferences on Nostr.'
	String get settingsContentDesc => 'Control content interactions, privacy settings, media handling, and messaging preferences on Nostr.';

	/// en: 'Choose your preferred language for YakiHonne interface and content translation.'
	String get settingsLanguageDesc => 'Choose your preferred language for YakiHonne interface and content translation.';

	/// en: 'Connect and manage Bitcoin Lightning wallets for sending/receiving zaps with customizable amounts and external integration.'
	String get settingsWalletDesc => 'Connect and manage Bitcoin Lightning wallets for sending/receiving zaps with customizable amounts and external integration.';

	/// en: 'Customize YakiHonne's visual appearance to match your preferences and viewing comfort.'
	String get settingsAppearanceDesc => 'Customize YakiHonne\'s visual appearance to match your preferences and viewing comfort.';

	/// en: 'Manage app performance monitoring, error reporting, and storage optimization for smooth operation.'
	String get settingsCacheDesc => 'Manage app performance monitoring, error reporting, and storage optimization for smooth operation.';

	/// en: 'Quickly add a new relay by entering its URL.'
	String get addQuickRelayDesc => 'Quickly add a new relay by entering its URL.';

	/// en: 'Fewer stable relays = better performance and faster syncing.'
	String get fewerRelays => 'Fewer stable relays = better performance and faster syncing.';

	/// en: 'Green dots show active connections.'
	String get greenDotsDesc => 'Green dots show active connections.';

	/// en: 'Red dots show offline relays.'
	String get redDotsDesc => 'Red dots show offline relays.';

	/// en: 'Grey dots show pending relays.'
	String get greyDotsDesc => 'Grey dots show pending relays.';

	/// en: 'Choose reply display style (Box or Thread) and manage suggestion preferences for people, content, and interests.'
	String get homeFeedCustomDesc => 'Choose reply display style (Box or Thread) and manage suggestion preferences for people, content, and interests.';

	/// en: 'Choose what happens when you long-press while creating posts (currently set to Note).'
	String get NewPostDesc => 'Choose what happens when you long-press while creating posts (currently set to Note).';

	/// en: 'Show user profile previews when tapping usernames in your feed.'
	String get profilePreviewDesc => 'Show user profile previews when tapping usernames in your feed.';

	/// en: 'Automatically minimize long posts to keep your feed clean and readable.'
	String get collapseNoteDesc => 'Automatically minimize long posts to keep your feed clean and readable.';

	/// en: 'Get instant alerts on your device. Privacy-focused using secure FCM and APNS protocols'
	String get pushNotificationsDesc => 'Get instant alerts on your device. Privacy-focused using secure FCM and APNS protocols';

	/// en: 'Get alerted for new direct messages and private conversations.'
	String get privateMessagesDesc => 'Get alerted for new direct messages and private conversations.';

	/// en: 'Get notified when people you follow post new content.'
	String get followingDesc => 'Get notified when people you follow post new content.';

	/// en: 'Get alerted when someone mentions you or replies to your posts.'
	String get mentionsDesc => 'Get alerted when someone mentions you or replies to your posts.';

	/// en: 'Get alerted when someone shares or reposts your content.'
	String get repostsDesc => 'Get alerted when someone shares or reposts your content.';

	/// en: 'Get notified when some likes or react to your posts.'
	String get reactionsDesc => 'Get notified when some likes or react to your posts.';

	/// en: 'Get notified when you receive Bitcoin tips (zaps) on your posts.'
	String get zapDesc => 'Get notified when you receive Bitcoin tips (zaps) on your posts.';

	/// en: 'View and manage users you've blocked from appearing in your feed.'
	String get muteListDesc => 'View and manage users you\'ve blocked from appearing in your feed.';

	/// en: 'Choose which service uploads your images and media files.'
	String get mediaUploaderDesc => 'Choose which service uploads your images and media files.';

	/// en: 'Let mini apps publish notes, comments, reactions, reposts and polls without asking each time. Everything else, like your profile or follow list, always asks.'
	String get autoSignDesc => 'Let mini apps publish notes, comments, reactions, reposts and polls without asking each time. Everything else, like your profile or follow list, always asks.';

	/// en: 'This other site can't use your account. Refresh to go back.'
	String get miniAppMovedAway => 'This other site can\'t use your account. Refresh to go back.';

	/// en: 'Sophisticated relay management that automatically finds your followees' posts across different relays while minimizing connections and adapting to offline relays.'
	String get gossipDesc => 'Sophisticated relay management that automatically finds your followees\' posts across different relays while minimizing connections and adapting to offline relays.';

	/// en: 'Open links in your default browser app instead of the built-in browser.'
	String get useExternalBrowsDesc => 'Open links in your default browser app instead of the built-in browser.';

	/// en: 'Use the latest private messaging standard (NIP-17) with advanced encryption. Disable to use the older NIP-4 format for compatibility.'
	String get secureDmDesc => 'Use the latest private messaging standard (NIP-17) with advanced encryption. Disable to use the older NIP-4 format for compatibility.';

	/// en: 'A decentralized trust mechanism using social attestations to establish reputation within the Nostr protocol.'
	String get wotConfigDesc => 'A decentralized trust mechanism using social attestations to establish reputation within the Nostr protocol.';

	/// en: 'Choose the language for YakiHonne's interface, menus, and buttons.'
	String get appLangDesc => 'Choose the language for YakiHonne\'s interface, menus, and buttons.';

	/// en: 'Content language'
	String get contentLanguage => 'Content language';

	/// en: 'Language used when translating notes and articles. Defaults to the app language.'
	String get contentLangDesc => 'Language used when translating notes and articles. Defaults to the app language.';

	/// en: 'Select translation service for posts in foreign languages.'
	String get contentTransDesc => 'Select translation service for posts in foreign languages.';

	/// en: 'Your current translation plan tier and usage limits.'
	String get planDesc => 'Your current translation plan tier and usage limits.';

	/// en: 'Add and organize your Lightning wallets for sending and receiving Bitcoin zaps on Nostr.'
	String get manageWalletsDesc => 'Add and organize your Lightning wallets for sending and receiving Bitcoin zaps on Nostr.';

	/// en: 'Set the default Bitcoin amount (in sats) when sending quick zaps to posts.'
	String get defaultZapDesc => 'Set the default Bitcoin amount (in sats) when sending quick zaps to posts.';

	/// en: 'One tap sends default amount instantly. Double tap opens zap options (amount, wallet, message). When disabled, double tap sends default amount.'
	String get enableZapDesc => 'One tap sends default amount instantly. Double tap opens zap options (amount, wallet, message). When disabled, double tap sends default amount.';

	/// en: 'Use an external Lightning wallet app instead of YakiHonne's built-in wallet for all zap transactions.'
	String get externalWalletDesc => 'Use an external Lightning wallet app instead of YakiHonne\'s built-in wallet for all zap transactions.';

	/// en: 'Adjust text size throughout the app for better readability - use the slider to make text larger or smaller.'
	String get fontSizeDesc => 'Adjust text size throughout the app for better readability - use the slider to make text larger or smaller.';

	/// en: 'Switch between light and dark mode to customize the app's visual appearance.'
	String get appThemeDesc => 'Switch between light and dark mode to customize the app\'s visual appearance.';

	/// en: 'Anonymous crash reporting and app analytics to help improve performance and fix bugs. We use Umami analytics to improve your experience. Opt out anytime.'
	String get crashlyticsDesc => 'Anonymous crash reporting and app analytics to help improve performance and fix bugs. We use Umami analytics to improve your experience. Opt out anytime.';

	/// en: 'Display general content recommendations in your feed.'
	String get showSuggDesc => 'Display general content recommendations in your feed.';

	/// en: 'Show recommended users to follow based on your activity.'
	String get showSuggPeople => 'Show recommended users to follow based on your activity.';

	/// en: 'Display recommended posts and articles in your feed.'
	String get showSuggContent => 'Display recommended posts and articles in your feed.';

	/// en: 'Show topic and interest recommendations for discovery.'
	String get showSuggInterests => 'Show topic and interest recommendations for discovery.';

	/// en: 'We strive to make the best out of Nostr, Support us below or send us your valuable feed: zap, dms, github.'
	String get striveToMake => 'We strive to make the best out of Nostr, Support us below or send us your valuable feed: zap, dms, github.';

	/// en: 'You either rejected or you are already connected with amber'
	String get errorAmber => 'You either rejected or you are already connected with amber';

	/// en: 'You should at least leave one relay connected'
	String get useOneRelay => 'You should at least leave one relay connected';

	/// en: 'Automatic cache purge'
	String get automaticPurge => 'Automatic cache purge';

	/// en: 'Auto-clear app cache when it reaches 2GB. Maintains performance and prevents excessive storage usage.'
	String get automaticPurgeDesc => 'Auto-clear app cache when it reaches 2GB. Maintains performance and prevents excessive storage usage.';

	/// en: 'Custom services'
	String get customServices => 'Custom services';

	/// en: 'Default services'
	String get defaultServices => 'Default services';

	/// en: 'Add service'
	String get addService => 'Add service';

	/// en: 'Available custom services added by you.'
	String get customServicesDesc => 'Available custom services added by you.';

	/// en: 'Url required'
	String get urlRequired => 'Url required';

	/// en: 'Service has been added'
	String get serviceAdded => 'Service has been added';

	/// en: 'Show raw event'
	String get showRawEvent => 'Show raw event';

	/// en: 'Raw event data'
	String get rawEventData => 'Raw event data';

	/// en: 'Raw event data was copied! 👏'
	String get copyRawEventData => 'Raw event data was copied! 👏';

	/// en: 'Kind'
	String get kind => 'Kind';

	/// en: 'Short note'
	String get shortNote => 'Short note';

	/// en: 'Posted on'
	String get postedOnDate => 'Posted on';

	/// en: '... show more'
	String get showMore => '... show more';

	/// en: 'This account has been deleted and can no longer be accessed.'
	String get accountDeleted => 'This account has been deleted and can no longer be accessed.';

	/// en: 'OK'
	String get ok => 'OK';

	/// en: 'Redeem'
	String get redeem => 'Redeem';

	/// en: 'Redeem code'
	String get redeemCode => 'Redeem code';

	/// en: 'Redeem & Earn'
	String get redeemAndEarn => 'Redeem & Earn';

	/// en: 'Redeeming failed'
	String get redeemingFailed => 'Redeeming failed';

	/// en: 'Redeeming code in progress...'
	String get redeemInProgress => 'Redeeming code in progress...';

	/// en: 'Enter your code to redeem it'
	String get redeemCodeDesc => 'Enter your code to redeem it';

	/// en: 'Missing code'
	String get missingCode => 'Missing code';

	/// en: 'Missing pubkey'
	String get missingPubkey => 'Missing pubkey';

	/// en: 'Invalid pubkey'
	String get invalidPubkey => 'Invalid pubkey';

	/// en: 'Missing lightning address'
	String get missingLightningAddress => 'Missing lightning address';

	/// en: 'Code not found'
	String get codeNotFound => 'Code not found';

	/// en: 'Redeem code is required'
	String get redeemCodeRequired => 'Redeem code is required';

	/// en: 'Redeem code is invalid'
	String get redeemCodeInvalid => 'Redeem code is invalid';

	/// en: 'Your code is being redeemed. If it doesn't complete successfully, please try again shortly.'
	String get codeBeingRedeemed => 'Your code is being redeemed. If it doesn\'t complete successfully, please try again shortly.';

	/// en: 'Code has been successfully redeemed'
	String get redeemCodeSuccess => 'Code has been successfully redeemed';

	/// en: 'Could not redeem the code, please try again later.'
	String get redeemFailed => 'Could not redeem the code, please try again later.';

	/// en: 'Code has already been redeemed'
	String get codeAlreadyRedeemed => 'Code has already been redeemed';

	/// en: '+{{amount}} sats earned.'
	String satsEarned({required Object amount}) => '+${amount} sats earned.';

	/// en: 'Select receiving wallet'
	String get selectReceivingWallet => 'Select receiving wallet';

	/// en: 'Claim free sats with YakiHonne redeemable codes — simply enter your code and boost your balance instantly.'
	String get redeemCodeMessage => 'Claim free sats with YakiHonne redeemable codes — simply enter your code and boost your balance instantly.';

	/// en: 'Scan code'
	String get scanCode => 'Scan code';

	/// en: 'Enter code'
	String get enterCode => 'Enter code';

	/// en: 'Error occured while sharing media'
	String get errorSharingMedia => 'Error occured while sharing media';

	/// en: 'Open'
	String get open => 'Open';

	/// en: 'Open URL'
	String get openUrl => 'Open URL';

	/// en: 'Do you want to open "{{url}}"?'
	String openUrlDesc({required Object url}) => 'Do you want to open "${url}"?';

	/// en: 'Open url prompt'
	String get openUrlPrompt => 'Open url prompt';

	/// en: 'A safety prompt that displays the full URL before opening it in your browser.'
	String get openUrlPromptDesc => 'A safety prompt that displays the full URL before opening it in your browser.';

	/// en: 'Actions popups'
	String get actionsPopups => 'Actions popups';

	/// en: 'Enable or disable popups for success, error, and information messages.'
	String get actionsPopupsDesc => 'Enable or disable popups for success, error, and information messages.';

	/// en: 'Waiting for network...'
	String get waitingForNetwork => 'Waiting for network...';

	/// en: 'Reconnecting...'
	String get reconnecting => 'Reconnecting...';

	/// en: 'What's new'
	String get whatsNew => 'What\'s new';

	/// en: 'App custom'
	String get appCustom => 'App custom';

	/// en: 'Poll'
	String get poll => 'Poll';

	/// en: 'Pending events'
	String get pendingEvents => 'Pending events';

	/// en: 'Pending events are created while offline or with poor connection. They'll be automatically sent when your internet connection is restored.'
	String get pendingEventsDesc => 'Pending events are created while offline or with poor connection. They\'ll be automatically sent when your internet connection is restored.';

	/// en: 'Single column feed'
	String get singleColumnFeed => 'Single column feed';

	/// en: 'Show the home feed as a single wide column for better readability.'
	String get singleColumnFeedDesc => 'Show the home feed as a single wide column for better readability.';

	/// en: 'Waiting for payment'
	String get waitingPayment => 'Waiting for payment';

	/// en: 'Copy id'
	String get copyId => 'Copy id';

	/// en: 'Id was copied! 👏'
	String get idCopied => 'Id was copied! 👏';

	/// en: 'Republish'
	String get republish => 'Republish';

	/// en: 'You should at least choose one relay to republish to.'
	String get useRelayRepublish => 'You should at least choose one relay to republish to.';

	/// en: 'Event has been republished successfully!'
	String get republishSucces => 'Event has been republished successfully!';

	/// en: 'Error occured while republishing event'
	String get errorRepublishEvent => 'Error occured while republishing event';

	/// en: 'Remote signer'
	String get remoteSigner => 'Remote signer';

	/// en: 'Amber'
	String get amber => 'Amber';

	/// en: 'Use the below URL to connect to your bunker'
	String get useUrlBunker => 'Use the below URL to connect to your bunker';

	/// en: 'Or'
	String get or => 'Or';

	/// en: 'Messages are disabled'
	String get messagesDisabled => 'Messages are disabled';

	/// en: 'You are connected with a remote signer. Direct messages may contain large amounts of data and might not work properly. For the best experience, please use a local signer to enable direct messaging.'
	String get messagesDisabledDesc => 'You are connected with a remote signer. Direct messages may contain large amounts of data and might not work properly. For the best experience, please use a local signer to enable direct messaging.';

	/// en: 'Shared on {{date}}'
	String sharedOn({required Object date}) => 'Shared on ${date}';

	/// en: 'Share as image'
	String get shareAsImage => 'Share as image';

	/// en: 'View options'
	String get viewOptions => 'View options';

	/// en: 'Feed customization'
	String get feedCustomization => 'Feed customization';

	/// en: 'Default reaction'
	String get defaultReaction => 'Default reaction';

	/// en: 'Set a default reaction to react to posts.'
	String get defaultReactionDesc => 'Set a default reaction to react to posts.';

	/// en: 'Enable one tap reaction'
	String get oneTapReaction => 'Enable one tap reaction';

	/// en: 'One tap react with the default reaction instantly. Double tap opens emojis list to choose from. When disabled, double tap sends default reaction'
	String get oneTapReactionDesc => 'One tap react with the default reaction instantly. Double tap opens emojis list to choose from. When disabled, double tap sends default reaction';

	/// en: 'Sending to'
	String get sendingTo => 'Sending to';

	/// en: 'Your followings list and friends will appear here for faster sharing experience'
	String get shareEmptyUsers => 'Your followings list and friends will appear here for faster sharing experience';

	/// en: 'Publish only to'
	String get publishOnly => 'Publish only to';

	/// en: 'Protected event'
	String get protectedEvent => 'Protected event';

	/// en: 'A protected event is an event that only its author can republish. This keeps the content authentic and prevents others from copying or reissuing it.'
	String get protectedEventDesc => 'A protected event is an event that only its author can republish. This keeps the content authentic and prevents others from copying or reissuing it.';

	/// en: 'Browse relay'
	String get browseRelay => 'Browse relay';

	/// en: 'Add favorite'
	String get addFavorite => 'Add favorite';

	/// en: 'Remove favorite'
	String get removeFavorite => 'Remove favorite';

	/// en: 'Collections'
	String get collections => 'Collections';

	/// en: 'Online'
	String get online => 'Online';

	/// en: 'Offline'
	String get offline => 'Offline';

	/// en: 'Network'
	String get network => 'Network';

	/// en: 'Followed by {{number}}'
	String followedBy({required Object number}) => 'Followed by ${number}';

	/// en: 'Favored by {{number}}'
	String favoredBy({required Object number}) => 'Favored by ${number}';

	/// en: 'Required authentication'
	String get requiredAuthentication => 'Required authentication';

	/// en: 'Relay orbits'
	String get relayOrbits => 'Relay orbits';

	/// en: 'Browse and explore relay feeds'
	String get relayOrbitsDesc => 'Browse and explore relay feeds';

	/// en: 'People'
	String get people => 'People';

	/// en: 'You're not connected'
	String get youNotConnected => 'You\'re not connected';

	/// en: 'Log in to your account to browse your network relays'
	String get youNotConnectedDesc => 'Log in to your account to browse your network relays';

	/// en: 'Checking relay connectivity'
	String get checkingRelayConnectivity => 'Checking relay connectivity';

	/// en: 'Unreachable relay'
	String get unreachableRelay => 'Unreachable relay';

	/// en: 'Engage to expand'
	String get engageWithUsers => 'Engage to expand';

	/// en: 'Engaging with more users helps you discover new relays and grow your relay list for a richer, more connected experience.'
	String get engageWithUsersDesc => 'Engaging with more users helps you discover new relays and grow your relay list for a richer, more connected experience.';

	/// en: 'Loading chat history...'
	String get loadingChatHistory => 'Loading chat history...';

	/// en: 'Content actions order'
	String get contentActionsOrder => 'Content actions order';

	/// en: 'Easily rearrange your post interactions to match your preferred order.'
	String get contentActionsOrderDesc => 'Easily rearrange your post interactions to match your preferred order.';

	/// en: 'Quotes'
	String get quotes => 'Quotes';

	/// en: 'Event loading...'
	String get eventLoading => 'Event loading...';

	/// en: 'Load messages'
	String get loadMessages => 'Load messages';

	/// en: 'Messages Not Loaded'
	String get messagesNotLoaded => 'Messages Not Loaded';

	/// en: 'Messages are not loaded due to using a local remote signer, if you wish to load them, please click the button below.'
	String get messagesNotLoadedDesc => 'Messages are not loaded due to using a local remote signer, if you wish to load them, please click the button below.';

	/// en: 'Note loading...'
	String get noteLoading => 'Note loading...';

	/// en: 'Hide non-followed media'
	String get hideNonFollowedMedia => 'Hide non-followed media';

	/// en: 'Automatically hide images & videos from non-followed users until you tap to reveal.'
	String get hideNonFollowedMediaDesc => 'Automatically hide images & videos from non-followed users until you tap to reveal.';

	/// en: 'Click to view'
	String get clickToView => 'Click to view';

	/// en: 'Relays feed list is empty'
	String get relayFeedListEmpty => 'Relays feed list is empty';

	/// en: 'Add more relays to your list to enjoy a tailored feed.'
	String get relayFeedListEmptyDesc => 'Add more relays to your list to enjoy a tailored feed.';

	/// en: 'Add relays'
	String get addRelay => 'Add relays';

	/// en: 'Hidden content'
	String get hiddenContent => 'Hidden content';

	/// en: 'We've hidden this content because you don't follow this account.'
	String get hiddenContentDesc => 'We\'ve hidden this content because you don\'t follow this account.';

	/// en: 'Enabled actions'
	String get enabledActions => 'Enabled actions';

	/// en: 'No enabled actions available.'
	String get enabledActionsDesc => 'No enabled actions available.';

	/// en: 'Fetching notification event'
	String get fetchingNotificationEvent => 'Fetching notification event';

	/// en: 'Notification event not found'
	String get notificationEventNotFound => 'Notification event not found';

	/// en: 'Fiat currency'
	String get fiatCurrency => 'Fiat currency';

	/// en: 'Convert sats into your selected fiat currency to better understand their value'
	String get fiatCurrencyDesc => 'Convert sats into your selected fiat currency to better understand their value';

	/// en: 'Link preview'
	String get linkPreview => 'Link preview';

	/// en: 'Toggle to display or hide previews for shared links in posts.'
	String get linkPreviewDesc => 'Toggle to display or hide previews for shared links in posts.';

	/// en: 'Mute thread'
	String get muteThread => 'Mute thread';

	/// en: 'Your are about to mute the thread, do you wish to proceed?'
	String get muteThreadDesc => 'Your are about to mute the thread, do you wish to proceed?';

	/// en: 'Unmute thread'
	String get unmuteThread => 'Unmute thread';

	/// en: 'Your are about to unmute the thread, do you wish to proceed?'
	String get unmuteThreadDesc => 'Your are about to unmute the thread, do you wish to proceed?';

	/// en: 'Thread has been muted'
	String get threadMuted => 'Thread has been muted';

	/// en: 'Thread has been unmuted'
	String get threadUnmuted => 'Thread has been unmuted';

	/// en: 'No muted events have been found.'
	String get noMutedEventsFound => 'No muted events have been found.';

	/// en: 'Edit code'
	String get editCode => 'Edit code';

	/// en: 'Preview code'
	String get previewCode => 'Preview code';

	/// en: 'Live code'
	String get liveCode => 'Live code';

	/// en: 'Tag'
	String get tag => 'Tag';

	/// en: 'Quick connect to relay'
	String get quickConnectRelay => 'Quick connect to relay';

	/// en: 'Explore search relays'
	String get exploreSearchRelays => 'Explore search relays';

	/// en: 'Navigate & add active search relays'
	String get navigateToSearch => 'Navigate & add active search relays';

	/// en: 'Error occured while downloading the video'
	String get errorSavingVideo => 'Error occured while downloading the video';

	/// en: 'Video has been downloaded to your gallery'
	String get saveVideoGallery => 'Video has been downloaded to your gallery';

	/// en: 'Downloading video'
	String get downloadingVideo => 'Downloading video';

	/// en: 'Primary color'
	String get primaryColor => 'Primary color';

	/// en: 'Pick the accent color that shapes the app's overall mood and highlights key elements.'
	String get primaryColorDesc => 'Pick the accent color that shapes the app\'s overall mood and highlights key elements.';

	/// en: 'Single'
	String get single => 'Single';

	/// en: 'Sets'
	String get sets => 'Sets';

	/// en: 'Select from your relay sets'
	String get selectFromRelaySets => 'Select from your relay sets';

	/// en: 'Favorite relays'
	String get favoriteRelays => 'Favorite relays';

	/// en: 'Favorite relay sets'
	String get favoriteRelaySets => 'Favorite relay sets';

	/// en: 'Add relay set'
	String get addRelaySet => 'Add relay set';

	/// en: 'Update relay set'
	String get updateRelaySet => 'Update relay set';

	/// en: 'Relay set created'
	String get relaySetCreated => 'Relay set created';

	/// en: 'Error occured while creating relay set'
	String get errorOnCreatingRelaySet => 'Error occured while creating relay set';

	/// en: 'Error occured while updating relay set'
	String get errorOnUpdatingRelaySet => 'Error occured while updating relay set';

	/// en: 'Relay set deleted'
	String get relaySetDeleted => 'Relay set deleted';

	/// en: 'Error occured while deleting relay set'
	String get errorDeletingRelaySet => 'Error occured while deleting relay set';

	/// en: '{{number}} relays'
	String relaysNumber({required Object number}) => '${number} relays';

	/// en: 'Relay set not found'
	String get relaySetNotFound => 'Relay set not found';

	/// en: 'Relay set is missing or has been deleted.'
	String get relaySetNotFoundDesc => 'Relay set is missing or has been deleted.';

	/// en: 'Saved relay sets'
	String get savedRelaySets => 'Saved relay sets';

	/// en: 'Relay sets'
	String get relaysets => 'Relay sets';

	/// en: 'Relay set list is empty'
	String get relaySetListEmpty => 'Relay set list is empty';

	/// en: 'Create relay sets to organize your relays for different purposes and scenarios.'
	String get relaySetListEmptyDesc => 'Create relay sets to organize your relays for different purposes and scenarios.';

	/// en: 'Favorite relays feed'
	String get favoriteRelaysFeed => 'Favorite relays feed';

	/// en: 'Max mentions'
	String get maxMentions => 'Max mentions';

	/// en: 'Hide notifications from notes with more than 10 user mentions.'
	String get maxMentionsDesc => 'Hide notifications from notes with more than 10 user mentions.';

	/// en: 'Media'
	String get media => 'Media';

	/// en: 'Pinned'
	String get pinned => 'Pinned';

	/// en: 'Pictures'
	String get pictures => 'Pictures';

	/// en: 'Unpin'
	String get unpin => 'Unpin';

	/// en: 'Pin'
	String get pin => 'Pin';

	/// en: '{{name}} published a picture'
	String userPublishedPicture({required Object name}) => '${name} published a picture';

	/// en: '{{name}} zapped your picture {{number}} sats'
	String userZappedYourPicture({required Object name, required Object number}) => '${name} zapped your picture ${number} sats';

	/// en: '{{name}} reacted {{reaction}} to your picture'
	String userReactedYourPicture({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your picture';

	/// en: '{{name}} reacted {{reaction}} to a picture you were mentioned in'
	String userReactedPictureYouIn({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a picture you were mentioned in';

	/// en: '{{name}} replied to your picture'
	String userRepliedYourPicture({required Object name}) => '${name} replied to your picture';

	/// en: '{{name}} replied to a picture you were mentioned in'
	String userRepliedPictureYouIn({required Object name}) => '${name} replied to a picture you were mentioned in';

	/// en: '{{name}} mentioned you in a picture'
	String userMentionedYouInPicture({required Object name}) => '${name} mentioned you in a picture';

	/// en: '{{name}} commented on your picture'
	String userCommentedYourPicture({required Object name}) => '${name} commented on your picture';

	/// en: '{{name}} commented on a picture you were mentioned in'
	String userCommentedPictureYouIn({required Object name}) => '${name} commented on a picture you were mentioned in';

	/// en: '{{name}} quoted your picture'
	String userQuotedYourPicture({required Object name}) => '${name} quoted your picture';

	/// en: '{{name}} quoted a picture you were mentioned in'
	String userQuotedPictureYouIn({required Object name}) => '${name} quoted a picture you were mentioned in';

	/// en: 'Either the app does not have permission to access the camera or there are no cameras available on this device.'
	String get cameraPermission => 'Either the app does not have permission to access the camera or there are no cameras available on this device.';

	/// en: 'Fetching picture...'
	String get fetchingPicture => 'Fetching picture...';

	/// en: 'Add description...'
	String get addDescription => 'Add description...';

	/// en: 'Uploading video...'
	String get uploadingVideo => 'Uploading video...';

	/// en: 'Upload thumbnail'
	String get uploadThumbnail => 'Upload thumbnail';

	/// en: 'Choose a proper thumbnail for your video'
	String get chooseThumbnailVideo => 'Choose a proper thumbnail for your video';

	/// en: 'Video quality'
	String get videoQuality => 'Video quality';

	/// en: 'original:'
	String get originalMedia => 'original:';

	/// en: 'Publishing...'
	String get publishing => 'Publishing...';

	/// en: 'Give me a catchy title'
	String get giveMeCatchyTitle => 'Give me a catchy title';

	/// en: 'Enable video auto play'
	String get autoPlay => 'Enable video auto play';

	/// en: 'Automatically play videos when you scroll through your feed.'
	String get autoPlayDesc => 'Automatically play videos when you scroll through your feed.';

	/// en: 'Copy text'
	String get copyText => 'Copy text';

	/// en: 'Error occured while selecting media'
	String get errorSelectingMedia => 'Error occured while selecting media';

	/// en: 'Fetching user outbox relays'
	String get fetchingUserOutboxRelays => 'Fetching user outbox relays';

	/// en: 'No media selected'
	String get noMediaSelected => 'No media selected';

	/// en: 'Memo (optional)'
	String get memoOptional => 'Memo (optional)';

	/// en: 'Pay or Swap'
	String get payOrSwap => 'Pay or Swap';

	/// en: 'Pay Lightning invoice or to lightning address'
	String get payOrSwapDesc => 'Pay Lightning invoice or to lightning address';

	/// en: 'Claimed'
	String get claimed => 'Claimed';

	/// en: 'Cashu Wallet'
	String get cashuWallet => 'Cashu Wallet';

	/// en: 'Wallet Balance'
	String get walletBalance => 'Wallet Balance';

	/// en: 'Mint Balance'
	String get mintBalance => 'Mint Balance';

	/// en: 'Mint has been copied'
	String get mintHasBeenCopied => 'Mint has been copied';

	/// en: 'Swap'
	String get swap => 'Swap';

	/// en: 'Swap tokens'
	String get swapTokens => 'Swap tokens';

	/// en: 'Swap tokens between mints'
	String get swapTokensDesc => 'Swap tokens between mints';

	/// en: 'Swap from'
	String get swapFrom => 'Swap from';

	/// en: 'Swap to'
	String get swapTo => 'Swap to';

	/// en: 'Select mint'
	String get selectMint => 'Select mint';

	/// en: 'Amount'
	String get amount => 'Amount';

	/// en: 'Cashu History'
	String get cashuHistory => 'Cashu History';

	/// en: 'History'
	String get history => 'History';

	/// en: 'Nutzaps'
	String get nutzaps => 'Nutzaps';

	/// en: 'Recommended'
	String get recommended => 'Recommended';

	/// en: 'Mints'
	String get mints => 'Mints';

	/// en: 'Mint'
	String get swapModesMint => 'Mint';

	/// en: 'Wallet'
	String get swapModesWallet => 'Wallet';

	/// en: 'Redeem eCash'
	String get redeemEcash => 'Redeem eCash';

	/// en: 'Deposit'
	String get deposit => 'Deposit';

	/// en: 'Redeem ecash tokens to your wallet'
	String get redeemEcashDesc => 'Redeem ecash tokens to your wallet';

	/// en: 'Mint new ecash tokens by depositing sats'
	String get depositDesc => 'Mint new ecash tokens by depositing sats';

	/// en: 'Paste token'
	String get pasteToken => 'Paste token';

	/// en: 'Scan'
	String get scanToken => 'Scan';

	/// en: 'Token Details'
	String get tokenDetails => 'Token Details';

	/// en: 'Issuing Mint'
	String get issuingMint => 'Issuing Mint';

	/// en: 'Proofs'
	String get proofs => 'Proofs';

	/// en: 'Redeem Token'
	String get redeemToken => 'Redeem Token';

	/// en: 'Invalid token'
	String get invalidToken => 'Invalid token';

	/// en: 'Token redeemed successfully'
	String get tokenRedeemed => 'Token redeemed successfully';

	/// en: 'No mints available'
	String get noMintsAvailable => 'No mints available';

	/// en: 'Currencies'
	String get currencies => 'Currencies';

	/// en: 'NUTs'
	String get nuts => 'NUTs';

	/// en: 'Error occured while updating mints list'
	String get errorUpdatingMint => 'Error occured while updating mints list';

	/// en: 'Active'
	String get active => 'Active';

	/// en: 'Inactive'
	String get inactive => 'Inactive';

	/// en: 'Add Cashu Wallet & start sending and receiving Ecash over nostr.'
	String get addCashuWallet => 'Add Cashu Wallet & start sending and receiving Ecash over nostr.';

	/// en: 'Mint URL'
	String get mintUrl => 'Mint URL';

	/// en: 'Mint you are trying to add is not available'
	String get mintUnavailable => 'Mint you are trying to add is not available';

	/// en: 'Inactive mints'
	String get inactiveMints => 'Inactive mints';

	/// en: 'Inactive mints are mints that are not included in your wallet but still hold ecash in them.'
	String get inactiveMintsDesc => 'Inactive mints are mints that are not included in your wallet but still hold ecash in them.';

	/// en: 'Error occured while adding mint'
	String get errorAddingMint => 'Error occured while adding mint';

	/// en: 'Restore wallet'
	String get restoreWallet => 'Restore wallet';

	/// en: 'Restore proofs of your wallet in this mint to save them on NOSTR'
	String get restoreWalletDesc => 'Restore proofs of your wallet in this mint to save them on NOSTR';

	/// en: 'Your seed phrase is only used locally to derive your wallet keys.'
	String get seedPhraseLocallyOnly => 'Your seed phrase is only used locally to derive your wallet keys.';

	/// en: 'Proofs restored'
	String get proofsRestored => 'Proofs restored';

	/// en: 'No proofs found'
	String get noProofsFound => 'No proofs found';

	/// en: 'Error occured while restoring proofs'
	String get errorRestoringProofs => 'Error occured while restoring proofs';

	/// en: 'Invalid amount'
	String get invalidAmount => 'Invalid amount';

	/// en: 'Broadcasting new tokens'
	String get broadcastingNew => 'Broadcasting new tokens';

	/// en: 'Broadcasting spending history'
	String get broadcastingSpent => 'Broadcasting spending history';

	/// en: 'Finalizing'
	String get finalizing => 'Finalizing';

	/// en: 'Selecting tokens'
	String get selectingTokens => 'Selecting tokens';

	/// en: 'Requesting melt quote'
	String get requestingMeltQuote => 'Requesting melt quote';

	/// en: 'Melting'
	String get melting => 'Melting';

	/// en: 'Requesting mint quote'
	String get requestingMintQuote => 'Requesting mint quote';

	/// en: 'Minting'
	String get minting => 'Minting';

	/// en: 'Can't swap directly with a lightning wallet destination. Please select a mint to swap between mints or use the 'to' field to select a wallet destination.'
	String get cantSwapWithWallet => 'Can\'t swap directly with a lightning wallet destination. Please select a mint to swap between mints or use the \'to\' field to select a wallet destination.';

	/// en: 'Select destination'
	String get selectDestination => 'Select destination';

	/// en: 'Internal wallets'
	String get internalWallets => 'Internal wallets';

	/// en: 'Verify Token'
	String get verifyToken => 'Verify Token';

	/// en: 'Memo'
	String get memo => 'Memo';

	/// en: 'Paying invoice'
	String get payingInvoice => 'Paying invoice';

	/// en: 'Add mint'
	String get addMint => 'Add mint';

	/// en: 'Getting mint info'
	String get gettingMintInfo => 'Getting mint info';

	/// en: 'Generating invoice'
	String get generatingInvoice => 'Generating invoice';

	/// en: 'Check Payment Status'
	String get checkPaymentStatus => 'Check Payment Status';

	/// en: 'Waiting for payment confirmation…'
	String get paidNoteWaitingPayment => 'Waiting for payment confirmation…';

	/// en: 'Payment received — publishing your note…'
	String get paidNotePublishing => 'Payment received — publishing your note…';

	/// en: 'you're all set'
	String get paidNoteSuccessTitle => 'you\'re all set';

	/// en: 'no external wallet is available to complete this payment'
	String get paidNoteNoExternalWallet => 'no external wallet is available to complete this payment';

	/// en: 'Deposit Succeeded'
	String get depositSuccess => 'Deposit Succeeded';

	/// en: 'Send eCash'
	String get sendEcash => 'Send eCash';

	/// en: 'Create and share a Cashu token'
	String get sendEcashDesc => 'Create and share a Cashu token';

	/// en: 'Insufficient funds'
	String get insufficientFunds => 'Insufficient funds';

	/// en: 'Copy Token'
	String get copyToken => 'Copy Token';

	/// en: 'Share Token'
	String get shareToken => 'Share Token';

	/// en: 'Create Token'
	String get createToken => 'Create Token';

	/// en: 'eCash'
	String get eCash => 'eCash';

	/// en: 'No token can be found'
	String get noTokenCanBeFound => 'No token can be found';

	/// en: 'Already spent'
	String get alreadySpent => 'Already spent';

	/// en: 'Check Status'
	String get checkStatus => 'Check Status';

	/// en: 'Delete Token'
	String get deleteToken => 'Delete Token';

	/// en: 'Are you sure you want to delete this token? This action cannot be undone.'
	String get deleteTokenDesc => 'Are you sure you want to delete this token? This action cannot be undone.';

	/// en: 'Nut Zap'
	String get nutZap => 'Nut Zap';

	/// en: 'Send sats to a user via Nostr'
	String get nutZapDesc => 'Send sats to a user via Nostr';

	/// en: 'Sync'
	String get syncData => 'Sync';

	/// en: 'Checking tokens validity'
	String get checkingTokensValidity => 'Checking tokens validity';

	/// en: 'Nut Zap Sent'
	String get nutZapSent => 'Nut Zap Sent';

	/// en: 'No NutZaps found'
	String get noNutzapsFound => 'No NutZaps found';

	/// en: 'You haven't received any NutZaps yet.'
	String get noNutzapsFoundDesc => 'You haven\'t received any NutZaps yet.';

	/// en: 'Swap was Successful'
	String get swapSuccessful => 'Swap was Successful';

	/// en: 'NutZap Claimed Successfully'
	String get nutzapClaimedSuccessful => 'NutZap Claimed Successfully';

	/// en: 'Initializing'
	String get initializing => 'Initializing';

	/// en: '{{name}} nut zapped you {{number}} sats'
	String userNutZappedYou({required Object name, required Object number}) => '${name} nut zapped you ${number} sats';

	/// en: 'Note deleted successfully'
	String get noteDeletedSuccessfully => 'Note deleted successfully';

	/// en: 'eCash Created'
	String get ecashCreated => 'eCash Created';

	/// en: 'To Mint'
	String get toMint => 'To Mint';

	/// en: 'To Lightning'
	String get toLightning => 'To Lightning';

	/// en: 'Pay or Withdraw'
	String get payOrWithdraw => 'Pay or Withdraw';

	/// en: 'Withdraw'
	String get withdraw => 'Withdraw';

	/// en: 'Ecash'
	String get ecash => 'Ecash';

	/// en: 'Lightning Network'
	String get lightningNetwork => 'Lightning Network';

	/// en: 'Pay Lightning invoice or to lightning address'
	String get lightningNetworkDesc => 'Pay Lightning invoice or to lightning address';

	/// en: 'Info'
	String get info => 'Info';

	/// en: 'Follow packs'
	String get followPacks => 'Follow packs';

	/// en: 'Explore and find packs to use on Nostr'
	String get followPacksDesc => 'Explore and find packs to use on Nostr';

	/// en: 'Starter packs'
	String get starterPacks => 'Starter packs';

	/// en: 'Media packs'
	String get mediaPacks => 'Media packs';

	/// en: 'No packs found'
	String get noPacksFound => 'No packs found';

	/// en: 'You haven't followed any packs yet.'
	String get noPacksFoundDesc => 'You haven\'t followed any packs yet.';

	/// en: 'Browse pack'
	String get browsePack => 'Browse pack';

	/// en: 'In this pack ({{number}})'
	String inThisPack({required Object number}) => 'In this pack (${number})';

	/// en: 'Community'
	String get community => 'Community';

	/// en: 'Pack created successfully'
	String get packCreated => 'Pack created successfully';

	/// en: 'Error occured while creating pack'
	String get errorOnCreatingPack => 'Error occured while creating pack';

	/// en: 'Error occured while updating pack'
	String get errorOnUpdatingPack => 'Error occured while updating pack';

	/// en: 'Clone pack'
	String get clonePack => 'Clone pack';

	/// en: 'Add pack'
	String get addPack => 'Add pack';

	/// en: 'Update pack'
	String get updatePack => 'Update pack';

	/// en: 'People ({{number}})'
	String peopleCount({required Object number}) => 'People (${number})';

	/// en: 'Number of people in this pack'
	String get peopleCountDesc => 'Number of people in this pack';

	/// en: 'Pack deleted successfully'
	String get packDeleted => 'Pack deleted successfully';

	/// en: 'Error occured while deleting event'
	String get errorDeletingEvent => 'Error occured while deleting event';

	/// en: 'Pack updated successfully'
	String get packUpdated => 'Pack updated successfully';

	/// en: 'Pack cloned successfully'
	String get packCloned => 'Pack cloned successfully';

	/// en: 'Delete Pack'
	String get deletePack => 'Delete Pack';

	/// en: 'Are you sure you want to delete this pack? This action cannot be undone.'
	String get deletePackDesc => 'Are you sure you want to delete this pack? This action cannot be undone.';

	/// en: 'Pick a pack and start your feed with content from its creators'
	String get starterPacksDesc => 'Pick a pack and start your feed with content from its creators';

	/// en: '+ {{number}} others'
	String othersNumber({required Object number}) => '+ ${number} others';

	/// en: 'Add more follow packs to enjoy a tailored feed.'
	String get noPacksFoundSettingsDesc => 'Add more follow packs to enjoy a tailored feed.';

	/// en: 'Delete Message'
	String get deleteMessage => 'Delete Message';

	/// en: 'Are you sure you want to delete this message? This action cannot be undone.'
	String get deleteMessageDesc => 'Are you sure you want to delete this message? This action cannot be undone.';

	/// en: 'Error occured while deleting message'
	String get errorDeletingMessage => 'Error occured while deleting message';

	/// en: 'Message deleted successfully'
	String get messageDeleted => 'Message deleted successfully';

	/// en: 'Relay already exists'
	String get relayAlreadyExists => 'Relay already exists';

	/// en: 'selected'
	String get selected => 'selected';

	/// en: 'This note and its thread are muted, you won't get notifications or see new replies in your feed'
	String get threadMutedDescription => 'This note and its thread are muted, you won\'t get notifications or see new replies in your feed';

	/// en: 'Schedule your post'
	String get scheduleYourPost => 'Schedule your post';

	/// en: 'Schedule your post to be published at a later time'
	String get scheduleYourPostDesc => 'Schedule your post to be published at a later time';

	/// en: 'Paid note scheduled'
	String get paidNoteScheduled => 'Paid note scheduled';

	/// en: 'Note scheduled'
	String get noteScheduled => 'Note scheduled';

	/// en: 'Published'
	String get published => 'Published';

	/// en: 'Drafts'
	String get drafts => 'Drafts';

	/// en: 'Scheduled'
	String get scheduled => 'Scheduled';

	/// en: 'Schedule'
	String get schedule => 'Schedule';

	/// en: 'Scheduled on: {{date}}'
	String scheduledOn({required Object date}) => 'Scheduled on: ${date}';

	/// en: 'Delete Scheduled Note'
	String get deleteScheduledNote => 'Delete Scheduled Note';

	/// en: 'Are you sure you want to delete this scheduled note? This action cannot be undone.'
	String get deleteScheduleNoteDesc => 'Are you sure you want to delete this scheduled note? This action cannot be undone.';

	/// en: 'Reschedule'
	String get reschedule => 'Reschedule';

	/// en: 'No scheduled notes found'
	String get noScheduledNotesFound => 'No scheduled notes found';

	/// en: 'You haven't scheduled any notes yet.'
	String get noScheduledNotesFoundDesc => 'You haven\'t scheduled any notes yet.';

	/// en: 'Share Pack'
	String get sharePack => 'Share Pack';

	/// en: 'Error occured while submitting review'
	String get errorSubmittingReview => 'Error occured while submitting review';

	/// en: 'Review submitted successfully'
	String get reviewSubmitted => 'Review submitted successfully';

	/// en: 'Reviews'
	String get reviews => 'Reviews';

	/// en: 'No reviews'
	String get noReviews => 'No reviews';

	/// en: 'No reviews found'
	String get noReviewsDesc => 'No reviews found';

	/// en: 'Write review'
	String get writeReview => 'Write review';

	/// en: 'Write a comment...'
	String get writeComment => 'Write a comment...';

	/// en: 'Submit Review'
	String get submitReview => 'Submit Review';

	/// en: 'Loading reviews'
	String get loadingReviews => 'Loading reviews';

	/// en: '({{number}}) review(s) '
	String reviewsCount({required Object number}) => '(${number}) review(s) ';

	/// en: 'Request code'
	String get requestCode => 'Request code';

	/// en: 'No invite code found'
	String get noInviteCodeFound => 'No invite code found';

	/// en: 'Relay Invite Code'
	String get relayInviteCode => 'Relay Invite Code';

	/// en: 'Code copied to clipboard'
	String get codeCopiedToClipboard => 'Code copied to clipboard';

	/// en: 'Join request sent'
	String get joinRequestSent => 'Join request sent';

	/// en: 'Error joining relay'
	String get errorJoiningRelay => 'Error joining relay';

	/// en: 'Error leaving relay'
	String get errorLeavingRelay => 'Error leaving relay';

	/// en: 'Get invite code'
	String get getInviteCode => 'Get invite code';

	/// en: 'Enter the invite code to join the relay'
	String get joinRelayDesc => 'Enter the invite code to join the relay';

	/// en: 'Auto Translation'
	String get autoTranslation => 'Auto Translation';

	/// en: 'Automatically translate notes to your preferred language'
	String get autoTranslationDesc => 'Automatically translate notes to your preferred language';

	/// en: 'Pending'
	String get pending => 'Pending';

	/// en: 'Send gift'
	String get sendGift => 'Send gift';

	/// en: 'Send sats as gifts, the receiver will get a notification to claim it'
	String get sendGiftDesc => 'Send sats as gifts, the receiver will get a notification to claim it';

	/// en: 'Choose cover'
	String get chooseCover => 'Choose cover';

	/// en: 'Gift sent successfully!'
	String get giftSentSuccessfully => 'Gift sent successfully!';

	/// en: 'Sats'
	String get sats => 'Sats';

	/// en: 'Write a message (optional)'
	String get writeMessageOptional => 'Write a message (optional)';

	/// en: 'Refund wallet'
	String get refundWallet => 'Refund wallet';

	/// en: 'previous'
	String get previous => 'previous';

	/// en: 'Failed to generate invoice from gift bridge'
	String get errorGeneratingBridgeInvoice => 'Failed to generate invoice from gift bridge';

	/// en: 'Gift claimed successfully!'
	String get giftClaimedSuccessfully => 'Gift claimed successfully!';

	/// en: 'Error claiming gift. Please try again later.'
	String get errorClaimingGift => 'Error claiming gift. Please try again later.';

	/// en: 'Claim before'
	String get claimBefore => 'Claim before';

	/// en: 'Expired'
	String get expired => 'Expired';

	/// en: 'Gift sent'
	String get giftSent => 'Gift sent';

	/// en: 'You received a gift'
	String get youReceivedGift => 'You received a gift';

	/// en: 'Enter lightning address'
	String get enterLightningAddress => 'Enter lightning address';

	/// en: 'Encryption failed'
	String get encryptionFailed => 'Encryption failed';

	/// en: 'Refunded'
	String get refunded => 'Refunded';

	/// en: 'Blossom management'
	String get blossomManagement => 'Blossom management';

	/// en: 'Your files across BLOSSOM servers'
	String get blossomManagementDesc => 'Your files across BLOSSOM servers';

	/// en: 'Blossom storage'
	String get blossomStorage => 'Blossom storage';

	/// en: 'Manage blossom content'
	String get manageBlossomContent => 'Manage blossom content';

	/// en: 'All servers'
	String get allServers => 'All servers';

	/// en: 'Copy URL'
	String get copyUrl => 'Copy URL';

	/// en: 'Are you sure you want to delete this media from the server?'
	String get confirmDeleteMedia => 'Are you sure you want to delete this media from the server?';

	/// en: 'Upload'
	String get upload => 'Upload';

	/// en: 'Media deleted successfully'
	String get deleteSuccessful => 'Media deleted successfully';

	/// en: 'Failed to delete media'
	String get deleteFailed => 'Failed to delete media';

	/// en: 'content found'
	String get contentFound => 'content found';

	/// en: 'no content found'
	String get noContentFound => 'no content found';

	/// en: 'Download file'
	String get downloadFile => 'Download file';

	/// en: 'Copy hash'
	String get copyHash => 'Copy hash';

	/// en: 'Mirror'
	String get mirror => 'Mirror';

	/// en: 'Mirroring media...'
	String get mirroring => 'Mirroring media...';

	/// en: 'Media mirrored successfully'
	String get mirrorSuccessful => 'Media mirrored successfully';

	/// en: 'Failed to mirror media'
	String get mirrorFailed => 'Failed to mirror media';

	/// en: 'File downloaded successfully'
	String get downloadSuccessful => 'File downloaded successfully';

	/// en: 'Failed to download file'
	String get downloadFailed => 'Failed to download file';

	/// en: 'Downloading file...'
	String get downloading => 'Downloading file...';

	/// en: 'No file chosen'
	String get noFileChosen => 'No file chosen';

	/// en: 'Upload file'
	String get uploadFile => 'Upload file';

	/// en: 'Servers'
	String get servers => 'Servers';

	/// en: 'Drag and drop or select a file'
	String get dragAndDropOrSelectFile => 'Drag and drop or select a file';

	/// en: 'File uploaded successfully'
	String get uploadSuccessful => 'File uploaded successfully';

	/// en: 'Failed to upload file'
	String get uploadFailed => 'Failed to upload file';

	/// en: 'Video selected'
	String get videoSelected => 'Video selected';

	/// en: 'MIME'
	String get mime => 'MIME';

	/// en: 'Hash'
	String get hashLabel => 'Hash';

	/// en: 'Date'
	String get dateLabel => 'Date';

	/// en: 'Size'
	String get sizeLabel => 'Size';

	/// en: 'Math equation'
	String get mathEquation => 'Math equation';

	/// en: 'table'
	String get table => 'table';

	/// en: 'rows'
	String get rows => 'rows';

	/// en: 'columns'
	String get columns => 'columns';

	/// en: 'Invalid equation'
	String get invalidEquation => 'Invalid equation';

	/// en: 'Tag a user'
	String get tagUser => 'Tag a user';

	/// en: 'Export as PDF'
	String get exportPdf => 'Export as PDF';

	/// en: 'Separator'
	String get separator => 'Separator';

	/// en: 'Privacy policies'
	String get privacyPolicies => 'Privacy policies';

	/// en: 'Terms & conditions'
	String get termsAndConditions => 'Terms & conditions';

	/// en: 'Refund policy'
	String get refundPolicy => 'Refund policy';

	/// en: 'Premium'
	String get premium => 'Premium';

	/// en: 'Spend your points to unlock Basic or Premium subscription plans and their perks.'
	String get consumablePointsPerksDesc1 => 'Spend your points to unlock Basic or Premium subscription plans and their perks.';

	/// en: 'Cover the fee for a paid note with your points instead of paying in SATs.'
	String get consumablePointsPerksDesc2 => 'Cover the fee for a paid note with your points instead of paying in SATs.';

	/// en: 'Request a redeem code once you're eligible and cash it out to your lightning address.'
	String get consumablePointsPerksDesc3 => 'Request a redeem code once you\'re eligible and cash it out to your lightning address.';

	/// en: 'Consumed points'
	String get consumedPoints => 'Consumed points';

	/// en: 'Relay list required'
	String get relayListRequiredTitle => 'Relay list required';

	/// en: 'To update your profile, you need to set up a relay list first.'
	String get relayListRequiredDesc => 'To update your profile, you need to set up a relay list first.';

	/// en: 'Go to relay settings'
	String get goToRelaySettings => 'Go to relay settings';

	/// en: 'Transactions'
	String get transactions => 'Transactions';

	/// en: 'Join relay'
	String get joinRelay => 'Join relay';

	/// en: 'Leave relay'
	String get leaveRelay => 'Leave relay';

	/// en: 'Invite code'
	String get inviteCode => 'Invite code';

	/// en: 'Enter invite code'
	String get enterInviteCode => 'Enter invite code';

	/// en: 'Repost'
	String get repost => 'Repost';

	/// en: 'Nested replies'
	String get nestedReplies => 'Nested replies';

	/// en: 'Display note replies in a nested tree structure instead of a flat list.'
	String get nestedRepliesDesc => 'Display note replies in a nested tree structure instead of a flat list.';

	/// en: 'Content cards'
	String get contentCards => 'Content cards';

	/// en: 'Wrap feed items in a bordered card. Available in fluid mode only.'
	String get contentCardsDesc => 'Wrap feed items in a bordered card. Available in fluid mode only.';

	/// en: 'Quote'
	String get quote => 'Quote';

	/// en: 'Glass Mode'
	String get appThemeMode => 'Glass Mode';

	/// en: 'Enable glass theme for a frosted, translucent design.'
	String get appThemeModeDesc => 'Enable glass theme for a frosted, translucent design.';

	/// en: 'Glass quality'
	String get glassQuality => 'Glass quality';

	/// en: 'Higher quality looks richer but uses more GPU power.'
	String get glassQualityDesc => 'Higher quality looks richer but uses more GPU power.';

	/// en: 'Premium'
	String get glassQualityPremium => 'Premium';

	/// en: 'Standard'
	String get glassQualityStandard => 'Standard';

	/// en: 'Minimal'
	String get glassQualityMinimal => 'Minimal';

	/// en: 'Switch to Cashu'
	String get switchToCashu => 'Switch to Cashu';

	/// en: 'Switch to NWC'
	String get switchToNwc => 'Switch to NWC';

	/// en: 'Quick post'
	String get quickPost => 'Quick post';

	/// en: 'Long-form'
	String get longForm => 'Long-form';

	/// en: 'Photo or clip'
	String get photoOrClip => 'Photo or clip';

	/// en: 'Smart embed'
	String get smartEmbed => 'Smart embed';

	/// en: 'Lightning'
	String get lightning => 'Lightning';

	/// en: 'Subscription & Usage'
	String get subscription => 'Subscription & Usage';

	/// en: 'Keep'
	String get keep => 'Keep';

	/// en: '/ month'
	String get settings_plan_period => '/ month';

	/// en: 'Lightning'
	String get settings_payment_method_lightning => 'Lightning';

	/// en: 'Card'
	String get settings_payment_method_card => 'Card';

	/// en: 'Current plan'
	String get sub_current_plan => 'Current plan';

	/// en: 'Current plan'
	String get sub_current => 'Current plan';

	/// en: 'Plan'
	String get sub_plan_label => 'Plan';

	/// en: 'Status'
	String get sub_status_label => 'Status';

	/// en: 'Active'
	String get sub_status_active => 'Active';

	/// en: 'Trial'
	String get sub_status_trial => 'Trial';

	/// en: 'Cancelling'
	String get sub_status_cancelling => 'Cancelling';

	/// en: 'Inactive'
	String get sub_status_inactive => 'Inactive';

	/// en: 'Billing details'
	String get sub_billing_details => 'Billing details';

	/// en: 'Next renewal'
	String get sub_next_renewal => 'Next renewal';

	/// en: 'Payment method'
	String get sub_payment_method => 'Payment method';

	/// en: 'Last payment'
	String get sub_last_payment => 'Last payment';

	/// en: 'Trial active — ends {{date}}'
	String sub_trial_active({required Object date}) => 'Trial active — ends ${date}';

	/// en: 'Subscription ending on {{date}} — will revert to Free'
	String sub_ending_on({required Object date}) => 'Subscription ending on ${date} — will revert to Free';

	/// en: 'Pending plan change'
	String get sub_pending_change => 'Pending plan change';

	/// en: 'Change'
	String get sub_change_label => 'Change';

	/// en: 'Takes effect on'
	String get sub_takes_effect => 'Takes effect on';

	/// en: 'Scheduled on'
	String get sub_scheduled_on => 'Scheduled on';

	/// en: 'Cancel this change'
	String get sub_cancel_change => 'Cancel this change';

	/// en: 'Pending plan change cancelled.'
	String get sub_cancel_change_success => 'Pending plan change cancelled.';

	/// en: 'Manage plans'
	String get sub_manage_plans => 'Manage plans';

	/// en: 'Switch'
	String get sub_switch => 'Switch';

	/// en: 'You can upgrade your plan or switch payment methods once your current billing cycle ends.'
	String get sub_note_lightning => 'You can upgrade your plan or switch payment methods once your current billing cycle ends.';

	/// en: 'Changing your payment method requires a cancellation of your current subscription.'
	String get sub_note_stripe => 'Changing your payment method requires a cancellation of your current subscription.';

	/// en: 'Actions'
	String get sub_actions => 'Actions';

	/// en: 'Upgrade now'
	String get sub_upgrade_now => 'Upgrade now';

	/// en: 'Manage subscription'
	String get sub_manage_subscription => 'Manage subscription';

	/// en: 'Manage billing'
	String get sub_manage_billing => 'Manage billing';

	/// en: 'Cancel subscription'
	String get sub_cancel => 'Cancel subscription';

	/// en: 'Yes, cancel'
	String get sub_cancel_confirm => 'Yes, cancel';

	/// en: 'Subscription will end at the current period.'
	String get sub_cancel_success => 'Subscription will end at the current period.';

	/// en: 'Resume subscription'
	String get sub_resume => 'Resume subscription';

	/// en: 'Subscription resumed successfully.'
	String get sub_resume_success => 'Subscription resumed successfully.';

	/// en: 'Plan change scheduled for next cycle.'
	String get sub_change_success => 'Plan change scheduled for next cycle.';

	/// en: 'Action failed. Please try again.'
	String get sub_action_failed => 'Action failed. Please try again.';

	/// en: 'Payment history'
	String get sub_payment_history => 'Payment history';

	/// en: 'No payments recorded yet'
	String get sub_no_payments => 'No payments recorded yet';

	/// en: 'Failed to load subscription data. Please try again.'
	String get sub_load_error => 'Failed to load subscription data. Please try again.';

	/// en: 'Retry'
	String get sub_retry => 'Retry';

	/// en: 'Usage'
	String get sub_usage => 'Usage';

	/// en: 'Subscription'
	String get sub_subscription_tab => 'Subscription';

	/// en: 'Usage'
	String get sub_usage_tab => 'Usage';

	/// en: 'Unlimited'
	String get sub_usage_unlimited => 'Unlimited';

	/// en: 'Locked'
	String get sub_usage_locked => 'Locked';

	/// en: 'Upgrade to unlock this feature'
	String get sub_usage_upgrade_prompt => 'Upgrade to unlock this feature';

	/// en: 'Quota exceeded'
	String get usage_quota_exceeded => 'Quota exceeded';

	/// en: 'Quota exceeded — renews in {{time}}'
	String usage_quota_exceeded_renews({required Object time}) => 'Quota exceeded — renews in ${time}';

	/// en: '{{count}} days'
	String usage_renews_days({required Object count}) => '${count} days';

	/// en: '{{count}} hours'
	String usage_renews_hours({required Object count}) => '${count} hours';

	/// en: 'moments'
	String get usage_renews_soon => 'moments';

	/// en: 'Limit reached'
	String get usage_limit_reached_short => 'Limit reached';

	/// en: 'Upgrade'
	String get usage_upgrade => 'Upgrade';

	/// en: 'Consumed storage'
	String get media_consumed_storage => 'Consumed storage';

	/// en: 'Search by hash, type or URL'
	String get media_search_hint => 'Search by hash, type or URL';

	/// en: 'Add server'
	String get media_yakipro_server_action => 'Add server';

	/// en: 'Free trial'
	String get trial_banner_label => 'Free trial';

	/// en: '{{days}} days left'
	String trial_banner_days_left({required Object days}) => '${days} days left';

	/// en: 'Resets in {{time}}'
	String sub_usage_resets_in({required Object time}) => 'Resets in ${time}';

	/// en: 'Resets soon'
	String get sub_usage_resets_soon => 'Resets soon';

	/// en: 'Could not load usage data'
	String get sub_usage_load_error => 'Could not load usage data';

	/// en: 'Log in to view your subscription and usage details.'
	String get sub_login_required => 'Log in to view your subscription and usage details.';

	/// en: 'Connect to Yaki to view your subscription and usage details.'
	String get sub_connect_required => 'Connect to Yaki to view your subscription and usage details.';

	/// en: 'Connect to Yaki'
	String get sub_connect_btn => 'Connect to Yaki';

	/// en: 'daily'
	String get sub_usage_period_daily => 'daily';

	/// en: 'monthly'
	String get sub_usage_period_monthly => 'monthly';

	/// en: 'Pricing'
	String get pricing => 'Pricing';

	/// en: '$ USD'
	String get pricing_toggle_usd => '\$ USD';

	/// en: '⚡ Sats'
	String get pricing_toggle_sats => '⚡ Sats';

	/// en: 'sats / month'
	String get pricing_sats_period => 'sats / month';

	/// en: '≈ {{price}} / month'
	String pricing_approx_usd({required Object price}) => '≈ ${price} / month';

	/// en: '≈ {{sats}} sats / month'
	String pricing_approx_sats({required Object sats}) => '≈ ${sats} sats / month';

	/// en: '≈ {{sats}} sats / month · 10% off with ⚡'
	String pricing_approx_sats_discount({required Object sats}) => '≈ ${sats} sats / month · 10% off with ⚡';

	/// en: '{{plan}} plan'
	String pricing_plan_label({required Object plan}) => '${plan} plan';

	/// en: 'WELCOME BACK,'
	String get pricing_welcome_back => 'WELCOME BACK,';

	/// en: 'You're one plan away from'
	String get pricing_headline_1 => 'You\'re one plan away from';

	/// en: 'owning your creative future.'
	String get pricing_headline_2 => 'owning your creative future.';

	/// en: 'Your keys, your content, your revenue. Join thousands of creators publishing on Nostr — censorship-resistant, Lightning-native, and fully yours.'
	String get pricing_body => 'Your keys, your content, your revenue. Join thousands of creators publishing on Nostr — censorship-resistant, Lightning-native, and fully yours.';

	/// en: 'No commission on earnings'
	String get pricing_pill_no_commission => 'No commission on earnings';

	/// en: 'Cancel anytime'
	String get pricing_pill_cancel => 'Cancel anytime';

	/// en: 'Pay in sats or fiat'
	String get pricing_pill_pay => 'Pay in sats or fiat';

	/// en: 'Self-sovereign identity'
	String get pricing_pill_sovereign => 'Self-sovereign identity';

	/// en: 'Pay with Bitcoin Lightning and get 10% off any plan.'
	String get pricing_ln_discount_off => 'Pay with Bitcoin Lightning and get 10% off any plan.';

	/// en: 'Sats prices already include a 10% Lightning discount.'
	String get pricing_ln_discount_on => 'Sats prices already include a 10% Lightning discount.';

	/// en: 'Most popular'
	String get pricing_most_popular => 'Most popular';

	/// en: 'Cancel anytime from settings. Billed monthly.'
	String get pricing_footer => 'Cancel anytime from settings. Billed monthly.';

	/// en: 'Downgrade'
	String get pricing_free_cta_downgrade => 'Downgrade';

	/// en: 'Classic editor'
	String get pricing_free_feature_classic_editor => 'Classic editor';

	/// en: 'Nostr-native identity'
	String get pricing_free_feature_nostr_identity => 'Nostr-native identity';

	/// en: 'Pay notes & subscriptions with Yaki Points'
	String get pricing_free_feature_points => 'Pay notes & subscriptions with Yaki Points';

	/// en: 'Articles & Notes publishing'
	String get pricing_free_feature_publishing => 'Articles & Notes publishing';

	/// en: '500 MB Blossom storage'
	String get pricing_free_feature_storage => '500 MB Blossom storage';

	/// en: 'Limited daily translations'
	String get pricing_free_feature_translations => 'Limited daily translations';

	/// en: '1 YakiHonne wallet'
	String get pricing_free_feature_wallet => '1 YakiHonne wallet';

	/// en: 'Free'
	String get pricing_free_name => 'Free';

	/// en: '$0'
	String get pricing_free_price => '\$0';

	/// en: 'Pay with Lightning'
	String get pricing_pay_lightning => 'Pay with Lightning';

	/// en: 'Waiting for payment…'
	String get pricing_waiting => 'Waiting for payment…';

	/// en: 'Cancel'
	String get pricing_cancel => 'Cancel';

	/// en: 'Invoice copied!'
	String get pricing_invoice_copied => 'Invoice copied!';

	/// en: 'Payment confirmed!'
	String get pricing_payment_confirmed => 'Payment confirmed!';

	/// en: 'Choose your name'
	String get onboarding_title => 'Choose your name';

	/// en: 'Welcome aboard'
	String get onboarding_eyebrow => 'Welcome aboard';

	/// en: 'Claim your name'
	String get onboarding_heading => 'Claim your name';

	/// en: 'Pick one name and we'll set up your profile link, your NIP-05 address and your Lightning address at once.'
	String get onboarding_desc => 'Pick one name and we\'ll set up your profile link, your NIP-05 address and your Lightning address at once.';

	/// en: 'Username'
	String get onboarding_name_label => 'Username';

	/// en: 'yourname'
	String get onboarding_name_hint => 'yourname';

	/// en: 'NIP-05 address'
	String get onboarding_nostr_address => 'NIP-05 address';

	/// en: 'Lightning address'
	String get onboarding_lightning_address => 'Lightning address';

	/// en: 'Usernames are lowercase, 3–30 characters, letters, numbers, _ and - only. They cannot be changed once set.'
	String get onboarding_username_rules => 'Usernames are lowercase, 3–30 characters, letters, numbers, _ and - only. They cannot be changed once set.';

	/// en: 'Use 3–30 lowercase letters, numbers, _ or - only.'
	String get onboarding_username_invalid => 'Use 3–30 lowercase letters, numbers, _ or - only.';

	/// en: 'Claim my name'
	String get onboarding_claim => 'Claim my name';

	/// en: 'You're all set'
	String get onboarding_done_title => 'You\'re all set';

	/// en: 'Your identity is ready across Yakihonne.'
	String get onboarding_done_desc => 'Your identity is ready across Yakihonne.';

	/// en: 'Continue'
	String get onboarding_done_cta => 'Continue';

	/// en: 'Maybe later'
	String get onboarding_maybe_later => 'Maybe later';

	/// en: 'Replace the NIP-05 address on my Nostr profile'
	String get onboarding_override_nip05 => 'Replace the NIP-05 address on my Nostr profile';

	/// en: 'Replace the Lightning address on my Nostr profile'
	String get onboarding_override_lud16 => 'Replace the Lightning address on my Nostr profile';

	/// en: 'Replace the NIP-05 and Lightning addresses on my Nostr profile'
	String get onboarding_override_both => 'Replace the NIP-05 and Lightning addresses on my Nostr profile';

	/// en: 'Your profile currently uses {{current}}. Unchecking keeps your profile as it is — the name is still claimed on your account.'
	String onboarding_override_desc({required Object current}) => 'Your profile currently uses ${current}. Unchecking keeps your profile as it is — the name is still claimed on your account.';

	/// en: 'That name is already taken for a wallet. Try another one.'
	String get onboarding_wallet_taken => 'That name is already taken for a wallet. Try another one.';

	/// en: 'The wallet was set up but the response couldn't be read. Try again.'
	String get onboarding_wallet_unreadable => 'The wallet was set up but the response couldn\'t be read. Try again.';

	/// en: 'That didn't go through. Try again.'
	String get onboarding_claim_failed => 'That didn\'t go through. Try again.';

	/// en: 'Available'
	String get onboarding_status_available => 'Available';

	/// en: 'Taken'
	String get onboarding_status_taken => 'Taken';

	/// en: 'Already yours'
	String get onboarding_status_already_set => 'Already yours';

	/// en: 'Yaki NIP-05'
	String get yakiNip05 => 'Yaki NIP-05';

	/// en: 'Yaki username'
	String get yakiUsername => 'Yaki username';

	/// en: 'This address is already set on your Nostr profile.'
	String get yakiNip05AlreadySet => 'This address is already set on your Nostr profile.';

	/// en: 'Change name'
	String get yakiNip05ChangeName => 'Change name';

	/// en: 'Claiming a new name replaces your current Yaki NIP-05 and updates your Nostr profile.'
	String get yakiNip05ReplaceWarning => 'Claiming a new name replaces your current Yaki NIP-05 and updates your Nostr profile.';

	/// en: 'Claim & use'
	String get yakiNip05ClaimAndUse => 'Claim & use';

	/// en: 'Revert changes'
	String get yakiNip05Revert => 'Revert changes';

	/// en: 'Link wallet'
	String get useConnectedWallet => 'Link wallet';

	/// en: '{{plan}} plan activated'
	String pricing_plan_activated({required Object plan}) => '${plan} plan activated';

	/// en: '· renews {{date}}'
	String pricing_renews({required Object date}) => '· renews ${date}';

	/// en: 'Refreshing your session…'
	String get pricing_refreshing => 'Refreshing your session…';

	/// en: 'Connection lost. Please refresh if payment was sent.'
	String get pricing_connection_lost => 'Connection lost. Please refresh if payment was sent.';

	/// en: 'Failed to get checkout link. Please try again.'
	String get pricing_error_checkout => 'Failed to get checkout link. Please try again.';

	/// en: 'Nothing to restore'
	String get pricing_restore_nothing => 'Nothing to restore';

	/// en: 'This purchase is already linked to another account. Sign in with that account to use it.'
	String get pricing_restore_other_account => 'This purchase is already linked to another account. Sign in with that account to use it.';

	/// en: 'Your subscription is already active.'
	String get pricing_restore_already_active => 'Your subscription is already active.';

	/// en: 'You already have an active subscription on this plan.'
	String get pricing_error_iap_already_active => 'You already have an active subscription on this plan.';

	/// en: 'Your subscription was purchased in another app. Change or cancel it there first.'
	String get pricing_error_iap_manage_in_other_app => 'Your subscription was purchased in another app. Change or cancel it there first.';

	/// en: 'Couldn't restore purchases. Please check your connection and try again.'
	String get pricing_error_restore_failed => 'Couldn\'t restore purchases. Please check your connection and try again.';

	/// en: 'We couldn't confirm your purchase. If you were charged, use Restore purchases or contact support.'
	String get pricing_error_validation => 'We couldn\'t confirm your purchase. If you were charged, use Restore purchases or contact support.';

	/// en: 'Confirming your new plan with the store. This can take a moment — no need to buy again.'
	String get pricing_iap_switching_plan => 'Confirming your new plan with the store. This can take a moment — no need to buy again.';

	/// en: 'The store couldn't complete the purchase. You have not been charged.'
	String get pricing_error_store => 'The store couldn\'t complete the purchase. You have not been charged.';

	/// en: 'This plan isn't available from the store right now. Please try again later.'
	String get pricing_error_product_unavailable => 'This plan isn\'t available from the store right now. Please try again later.';

	/// en: 'You already have an active web subscription. Manage it from the web to switch plans.'
	String get pricing_error_stripe_active => 'You already have an active web subscription. Manage it from the web to switch plans.';

	/// en: 'You already have an active subscription. Manage or cancel it from Settings before paying here to avoid being charged twice.'
	String get pricing_error_other_active => 'You already have an active subscription. Manage or cancel it from Settings before paying here to avoid being charged twice.';

	/// en: 'Lightning payments are not configured.'
	String get pricing_error_ln_not_configured => 'Lightning payments are not configured.';

	/// en: 'Failed to fetch Lightning address.'
	String get pricing_error_ln_fetch => 'Failed to fetch Lightning address.';

	/// en: 'Invalid Lightning address response.'
	String get pricing_error_ln_invalid => 'Invalid Lightning address response.';

	/// en: 'Failed to generate Lightning invoice.'
	String get pricing_error_ln_invoice => 'Failed to generate Lightning invoice.';

	/// en: 'Checkout'
	String get checkout_title => 'Checkout';

	/// en: 'Completing your purchase…'
	String get checkout_processing => 'Completing your purchase…';

	/// en: 'Keep this screen open — this usually takes a few seconds.'
	String get checkout_processing_hint => 'Keep this screen open — this usually takes a few seconds.';

	/// en: 'Order summary'
	String get checkout_order_summary => 'Order summary';

	/// en: 'Plan'
	String get checkout_plan => 'Plan';

	/// en: 'Total'
	String get checkout_total => 'Total';

	/// en: 'Payment method'
	String get checkout_method => 'Payment method';

	/// en: 'In-app purchase'
	String get checkout_method_iap => 'In-app purchase';

	/// en: 'Card'
	String get checkout_method_stripe => 'Card';

	/// en: 'Bitcoin Lightning'
	String get checkout_method_ln => 'Bitcoin Lightning';

	/// en: 'Payment couldn't be completed'
	String get checkout_failed => 'Payment couldn\'t be completed';

	/// en: 'Try again'
	String get checkout_retry => 'Try again';

	/// en: 'We opened checkout in your browser. Come back once you're done — your plan activates automatically.'
	String get checkout_stripe_opened => 'We opened checkout in your browser. Come back once you\'re done — your plan activates automatically.';

	/// en: 'Current Plan'
	String get pricing_current_plan => 'Current Plan';

	/// en: 'Upgrade to Premium'
	String get pricing_upgrade_to_pro => 'Upgrade to Premium';

	/// en: 'Subscribe'
	String get pricing_cta_subscribe => 'Subscribe';

	/// en: 'This is paid content'
	String get paid_note_sheet_title => 'This is paid content';

	/// en: 'Subscribe to Premium to stop seeing paid notes like this in your feed.'
	String get paid_note_sheet_body_subscribe => 'Subscribe to Premium to stop seeing paid notes like this in your feed.';

	/// en: 'Upgrade to Premium to stop seeing paid notes like this in your feed.'
	String get paid_note_sheet_body_upgrade => 'Upgrade to Premium to stop seeing paid notes like this in your feed.';

	/// en: 'Basic'
	String get pricing_plan_creator_name => 'Basic';

	/// en: '\$11.99'
	String get pricing_plan_creator_price => '\$11.99';

	/// en: 'Get Basic'
	String get pricing_plan_creator_cta => 'Get Basic';

	/// en: 'For writers who want to publish, monetize, and understand their audience.'
	String get pricing_plan_creator_desc => 'For writers who want to publish, monetize, and understand their audience.';

	/// en: 'Premium'
	String get pricing_plan_pro_name => 'Premium';

	/// en: '\$22.99'
	String get pricing_plan_pro_price => '\$22.99';

	/// en: 'Get Premium'
	String get pricing_plan_pro_cta => 'Get Premium';

	/// en: 'For serious creators who want AI in their corner and the full analytics picture.'
	String get pricing_plan_pro_desc => 'For serious creators who want AI in their corner and the full analytics picture.';

	/// en: 'Unlimited articles & notes publishing'
	String get pricing_feature_unlimited_publishing => 'Unlimited articles & notes publishing';

	/// en: 'Nostr-native identity (npub / nsec)'
	String get pricing_feature_nostr_identity => 'Nostr-native identity (npub / nsec)';

	/// en: 'Premium content gating (NIP-63)'
	String get pricing_feature_content_gating => 'Premium content gating (NIP-63)';

	/// en: 'Subscriber management'
	String get pricing_feature_subscriber_mgmt => 'Subscriber management';

	/// en: 'Lightning paywall — no commission'
	String get pricing_feature_ln_paywall => 'Lightning paywall — no commission';

	/// en: 'Creator Analytics — up to 3 months'
	String get pricing_feature_analytics_3m => 'Creator Analytics — up to 3 months';

	/// en: '50 GB Blossom media storage'
	String get pricing_feature_storage_50 => '50 GB Blossom media storage';

	/// en: 'AI Writing Assistant'
	String get pricing_feature_ai_writing => 'AI Writing Assistant';

	/// en: 'Second Reader AI'
	String get pricing_feature_second_reader => 'Second Reader AI';

	/// en: 'Energy Mapper'
	String get pricing_feature_energy_mapper => 'Energy Mapper';

	/// en: 'Everything in Basic'
	String get pricing_feature_everything_creator => 'Everything in Basic';

	/// en: 'AI Writing Assistant — unlimited'
	String get pricing_feature_ai_writing_unlimited => 'AI Writing Assistant — unlimited';

	/// en: 'Second Reader AI (all personas)'
	String get pricing_feature_second_reader_all => 'Second Reader AI (all personas)';

	/// en: 'Energy Mapper — per-sentence emotion graph'
	String get pricing_feature_energy_mapper_full => 'Energy Mapper — per-sentence emotion graph';

	/// en: 'Inline diff viewer — accept / reject changes'
	String get pricing_feature_diff_viewer => 'Inline diff viewer — accept / reject changes';

	/// en: 'Analytics — up to 3 years of history'
	String get pricing_feature_analytics_3y => 'Analytics — up to 3 years of history';

	/// en: 'Click-through bar drill-down per note/article'
	String get pricing_feature_bar_drilldown => 'Click-through bar drill-down per note/article';

	/// en: '100 GB Blossom media storage'
	String get pricing_feature_storage_100 => '100 GB Blossom media storage';

	/// en: 'Early access to new features'
	String get pricing_feature_early_access => 'Early access to new features';

	/// en: 'Premium AI Features'
	String get aiPanel_upgrade_title => 'Premium AI Features';

	/// en: 'Chat with your article'
	String get aiPanel_feature1 => 'Chat with your article';

	/// en: 'AI writing suggestions'
	String get aiPanel_feature2 => 'AI writing suggestions';

	/// en: 'Second reader AI review'
	String get aiPanel_feature3 => 'Second reader AI review';

	/// en: 'Ask AI'
	String get ask_ai_title => 'Ask AI';

	/// en: 'Ask anything…'
	String get ask_ai_placeholder => 'Ask anything…';

	/// en: 'Ask me to improve your article, rewrite a section, add an introduction, adjust tone, or anything else.'
	String get ask_ai_empty_hint => 'Ask me to improve your article, rewrite a section, add an introduction, adjust tone, or anything else.';

	/// en: 'Failed to get AI response'
	String get ask_ai_error => 'Failed to get AI response';

	/// en: 'Fix paragraph {{index}}: {{comment}}'
	String ask_ai_prefill_fix({required Object index, required Object comment}) => 'Fix paragraph ${index}: ${comment}';

	/// en: 'Review changes ({{count}})'
	String ask_ai_review_changes({required Object count}) => 'Review changes (${count})';

	/// en: 'Changes applied'
	String get ask_ai_changes_applied => 'Changes applied';

	/// en: 'AI Suggestions'
	String get diff_viewer_title => 'AI Suggestions';

	/// en: 'Accept all'
	String get diff_viewer_accept_all => 'Accept all';

	/// en: 'Reject all'
	String get diff_viewer_reject_all => 'Reject all';

	/// en: 'Accept'
	String get diff_viewer_accept => 'Accept';

	/// en: 'Reject'
	String get diff_viewer_reject => 'Reject';

	/// en: 'Accepted'
	String get diff_viewer_accepted => 'Accepted';

	/// en: 'Rejected'
	String get diff_viewer_rejected => 'Rejected';

	/// en: 'Premium'
	String get ai_upsell_badge => 'Premium';

	/// en: 'Upgrade to Premium to unlock AI-powered article tools.'
	String get ai_upsell_description => 'Upgrade to Premium to unlock AI-powered article tools.';

	/// en: 'Upgrade to Premium'
	String get ai_upsell_upgrade => 'Upgrade to Premium';

	/// en: 'Unlock Energy Mapper'
	String get energy_upsell_title => 'Unlock Energy Mapper';

	/// en: 'Energy Mapper'
	String get energy_mapper_title => 'Energy Mapper';

	/// en: 'Analyzing...'
	String get energy_mapper_loading => 'Analyzing...';

	/// en: 'No sentences could be analyzed. Try writing more content.'
	String get energy_mapper_empty => 'No sentences could be analyzed. Try writing more content.';

	/// en: 'Tap a dot or chip to explore'
	String get energy_mapper_tap_hint => 'Tap a dot or chip to explore';

	/// en: 'Low'
	String get energy_mapper_label_low => 'Low';

	/// en: 'Medium'
	String get energy_mapper_label_medium => 'Medium';

	/// en: 'High'
	String get energy_mapper_label_high => 'High';

	/// en: 'Second Reader'
	String get second_reader_title => 'Second Reader';

	/// en: 'Choose a reader persona'
	String get second_reader_choose => 'Choose a reader persona';

	/// en: 'Reading your article...'
	String get second_reader_loading => 'Reading your article...';

	/// en: 'Failed to analyze. Please try again.'
	String get second_reader_error => 'Failed to analyze. Please try again.';

	/// en: 'Article needs at least 50 words.'
	String get second_reader_min_words => 'Article needs at least 50 words.';

	/// en: 'No reactions from this persona.'
	String get second_reader_no_reactions => 'No reactions from this persona.';

	/// en: 'Last used'
	String get second_reader_last_used => 'Last used';

	/// en: 'Resolved ({{count}})'
	String second_reader_resolved({required Object count}) => 'Resolved (${count})';

	/// en: 'Paragraph {{index}}'
	String second_reader_paragraph({required Object index}) => 'Paragraph ${index}';

	/// en: 'Fixed with AI'
	String get second_reader_fixed_with_ai => 'Fixed with AI';

	/// en: 'Marked as read'
	String get second_reader_marked_read => 'Marked as read';

	/// en: 'Fix with AI'
	String get second_reader_fix_with_ai => 'Fix with AI';

	/// en: 'Improve with AI'
	String get second_reader_improve_with_ai => 'Improve with AI';

	/// en: 'Ignore'
	String get second_reader_ignore => 'Ignore';

	/// en: 'Switch'
	String get second_reader_switch => 'Switch';

	/// en: 'Classic'
	String get editor_classic => 'Classic';

	/// en: 'Premium'
	String get editor_advanced => 'Premium';

	/// en: 'Subscribe'
	String get creator_subscribe => 'Subscribe';

	/// en: 'Payment providers'
	String get creator_payment_providers => 'Payment providers';

	/// en: 'Choose a gateway to pay for your subscription'
	String get creator_choose_gateway => 'Choose a gateway to pay for your subscription';

	/// en: 'Subscription Plans'
	String get creator_subscription_plans => 'Subscription Plans';

	/// en: 'Subscribe Now'
	String get creator_subscribe_now => 'Subscribe Now';

	/// en: 'Could not initiate subscription'
	String get creator_subscribe_error => 'Could not initiate subscription';

	/// en: 'No subscription plans available'
	String get creator_no_plans => 'No subscription plans available';

	/// en: 'Lightning address not available'
	String get creator_lightning_unavailable => 'Lightning address not available';

	/// en: 'View My Subscriptions'
	String get creator_view_subscriptions => 'View My Subscriptions';

	/// en: 'Subscribed'
	String get creator_subscribed => 'Subscribed';

	/// en: '/ {{interval}}'
	String creator_subscribe_per_interval({required Object interval}) => '/ ${interval}';

	/// en: 'Login with Google'
	String get loginWithGoogle => 'Login with Google';

	/// en: 'Recover via Google'
	String get recoverWithGoogle => 'Recover via Google';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Sign in with Google'
	String get pomSignInWithGoogle => 'Sign in with Google';

	/// en: 'Sign in using your Google account via the Pomegranate protocol'
	String get pomLoginDesc => 'Sign in using your Google account via the Pomegranate protocol';

	/// en: 'Authenticating with Google…'
	String get pomAuthenticating => 'Authenticating with Google…';

	/// en: 'Checking account…'
	String get pomCheckingAccount => 'Checking account…';

	/// en: 'Creating account…'
	String get pomCreatingAccount => 'Creating account…';

	/// en: 'Save your private key'
	String get pomNewAccountTitle => 'Save your private key';

	/// en: 'Your private key has been generated. Save it securely before creating your account.'
	String get pomSaveKeyDesc => 'Your private key has been generated. Save it securely before creating your account.';

	/// en: 'Create Account'
	String get pomCreateAccount => 'Create Account';

	/// en: 'Google session expired. Please try again.'
	String get pomTokenExpired => 'Google session expired. Please try again.';

	/// en: 'Account confirmation timed out. Please try again.'
	String get pomAccountTimeout => 'Account confirmation timed out. Please try again.';

	/// en: 'Recover Private Key'
	String get pomRecoverTitle => 'Recover Private Key';

	/// en: 'Connect to operator servers to recover your private key. You need {{threshold}} of {{total}} shards.'
	String pomRecoverDesc({required Object threshold, required Object total}) => 'Connect to operator servers to recover your private key. You need ${threshold} of ${total} shards.';

	/// en: 'Recover shard'
	String get pomRecoverShard => 'Recover shard';

	/// en: 'Shard collected'
	String get pomShardCollected => 'Shard collected';

	/// en: '{{collected}}/{{threshold}} shards collected'
	String pomShardsProgress({required Object collected, required Object threshold}) => '${collected}/${threshold} shards collected';

	/// en: 'Private key recovered'
	String get pomRecoverSuccess => 'Private key recovered';

	/// en: 'Download key'
	String get pomDownloadKey => 'Download key';

	/// en: 'Unlink account'
	String get pomUnlinkTitle => 'Unlink account';

	/// en: 'First recover your private key and copy it — you'll need it to sign back in after unlinking.'
	String get pomUnlinkIntro => 'First recover your private key and copy it — you\'ll need it to sign back in after unlinking.';

	/// en: 'I've saved my key — continue'
	String get pomUnlinkContinue => 'I\'ve saved my key — continue';

	/// en: 'Unlink this account?'
	String get pomUnlinkConfirmTitle => 'Unlink this account?';

	/// en: 'Your account will be removed from {{host}}. You'll be signed out and must sign back in with your private key.'
	String pomUnlinkConfirmDesc({required Object host}) => 'Your account will be removed from ${host}. You\'ll be signed out and must sign back in with your private key.';

	/// en: 'Unlink'
	String get pomUnlinkConfirmAction => 'Unlink';

	/// en: 'Unlinking your account…'
	String get pomUnlinkProgress => 'Unlinking your account…';

	/// en: 'Account unlinked. You've been signed out.'
	String get pomUnlinkSuccess => 'Account unlinked. You\'ve been signed out.';

	/// en: 'Couldn't unlink your account. Please try again.'
	String get pomUnlinkFailed => 'Couldn\'t unlink your account. Please try again.';

	/// en: 'Private key copied'
	String get pomKeyCopied => 'Private key copied';

	/// en: 'Identity central'
	String get pomServerTitle => 'Identity central';

	/// en: 'Your account lives on this central. You can use ours, another provider, or your own.'
	String get pomServerDesc => 'Your account lives on this central. You can use ours, another provider, or your own.';

	/// en: 'Default'
	String get pomServerDefault => 'Default';

	/// en: 'Suggested'
	String get pomServerSuggested => 'Suggested';

	/// en: 'Custom'
	String get pomServerCustom => 'Custom';

	/// en: 'https://auth.example.com'
	String get pomServerCustomHint => 'https://auth.example.com';

	/// en: 'Enter a valid https:// address'
	String get pomServerInvalid => 'Enter a valid https:// address';

	/// en: 'Change'
	String get pomServerChange => 'Change';

	/// en: 'Choose your identity'
	String get pomFoundElsewhereTitle => 'Choose your identity';

	/// en: 'This Google account already has identities set up. Connect to one of them, or create another.'
	String get pomFoundElsewhereDesc => 'This Google account already has identities set up. Connect to one of them, or create another.';

	/// en: 'Not you?'
	String get pomNotYou => 'Not you?';

	/// en: 'Set up a different identity'
	String get pomNotYouDesc => 'Set up a different identity';

	/// en: 'Looking for an existing account…'
	String get pomSearchingSetup => 'Looking for an existing account…';

	/// en: 'Choose your key'
	String get pomKeyChoiceTitle => 'Choose your key';

	/// en: 'This key is your Nostr identity. It is split across the operator servers so it can be recovered.'
	String get pomKeyChoiceDesc => 'This key is your Nostr identity. It is split across the operator servers so it can be recovered.';

	/// en: 'Generate a new key'
	String get pomKeyGenerate => 'Generate a new key';

	/// en: 'Recommended. Creates a brand new identity.'
	String get pomKeyGenerateDesc => 'Recommended. Creates a brand new identity.';

	/// en: 'Use my own key'
	String get pomKeyOwn => 'Use my own key';

	/// en: 'Import an existing nsec or hex private key.'
	String get pomKeyOwnDesc => 'Import an existing nsec or hex private key.';

	/// en: 'nsec1… or 64-character hex'
	String get pomKeyOwnHint => 'nsec1… or 64-character hex';

	/// en: 'Not a valid nsec or hex private key'
	String get pomKeyInvalid => 'Not a valid nsec or hex private key';

	/// en: 'This key already has a Nostr identity. Shards of it will be stored with {{count}} operator servers.'
	String pomKeyExistingWarning({required Object count}) => 'This key already has a Nostr identity. Shards of it will be stored with ${count} operator servers.';

	/// en: 'Continue'
	String get pomContinue => 'Continue';

	/// en: 'Export to file'
	String get pomExportKey => 'Export to file';

	/// en: 'Could not export the key'
	String get pomExportError => 'Could not export the key';

	/// en: 'Advanced options'
	String get pomAdvancedOptions => 'Advanced options';

	/// en: 'Operators'
	String get pomOperatorsTitle => 'Operators';

	/// en: 'Your key is split across these servers. None of them can use it alone, and you can recover it from any few of them.'
	String get pomOperatorsDesc => 'Your key is split across these servers. None of them can use it alone, and you can recover it from any few of them.';

	/// en: 'Add operator URL'
	String get pomOperatorAddHint => 'Add operator URL';

	/// en: 'Add'
	String get pomOperatorAdd => 'Add';

	/// en: 'Recommended'
	String get pomOperatorRecommended => 'Recommended';

	/// en: 'Enter a valid https:// address'
	String get pomOperatorInvalid => 'Enter a valid https:// address';

	/// en: 'That operator is already in the list'
	String get pomOperatorDuplicate => 'That operator is already in the list';

	/// en: 'Signing threshold'
	String get pomThresholdTitle => 'Signing threshold';

	/// en: 'of {{total}} operators must agree to sign'
	String pomThresholdDesc({required Object total}) => 'of ${total} operators must agree to sign';

	/// en: 'Preparing key'
	String get pomStepPreparingKey => 'Preparing key';

	/// en: 'Splitting secret'
	String get pomStepSplittingSecret => 'Splitting secret';

	/// en: 'Registering with {{host}}'
	String pomStepRegisteringCentral({required Object host}) => 'Registering with ${host}';

	/// en: 'Registering with {{host}}'
	String pomStepRegisteringOperator({required Object host}) => 'Registering with ${host}';

	/// en: 'Publishing setup'
	String get pomStepPublishingSetup => 'Publishing setup';

	/// en: 'Confirming account'
	String get pomStepConfirmingAccount => 'Confirming account';

	/// en: 'Signing you in'
	String get pomStepSigningIn => 'Signing you in';

	/// en: 'Looking for your account'
	String get pomStepFindingAccount => 'Looking for your account';

	/// en: 'Setting up your account'
	String get pomSettingUpTitle => 'Setting up your account';

	/// en: 'Hang on there'
	String get pomSigningInTitle => 'Hang on there';

	/// en: 'Something went wrong'
	String get pomSetupFailedTitle => 'Something went wrong';

	/// en: 'Welcome back'
	String get pomWelcomeBack => 'Welcome back';

	/// en: 'Manage Google sign-in'
	String get googleManageTitle => 'Manage Google sign-in';

	/// en: 'Recover your private key or unlink your account.'
	String get googleManageDesc => 'Recover your private key or unlink your account.';

	/// en: 'Recover'
	String get googleManageRecover => 'Recover';

	/// en: 'Reconstruct your private key from the shards held by operators.'
	String get googleManageRecoverDesc => 'Reconstruct your private key from the shards held by operators.';

	/// en: 'Unlink'
	String get googleManageUnlink => 'Unlink';

	/// en: 'Remove this account from the central. Sign back in with your private key.'
	String get googleManageUnlinkDesc => 'Remove this account from the central. Sign back in with your private key.';

	/// en: 'Restore purchases'
	String get pricing_restore_purchases => 'Restore purchases';

	/// en: 'Manage subscription'
	String get pricing_manage_on_store => 'Manage subscription';

	/// en: 'You have an active subscription managed at yakihonne.com. Visit there to change or cancel your plan.'
	String get pricing_web_managed => 'You have an active subscription managed at yakihonne.com. Visit there to change or cancel your plan.';

	/// en: 'Your subscription is active.'
	String get sub_managed_via_web => 'Your subscription is active.';

	/// en: '🛍️ Store'
	String get pricing_toggle_store => '🛍️ Store';

	/// en: '🏆 Points'
	String get pricing_toggle_points => '🏆 Points';

	/// en: 'pts / month'
	String get pricing_points_period => 'pts / month';

	/// en: '{{points}} points'
	String pricing_points_cost({required Object points}) => '${points} points';

	/// en: 'Redeem with Points'
	String get pricing_redeem_with_points => 'Redeem with Points';

	/// en: 'Not enough points'
	String get pricing_points_not_eligible => 'Not enough points';

	/// en: 'Subscription activated with points'
	String get pricing_points_success => 'Subscription activated with points';

	/// en: 'Points'
	String get settings_payment_method_points => 'Points';

	/// en: 'Pay with Points'
	String get points_pay_with_points => 'Pay with Points';

	/// en: 'Note published with points'
	String get points_publish_success => 'Note published with points';

	/// en: 'Insufficient points'
	String get points_insufficient => 'Insufficient points';

	/// en: 'Your available points are not enough to create a redeem code'
	String get points_insufficient_code => 'Your available points are not enough to create a redeem code';

	/// en: 'Log in to your Yaki Chest to create a redeem code'
	String get points_request_login => 'Log in to your Yaki Chest to create a redeem code';

	/// en: 'You've reached the limit for creating redeem codes right now'
	String get points_request_limit => 'You\'ve reached the limit for creating redeem codes right now';

	/// en: 'Redeem Codes'
	String get points_redeem_codes => 'Redeem Codes';

	/// en: 'Request Code'
	String get points_request_code => 'Request Code';

	/// en: 'No codes yet'
	String get points_no_codes => 'No codes yet';

	/// en: 'Redeemed'
	String get points_code_redeemed => 'Redeemed';

	/// en: 'Pending'
	String get points_code_pending => 'Pending';

	/// en: 'Use'
	String get points_code_use => 'Use';

	/// en: 'Copy'
	String get points_code_copy => 'Copy';

	/// en: 'unused'
	String get points_code_unused => 'unused';

	/// en: 'redeemed'
	String get points_code_used => 'redeemed';

	/// en: 'Enter lightning address to receive sats'
	String get points_enter_lightning => 'Enter lightning address to receive sats';

	/// en: 'Sats sent successfully'
	String get points_redeem_success => 'Sats sent successfully';

	/// en: 'Code requested'
	String get points_request_success => 'Code requested';

	/// en: 'Receive Sats'
	String get points_redeem_action => 'Receive Sats';

	/// en: 'Promoted'
	String get points_ad_label => 'Promoted';

	/// en: 'Failed to redeem code'
	String get points_redeem_error => 'Failed to redeem code';

	/// en: 'Failed to request code'
	String get points_request_error => 'Failed to request code';

	/// en: 'Skip'
	String get skip => 'Skip';

	/// en: 'Your identity, settings and connected accounts live here.'
	String get tourProfile => 'Your identity, settings and connected accounts live here.';

	/// en: 'Feed'
	String get tourFeedTitle => 'Feed';

	/// en: 'Switch between your sources and customize what you see.'
	String get tourFeed => 'Switch between your sources and customize what you see.';

	/// en: 'Find notes, profiles and topics instantly.'
	String get tourSearch => 'Find notes, profiles and topics instantly.';

	/// en: 'Your main feed — notes and updates from people you follow.'
	String get tourHome => 'Your main feed — notes and updates from people you follow.';

	/// en: 'Browse videos and media shared across the network.'
	String get tourMedia => 'Browse videos and media shared across the network.';

	/// en: 'Create'
	String get tourCreateTitle => 'Create';

	/// en: 'Post a note, write an article, share media or build a widget.'
	String get tourCreate => 'Post a note, write an article, share media or build a widget.';

	/// en: 'Send and receive sats, and track your balance.'
	String get tourWallet => 'Send and receive sats, and track your balance.';

	/// en: 'Messages'
	String get tourMessagesTitle => 'Messages';

	/// en: 'Chat privately with anyone on Nostr.'
	String get tourMessages => 'Chat privately with anyone on Nostr.';

	/// en: 'Stay up to date with replies, zaps and mentions.'
	String get tourNotifications => 'Stay up to date with replies, zaps and mentions.';

	/// en: 'New in YakiHonne'
	String get newInYakihonne => 'New in YakiHonne';

	/// en: 'Fluid mode'
	String get fluidModeTitle => 'Fluid mode';

	/// en: 'A new translucent look with bars that get out of the way as you scroll.'
	String get fluidModeDesc => 'A new translucent look with bars that get out of the way as you scroll.';

	/// en: 'AI tools & Premium'
	String get aiToolsTitle => 'AI tools & Premium';

	/// en: 'Ask AI, Second Reader and Energy Mapper for your writing — plus creator subscriptions.'
	String get aiToolsDesc => 'Ask AI, Second Reader and Energy Mapper for your writing — plus creator subscriptions.';

	/// en: 'Redesigned navigation'
	String get redesignedNavTitle => 'Redesigned navigation';

	/// en: 'A faster bottom bar with create always within reach.'
	String get redesignedNavDesc => 'A faster bottom bar with create always within reach.';

	/// en: 'Take the tour'
	String get takeTheTour => 'Take the tour';

	/// en: 'Maybe later'
	String get maybeLater => 'Maybe later';

	/// en: 'Done'
	String get tourDone => 'Done';

	/// en: 'Register'
	String get register => 'Register';

	/// en: 'Registration closed'
	String get registrationClosed => 'Registration closed';

	/// en: '{{number}} registered'
	String nRegistered({required Object number}) => '${number} registered';

	/// en: 'You're registered'
	String get youAreRegistered => 'You\'re registered';

	/// en: 'You're all set. See you at the workshop!'
	String get youAreRegisteredDesc => 'You\'re all set. See you at the workshop!';

	/// en: 'Open workshop link'
	String get openWorkshopLink => 'Open workshop link';

	/// en: 'Unable to load this workshop'
	String get errorLoadingWorkshop => 'Unable to load this workshop';

	/// en: 'Registration failed, please try again'
	String get errorRegisteringWorkshop => 'Registration failed, please try again';

	/// en: 'Creators subscriptions'
	String get creatorsSubscriptions => 'Creators subscriptions';

	/// en: 'Manage the paid subscriptions supporting your favorite creators, and review every invoice in one place.'
	String get creatorsSubscriptionsDesc => 'Manage the paid subscriptions supporting your favorite creators, and review every invoice in one place.';

	/// en: 'Subscribed creators'
	String get subscribedCreators => 'Subscribed creators';

	/// en: 'Paid invoices'
	String get paidInvoices => 'Paid invoices';

	/// en: 'paid to'
	String get paidTo => 'paid to';

	/// en: 'Manage billing'
	String get manageBilling => 'Manage billing';

	/// en: 'Ends {{date}}'
	String endsOn({required Object date}) => 'Ends ${date}';

	/// en: 'Payment method'
	String get paymentMethod => 'Payment method';

	/// en: 'Subscription'
	String get subscriptionDate => 'Subscription';

	/// en: 'Failed'
	String get failed => 'Failed';

	/// en: 'Could not open the billing portal'
	String get creatorBillingPortalError => 'Could not open the billing portal';

	/// en: 'Canceled'
	String get canceled => 'Canceled';

	/// en: 'Past due'
	String get pastDue => 'Past due';

	/// en: 'Unpaid'
	String get unpaid => 'Unpaid';

	/// en: 'Incomplete'
	String get incomplete => 'Incomplete';

	/// en: 'Potential spam filter'
	String get spamFilter => 'Potential spam filter';

	/// en: 'Collapse replies from authors that look like spam. You can always expand them.'
	String get spamFilterDesc => 'Collapse replies from authors that look like spam. You can always expand them.';

	/// en: 'See {{count}} potential spams'
	String seePotentialSpams({required Object count}) => 'See ${count} potential spams';

	/// en: 'Show potentially spam replies'
	String get showSpamReplies => 'Show potentially spam replies';

	/// en: 'Hide potentially spam replies'
	String get hideSpamReplies => 'Hide potentially spam replies';

	/// en: 'Mark as spam'
	String get markAsSpam => 'Mark as spam';

	/// en: 'Not spam'
	String get notSpam => 'Not spam';

	/// en: 'Add a zap goal'
	String get addZapGoal => 'Add a zap goal';

	/// en: 'Zap goal'
	String get zapGoalLabel => 'Zap goal';

	/// en: 'Set a target in sats and let people fund it with zaps.'
	String get zapGoalHelp => 'Set a target in sats and let people fund it with zaps.';

	/// en: 'Goal amount'
	String get zapGoalAmount => 'Goal amount';

	/// en: 'What is this goal for?'
	String get zapGoalDescription => 'What is this goal for?';

	/// en: 'Add an end date (optional)'
	String get zapGoalEndDate => 'Add an end date (optional)';

	/// en: 'Upgrade to Basic or Premium to set a goal above 1,000,000 sats.'
	String get zapGoalUpgrade => 'Upgrade to Basic or Premium to set a goal above 1,000,000 sats.';

	/// en: 'Add a Lightning address that supports Nostr zaps to create a goal.'
	String get zapGoalWalletRequired => 'Add a Lightning address that supports Nostr zaps to create a goal.';

	/// en: 'Enter a positive amount, a description, and a future end date if needed.'
	String get invalidZapGoal => 'Enter a positive amount, a description, and a future end date if needed.';

	/// en: 'Replace'
	String get replaceZapGoal => 'Replace';

	/// en: 'Keep goal'
	String get keepZapGoal => 'Keep goal';

	/// en: 'This goal will be removed when you publish. The sats you already received stay in your wallet.'
	String get zapGoalWillRemove => 'This goal will be removed when you publish. The sats you already received stay in your wallet.';

	/// en: 'The new goal will replace this one when you publish.'
	String get zapGoalWillReplace => 'The new goal will replace this one when you publish.';

	/// en: 'Goal reached'
	String get zapGoalReached => 'Goal reached';

	/// en: 'Progress can’t be verified'
	String get zapGoalUnverified => 'Progress can’t be verified';

	/// en: 'Ends on {{date}}'
	String zapGoalEnds({required Object date}) => 'Ends on ${date}';

	/// en: '{{received}} of {{target}} sats'
	String zapGoalTally({required Object received, required Object target}) => '${received} of ${target} sats';

	/// en: 'Contribute'
	String get contributeZapGoal => 'Contribute';

	/// en: 'Custom emojis'
	String get customEmojis => 'Custom emojis';

	/// en: 'Emoji packs you can react and write with.'
	String get customEmojisDescription => 'Emoji packs you can react and write with.';

	/// en: 'Emojis'
	String get standardEmojis => 'Emojis';

	/// en: 'Single emojis'
	String get emojiSingles => 'Single emojis';

	/// en: 'My packs'
	String get myEmojiPacks => 'My packs';

	/// en: 'New'
	String get newEmojiPacks => 'New';

	/// en: 'Create a pack'
	String get createEmojiPack => 'Create a pack';

	/// en: 'Edit emoji pack'
	String get editEmojiPack => 'Edit emoji pack';

	/// en: 'Delete emoji pack?'
	String get deleteEmojiPack => 'Delete emoji pack?';

	/// en: 'This sends a deletion request. Relays may keep the pack and people who saved it may still see it.'
	String get deleteEmojiPackNotice => 'This sends a deletion request. Relays may keep the pack and people who saved it may still see it.';

	/// en: 'Search emoji packs'
	String get searchEmojiPacks => 'Search emoji packs';

	/// en: 'Search covers packs used by people you follow, the packs shown here and the nostr.wine relay.'
	String get emojiPackSearchScope => 'Search covers packs used by people you follow, the packs shown here and the nostr.wine relay.';

	/// en: 'Emojis: {{count}}'
	String emojiPackCount({required Object count}) => 'Emojis: ${count}';

	/// en: 'People you follow: {{count}}'
	String emojiPackFollowingCount({required Object count}) => 'People you follow: ${count}';

	/// en: 'Follow people to see the emoji packs they use.'
	String get noEmojiPackFollows => 'Follow people to see the emoji packs they use.';

	/// en: 'No emoji packs found.'
	String get noEmojiPacksFound => 'No emoji packs found.';

	/// en: 'No matching emojis.'
	String get noEmojiSearchResults => 'No matching emojis.';

	/// en: 'Pack name'
	String get emojiPackName => 'Pack name';

	/// en: 'Add images'
	String get emojiPackAddImages => 'Add images';

	/// en: 'Shortcode'
	String get emojiShortcode => 'Shortcode';

	/// en: 'A pack can contain up to 200 emojis.'
	String get emojiPackTooManyImages => 'A pack can contain up to 200 emojis.';

	/// en: 'Enter a pack name and add at least one image. Use unique shortcodes with letters, numbers, hyphens or underscores.'
	String get emojiPackValidation => 'Enter a pack name and add at least one image. Use unique shortcodes with letters, numbers, hyphens or underscores.';

	/// en: 'An image could not be prepared or uploaded. Each image must be 2 MB or smaller.'
	String get emojiPackImageError => 'An image could not be prepared or uploaded. Each image must be 2 MB or smaller.';

	/// en: 'We couldn't load your emoji list, please try again.'
	String get emojiListUnavailable => 'We couldn\'t load your emoji list, please try again.';

	/// en: 'No custom emojis yet'
	String get noCustomEmojis => 'No custom emojis yet';

	/// en: 'Manage emoji packs'
	String get manageEmojiPacks => 'Manage emoji packs';

	/// en: 'Emoji pack address'
	String get emojiPackAddress => 'Emoji pack address';

	/// en: 'Add emoji pack'
	String get addEmojiPack => 'Add emoji pack';

	/// en: 'Remove emoji pack'
	String get removeEmojiPack => 'Remove emoji pack';

	/// en: 'Enter a valid Nostr emoji pack address.'
	String get invalidEmojiPack => 'Enter a valid Nostr emoji pack address.';

	/// en: 'Status'
	String get profileStatusLabel => 'Status';

	/// en: 'Set status'
	String get setProfileStatus => 'Set status';

	/// en: 'Edit status'
	String get editProfileStatus => 'Edit status';

	/// en: 'Clear status'
	String get clearProfileStatus => 'Clear status';

	/// en: 'Enter a status of up to 100 characters and an HTTP or HTTPS link if needed.'
	String get invalidProfileStatus => 'Enter a status of up to 100 characters and an HTTP or HTTPS link if needed.';

	/// en: 'Link (optional)'
	String get statusLink => 'Link (optional)';

	/// en: 'Add a link'
	String get statusAddLink => 'Add a link';

	/// en: 'Clear after'
	String get statusClearAfter => 'Clear after';

	/// en: 'Never'
	String get statusNever => 'Never';

	/// en: '1 hour'
	String get statusOneHour => '1 hour';

	/// en: '4 hours'
	String get statusFourHours => '4 hours';

	/// en: '1 day'
	String get statusOneDay => '1 day';

	/// en: '1 week'
	String get statusOneWeek => '1 week';

	/// en: 'Keep current expiry'
	String get statusKeepExpiry => 'Keep current expiry';

	/// en: 'Communities'
	String get cmTitle => 'Communities';

	/// en: 'Group chat'
	String get cmGroupChat => 'Group chat';

	/// en: 'Your tools'
	String get cmYourTools => 'Your tools';

	/// en: 'Get YakiHonne'
	String get cmGetYakiHonne => 'Get YakiHonne';

	/// en: 'Packs and relay orbits'
	String get cmPacksAndOrbits => 'Packs and relay orbits';

	/// en: 'Group chats with people who share your interests. A dot means there are new messages.'
	String get cmTour => 'Group chats with people who share your interests. A dot means there are new messages.';

	/// en: 'Group chats, threads and events with people who share your interests.'
	String get cmNewDesc => 'Group chats, threads and events with people who share your interests.';

	/// en: 'How community relays work'
	String get cmSetHowTitle => 'How community relays work';

	/// en: 'Every community lives on one relay. The relay keeps its messages and decides who can read and post.'
	String get cmSetHowHome => 'Every community lives on one relay. The relay keeps its messages and decides who can read and post.';

	/// en: 'When you join a community, its relay is added for you. Leave all its communities and it goes away.'
	String get cmSetHowJoin => 'When you join a community, its relay is added for you. Leave all its communities and it goes away.';

	/// en: 'Add a relay below to browse its communities in Discover, even before you join any of them.'
	String get cmSetHowBrowse => 'Add a relay below to browse its communities in Discover, even before you join any of them.';

	/// en: 'Where new communities are created'
	String get cmSetCreateTitle => 'Where new communities are created';

	/// en: 'New communities go to this relay if you can create there. You can still pick another one each time.'
	String get cmSetCreateDesc => 'New communities go to this relay if you can create there. You can still pick another one each time.';

	/// en: 'Find communities on more relays'
	String get cmSetFindTitle => 'Find communities on more relays';

	/// en: 'Discover also shows communities from these relays. Adding a relay never joins you to anything.'
	String get cmSetFindDesc => 'Discover also shows communities from these relays. Adding a relay never joins you to anything.';

	/// en: 'Relay address'
	String get cmSetRelayHint => 'Relay address';

	/// en: 'No communities to show yet'
	String get cmSetRelayNoNames => 'No communities to show yet';

	/// en: 'Relay added'
	String get cmSetRelayAdded => 'Relay added';

	/// en: 'Relay removed'
	String get cmSetRelayRemoved => 'Relay removed';

	/// en: 'You already have this relay'
	String get cmSetRelayKnown => 'You already have this relay';

	/// en: 'This isn't a relay address'
	String get cmSetRelayBad => 'This isn\'t a relay address';

	/// en: 'Your list couldn't be saved. Please try again.'
	String get cmSetRelayNotSaved => 'Your list couldn\'t be saved. Please try again.';

	/// en: 'Notifications from communities'
	String get cmSetNotifTitle => 'Notifications from communities';

	/// en: 'Shown in your notifications, like replies to your notes. Muted communities stay silent.'
	String get cmSetNotifDesc => 'Shown in your notifications, like replies to your notes. Muted communities stay silent.';

	/// en: 'Every new message'
	String get cmSetNotifEvery => 'Every new message';

	/// en: 'Can be a lot in busy communities'
	String get cmSetNotifEveryDesc => 'Can be a lot in busy communities';

	/// en: 'Only mentions and replies to me'
	String get cmSetNotifMentions => 'Only mentions and replies to me';

	/// en: 'Off'
	String get cmSetNotifOff => 'Off';

	/// en: 'You'll still see a dot on communities with new messages'
	String get cmSetNotifOffDesc => 'You\'ll still see a dot on communities with new messages';

	/// en: 'Relays of communities you're in'
	String get cmSetOwnTitle => 'Relays of communities you\'re in';

	/// en: 'Added automatically. To remove one, leave the communities that live on it.'
	String get cmSetOwnDesc => 'Added automatically. To remove one, leave the communities that live on it.';

	/// en: 'Sign in automatically'
	String get cmSetSignIn => 'Sign in automatically';

	/// en: 'Private communities here open without asking you first.'
	String get cmSetSignInDesc => 'Private communities here open without asking you first.';

	/// en: '{{name}} replied to you in {{community}}'
	String cmSetReplied({required Object name, required Object community}) => '${name} replied to you in ${community}';

	/// en: '{{name}} mentioned you in {{community}}'
	String cmSetMentioned({required Object name, required Object community}) => '${name} mentioned you in ${community}';

	/// en: '{{name}} wrote in {{community}}'
	String cmSetWrote({required Object name, required Object community}) => '${name} wrote in ${community}';

	/// en: 'Your communities'
	String get cmYours => 'Your communities';

	/// en: 'Discover'
	String get cmDiscover => 'Discover';

	/// en: 'Paste a community link'
	String get cmPasteLink => 'Paste a community link';

	/// en: 'This isn't a community link'
	String get cmBadLink => 'This isn\'t a community link';

	/// en: 'From people you follow'
	String get cmFromFollows => 'From people you follow';

	/// en: 'Newest'
	String get cmNewest => 'Newest';

	/// en: 'Public'
	String get cmPublic => 'Public';

	/// en: 'Invite only'
	String get cmInviteOnly => 'Invite only';

	/// en: '{{number}} you follow'
	String cmYouFollow({required Object number}) => '${number} you follow';

	/// en: '{{number}} members'
	String cmMembersCount({required Object number}) => '${number} members';

	/// en: '1 member'
	String get cmOneMember => '1 member';

	/// en: 'Members'
	String get cmMembers => 'Members';

	/// en: 'Admins'
	String get cmAdmins => 'Admins';

	/// en: 'Show all'
	String get cmShowAll => 'Show all';

	/// en: 'Join'
	String get cmJoin => 'Join';

	/// en: 'You're not in a community yet'
	String get cmEmptyTitle => 'You\'re not in a community yet';

	/// en: 'Find one in Discover, or paste a link someone sent you.'
	String get cmEmptyDesc => 'Find one in Discover, or paste a link someone sent you.';

	/// en: 'Find communities'
	String get cmFind => 'Find communities';

	/// en: 'No communities found'
	String get cmNothingFound => 'No communities found';

	/// en: 'Your communities couldn't be loaded'
	String get cmNotLoaded => 'Your communities couldn\'t be loaded';

	/// en: 'The relay isn't answering'
	String get cmRelayOffline => 'The relay isn\'t answering';

	/// en: 'This community wasn't found'
	String get cmNotFound => 'This community wasn\'t found';

	/// en: 'Log in to see your communities and to join new ones.'
	String get cmLoginDesc => 'Log in to see your communities and to join new ones.';

	/// en: 'No messages yet'
	String get cmNoMessages => 'No messages yet';

	/// en: 'New messages'
	String get cmNewMessages => 'New messages';

	/// en: 'Today'
	String get cmToday => 'Today';

	/// en: 'Yesterday'
	String get cmYesterday => 'Yesterday';

	/// en: 'Pinned {{index}} of {{total}}'
	String cmPinnedOf({required Object index, required Object total}) => 'Pinned ${index} of ${total}';

	/// en: 'Replying to {{name}}'
	String cmReplyingTo({required Object name}) => 'Replying to ${name}';

	/// en: 'Chat'
	String get cmChat => 'Chat';

	/// en: 'Threads'
	String get cmThreads => 'Threads';

	/// en: 'Thread'
	String get cmThread => 'Thread';

	/// en: 'New thread'
	String get cmNewThread => 'New thread';

	/// en: 'Title'
	String get cmThreadTitle => 'Title';

	/// en: 'What do you want to talk about?'
	String get cmThreadText => 'What do you want to talk about?';

	/// en: 'Reply to the thread'
	String get cmReplyToThread => 'Reply to the thread';

	/// en: '{{number}} replies'
	String cmRepliesCount({required Object number}) => '${number} replies';

	/// en: '1 reply'
	String get cmOneReply => '1 reply';

	/// en: 'No threads yet'
	String get cmNoThreads => 'No threads yet';

	/// en: 'Post'
	String get cmPost => 'Post';

	/// en: 'You're reading as a visitor.'
	String get cmVisitor => 'You\'re reading as a visitor.';

	/// en: 'Joining needs an invite code.'
	String get cmNeedsInvite => 'Joining needs an invite code.';

	/// en: 'Invite code'
	String get cmInviteCode => 'Invite code';

	/// en: 'Only members can read this community'
	String get cmOnlyMembers => 'Only members can read this community';

	/// en: 'Subscribers'
	String get cmSubType => 'Subscribers';

	/// en: 'Only your paying subscribers can read and post. They join with their subscription.'
	String get cmSubTypeDesc => 'Only your paying subscribers can read and post. They join with their subscription.';

	/// en: 'You need subscription plans first. Create them in YakiPro.'
	String get cmSubNeedsPlans => 'You need subscription plans first. Create them in YakiPro.';

	/// en: 'Your plans couldn't be loaded. Tap to try again.'
	String get cmSubPlansNotLoaded => 'Your plans couldn\'t be loaded. Tap to try again.';

	/// en: 'Doesn't work with subscriptions'
	String get cmSubRelayNo => 'Doesn\'t work with subscriptions';

	/// en: 'Your community is made, but it isn't in your plans yet. Tap Create community to finish.'
	String get cmSubPlansNotUpdated => 'Your community is made, but it isn\'t in your plans yet. Tap Create community to finish.';

	/// en: 'Subscribers only'
	String get cmSubOnly => 'Subscribers only';

	/// en: 'This chat is for {{name}}'s subscribers'
	String cmSubLockedTitle({required Object name}) => 'This chat is for ${name}\'s subscribers';

	/// en: 'One subscription gives you all of {{name}}'s subscriber communities and premium posts. You can join right after paying.'
	String cmSubLockedDesc({required Object name}) => 'One subscription gives you all of ${name}\'s subscriber communities and premium posts. You can join right after paying.';

	/// en: 'No subscription plans available for this creator'
	String get cmSubNoPrices => 'No subscription plans available for this creator';

	/// en: 'Already subscribed? Connect to YakiHonne to join.'
	String get cmSubConnectHint => 'Already subscribed? Connect to YakiHonne to join.';

	/// en: 'You're subscribed to {{name}}'
	String cmSubActiveTitle({required Object name}) => 'You\'re subscribed to ${name}';

	/// en: 'Your subscription includes this community. Join to start reading and posting.'
	String get cmSubActiveDesc => 'Your subscription includes this community. Join to start reading and posting.';

	/// en: 'Join {{name}}'
	String cmSubJoin({required Object name}) => 'Join ${name}';

	/// en: 'Joining {{name}}'
	String cmSubJoining({required Object name}) => 'Joining ${name}';

	/// en: 'Checking your subscription'
	String get cmSubStepSubscription => 'Checking your subscription';

	/// en: 'Getting your invite'
	String get cmSubStepInvite => 'Getting your invite';

	/// en: 'Joining the community'
	String get cmSubStepJoin => 'Joining the community';

	/// en: 'You're on the list'
	String get cmSubWaitingTitle => 'You\'re on the list';

	/// en: 'Your subscription is confirmed, but there are no invites ready right now. You'll be added the next time {{name}} syncs in YakiPro.'
	String cmSubWaitingDesc({required Object name}) => 'Your subscription is confirmed, but there are no invites ready right now. You\'ll be added the next time ${name} syncs in YakiPro.';

	/// en: 'Your subscription to {{name}} ended. Renew to stay in this community.'
	String cmSubEnded({required Object name}) => 'Your subscription to ${name} ended. Renew to stay in this community.';

	/// en: 'Your subscription to {{name}} ended on {{date}}. Renew to stay in this community.'
	String cmSubEndedOn({required Object name, required Object date}) => 'Your subscription to ${name} ended on ${date}. Renew to stay in this community.';

	/// en: 'Renew'
	String get cmSubRenew => 'Renew';

	/// en: 'Included with your subscription'
	String get cmSubIncluded => 'Included with your subscription';

	/// en: 'Premium notes, articles and media'
	String get cmSubIncludedPosts => 'Premium notes, articles and media';

	/// en: 'Community'
	String get cmSubCommunity => 'Community';

	/// en: 'Checking your payment'
	String get cmSubCheckingPayment => 'Checking your payment';

	/// en: 'Your subscription isn't active yet. Try again in a moment.'
	String get cmSubNotActive => 'Your subscription isn\'t active yet. Try again in a moment.';

	/// en: 'Continue'
	String get cmSubContinue => 'Continue';

	/// en: 'Sign in to {{relay}}?'
	String cmSignInTitle({required Object relay}) => 'Sign in to ${relay}?';

	/// en: 'A private community on this relay needs you to sign in. You turned off automatic sign-in for this relay.'
	String get cmSignInDesc => 'A private community on this relay needs you to sign in. You turned off automatic sign-in for this relay.';

	/// en: 'Not now'
	String get cmNotNow => 'Not now';

	/// en: 'You're in!'
	String get cmJoined => 'You\'re in!';

	/// en: 'You're in! Your list will be saved when your relays answer.'
	String get cmJoinedNotSaved => 'You\'re in! Your list will be saved when your relays answer.';

	/// en: 'This invite doesn't work. A code can only be used once.'
	String get cmBadInvite => 'This invite doesn\'t work. A code can only be used once.';

	/// en: 'An admin removed you. Only an admin can add you back.'
	String get cmRemoved => 'An admin removed you. Only an admin can add you back.';

	/// en: 'The relay didn't answer. Please try again.'
	String get cmNoAnswer => 'The relay didn\'t answer. Please try again.';

	/// en: 'The relay refused this.'
	String get cmRefused => 'The relay refused this.';

	/// en: 'Sign in to this relay first'
	String get cmSignInNeeded => 'Sign in to this relay first';

	/// en: 'Leave'
	String get cmLeave => 'Leave';

	/// en: 'Leave {{name}}?'
	String cmLeaveTitle({required Object name}) => 'Leave ${name}?';

	/// en: 'You can join again later if the community is public. Otherwise you'll need a new invite.'
	String get cmLeaveDesc => 'You can join again later if the community is public. Otherwise you\'ll need a new invite.';

	/// en: 'You left {{name}}'
	String cmLeft({required Object name}) => 'You left ${name}';

	/// en: 'You left. Your list will be saved when your relays answer.'
	String get cmLeftNotSaved => 'You left. Your list will be saved when your relays answer.';

	/// en: 'Remove from my list'
	String get cmRemoveFromList => 'Remove from my list';

	/// en: 'The relay didn't answer. You can take the community off your list, but the relay may still count you as a member.'
	String get cmRemoveFromListDesc => 'The relay didn\'t answer. You can take the community off your list, but the relay may still count you as a member.';

	/// en: 'Copy link'
	String get cmCopyLink => 'Copy link';

	/// en: 'Link copied'
	String get cmLinkCopied => 'Link copied';

	/// en: 'Mute'
	String get cmMuteTitle => 'Mute';

	/// en: 'No notifications and no dot'
	String get cmMuteDesc => 'No notifications and no dot';

	/// en: 'Admin'
	String get cmAdmin => 'Admin';

	/// en: 'Moderator'
	String get cmModerator => 'Moderator';

	/// en: 'Delete this message?'
	String get cmDeleteTitle => 'Delete this message?';

	/// en: 'It disappears for everyone in the community.'
	String get cmDeleteDesc => 'It disappears for everyone in the community.';

	/// en: 'Message not available'
	String get cmMessageGone => 'Message not available';

	/// en: 'Not sent'
	String get cmNotSent => 'Not sent';

	/// en: 'Discard'
	String get cmDiscard => 'Discard';

	/// en: 'Poll'
	String get cmPoll => 'Poll';

	/// en: 'Add to chat'
	String get cmPstAdd => 'Add to chat';

	/// en: 'Photo or video'
	String get cmPstMedia => 'Photo or video';

	/// en: 'New poll'
	String get cmPstNewPoll => 'New poll';

	/// en: 'Question'
	String get cmPstQuestion => 'Question';

	/// en: 'Option {{number}}'
	String cmPstOption({required Object number}) => 'Option ${number}';

	/// en: 'Add option'
	String get cmPstAddOption => 'Add option';

	/// en: 'Allow multiple answers'
	String get cmPstMultiple => 'Allow multiple answers';

	/// en: 'Ends in'
	String get cmPstEndsIn => 'Ends in';

	/// en: '1 day'
	String get cmPstOneDay => '1 day';

	/// en: '{{number}} days'
	String cmPstDays({required Object number}) => '${number} days';

	/// en: 'No end date'
	String get cmPstNoEnd => 'No end date';

	/// en: 'Post poll'
	String get cmPstPostPoll => 'Post poll';

	/// en: 'Vote'
	String get cmPstVote => 'Vote';

	/// en: 'Ends {{date}}'
	String cmPstEnds({required Object date}) => 'Ends ${date}';

	/// en: 'Ended'
	String get cmPstEnded => 'Ended';

	/// en: 'New event'
	String get cmPstNewEvent => 'New event';

	/// en: 'Location (optional)'
	String get cmPstLocation => 'Location (optional)';

	/// en: 'Details (optional)'
	String get cmPstDetails => 'Details (optional)';

	/// en: 'Members can answer Going, Maybe or Can't go. The event also shows in the Events tab.'
	String get cmPstEventHint => 'Members can answer Going, Maybe or Can\'t go. The event also shows in the Events tab.';

	/// en: 'Choose a time in the future.'
	String get cmPstPickFuture => 'Choose a time in the future.';

	/// en: 'Post event'
	String get cmPstPostEvent => 'Post event';

	/// en: 'Upcoming'
	String get cmPstUpcoming => 'Upcoming';

	/// en: 'Past'
	String get cmPstPast => 'Past';

	/// en: 'No events yet'
	String get cmPstNoEvents => 'No events yet';

	/// en: 'All day'
	String get cmPstAllDay => 'All day';

	/// en: 'Going'
	String get cmPstGoing => 'Going';

	/// en: 'Maybe'
	String get cmPstMaybe => 'Maybe';

	/// en: 'Can't go'
	String get cmPstCantGo => 'Can\'t go';

	/// en: '{{number}} going'
	String cmPstGoingCount({required Object number}) => '${number} going';

	/// en: 'New zap goal'
	String get cmPstNewGoal => 'New zap goal';

	/// en: 'Pin above the chat'
	String get cmPstPinGoal => 'Pin above the chat';

	/// en: 'A community can run several goals at once. Zaps are counted from public relays, because the community relay doesn't accept zap receipts.'
	String get cmPstGoalHint => 'A community can run several goals at once. Zaps are counted from public relays, because the community relay doesn\'t accept zap receipts.';

	/// en: 'Create goal'
	String get cmPstCreateGoal => 'Create goal';

	/// en: 'The goal was created, but it couldn't be pinned.'
	String get cmPstPinFailed => 'The goal was created, but it couldn\'t be pinned.';

	/// en: 'Event'
	String get cmEvent => 'Event';

	/// en: 'Zap goal'
	String get cmZapGoal => 'Zap goal';

	/// en: 'That didn't work. Please try again.'
	String get cmActionFailed => 'That didn\'t work. Please try again.';

	/// en: 'This community doesn't accept this kind of post.'
	String get cmNoPosting => 'This community doesn\'t accept this kind of post.';

	/// en: 'You: {{text}}'
	String cmYouPrefix({required Object text}) => 'You: ${text}';

	/// en: 'Widget'
	String get cmWidget => 'Widget';

	/// en: 'Delete this thread?'
	String get cmDeleteThreadTitle => 'Delete this thread?';

	/// en: 'The relay refused, so you're still a member until an admin removes you. You can take it off your list.'
	String get cmLeaveRefusedDesc => 'The relay refused, so you\'re still a member until an admin removes you. You can take it off your list.';

	/// en: 'Create'
	String get cmCreate => 'Create';

	/// en: 'Create a community'
	String get cmCreateTitle => 'Create a community';

	/// en: 'Step {{index}} of {{total}}: basics'
	String cmStepBasics({required Object index, required Object total}) => 'Step ${index} of ${total}: basics';

	/// en: 'Step {{index}} of {{total}}: access'
	String cmStepAccess({required Object index, required Object total}) => 'Step ${index} of ${total}: access';

	/// en: 'Step {{index}} of {{total}}: relay'
	String cmStepRelay({required Object index, required Object total}) => 'Step ${index} of ${total}: relay';

	/// en: 'Step {{index}} of {{total}}: review'
	String cmStepReview({required Object index, required Object total}) => 'Step ${index} of ${total}: review';

	/// en: 'Add a banner'
	String get cmAddBanner => 'Add a banner';

	/// en: 'About'
	String get cmAbout => 'About';

	/// en: 'Pictures are uploaded to your media server, like your profile picture.'
	String get cmPicturesNote => 'Pictures are uploaded to your media server, like your profile picture.';

	/// en: 'Anyone can read and join.'
	String get cmPublicDesc => 'Anyone can read and join.';

	/// en: 'Anyone can read. Joining needs an invite link.'
	String get cmInviteOnlyDesc => 'Anyone can read. Joining needs an invite link.';

	/// en: 'YakiHonne's premium relay. Recommended.'
	String get cmRelayPremiumDesc => 'YakiHonne\'s premium relay. Recommended.';

	/// en: 'From one of your communities.'
	String get cmRelayFromYours => 'From one of your communities.';

	/// en: 'Private communities'
	String get cmCheckPrivate => 'Private communities';

	/// en: 'You can create here'
	String get cmCheckCanCreate => 'You can create here';

	/// en: 'The relay answers when you create'
	String get cmCheckAsks => 'The relay answers when you create';

	/// en: 'Needs an invite to this relay'
	String get cmCheckNeedsInvite => 'Needs an invite to this relay';

	/// en: 'Needs a paid plan'
	String get cmCheckNeedsPlan => 'Needs a paid plan';

	/// en: 'No communities on this relay'
	String get cmCheckNoGroups => 'No communities on this relay';

	/// en: 'See plans'
	String get cmSeePlans => 'See plans';

	/// en: 'Access'
	String get cmAccess => 'Access';

	/// en: 'Relay'
	String get cmRelay => 'Relay';

	/// en: 'Members can post'
	String get cmMembersCanPost => 'Members can post';

	/// en: 'Messages, threads, polls, events, zap goals'
	String get cmMembersCanPostList => 'Messages, threads, polls, events, zap goals';

	/// en: 'Keep the app open until it's done.'
	String get cmKeepOpen => 'Keep the app open until it\'s done.';

	/// en: 'Create community'
	String get cmCreateButton => 'Create community';

	/// en: 'Your community is ready'
	String get cmCreated => 'Your community is ready';

	/// en: 'It stopped partway. Tap Create community to continue where it left off.'
	String get cmCreateStopped => 'It stopped partway. Tap Create community to continue where it left off.';

	/// en: 'This relay doesn't let you create a community.'
	String get cmCreateRefused => 'This relay doesn\'t let you create a community.';

	/// en: 'Copy an invite link'
	String get cmCopyInvite => 'Copy an invite link';

	/// en: 'Invite link copied. It works once.'
	String get cmInviteCopied => 'Invite link copied. It works once.';

	/// en: 'Your plan'
	String get cmYourPlan => 'Your plan';

	/// en: 'Upgrade'
	String get cmUpgrade => 'Upgrade';

	/// en: 'Manage'
	String get cmManage => 'Manage';

	/// en: 'Manage community'
	String get cmManageTitle => 'Manage community';

	/// en: 'Invites'
	String get cmInvites => 'Invites';

	/// en: 'Pins'
	String get cmPins => 'Pins';

	/// en: 'Changes saved'
	String get cmSaved => 'Changes saved';

	/// en: 'Delete community'
	String get cmDeleteCommunity => 'Delete community';

	/// en: 'Delete {{name}}?'
	String cmDeleteCommunityTitle({required Object name}) => 'Delete ${name}?';

	/// en: 'It disappears for everyone, with all its messages. This can't be undone.'
	String get cmDeleteCommunityDesc => 'It disappears for everyone, with all its messages. This can\'t be undone.';

	/// en: 'Community deleted'
	String get cmCommunityDeleted => 'Community deleted';

	/// en: 'Polls'
	String get cmPolls => 'Polls';

	/// en: 'Events'
	String get cmEvents => 'Events';

	/// en: 'Zap goals'
	String get cmZapGoals => 'Zap goals';

	/// en: 'Reactions'
	String get cmReactions => 'Reactions';

	/// en: 'Members only'
	String get cmMembersOnly => 'Members only';

	/// en: 'Only members can read it. Change who can join in YakiPro.'
	String get cmMembersOnlyDesc => 'Only members can read it. Change who can join in YakiPro.';

	/// en: 'Make it public?'
	String get cmMakePublicTitle => 'Make it public?';

	/// en: 'Everyone will be able to read it, including older messages.'
	String get cmMakePublicDesc => 'Everyone will be able to read it, including older messages.';

	/// en: 'Make public'
	String get cmMakePublic => 'Make public';

	/// en: 'Add someone: name or npub'
	String get cmAddPerson => 'Add someone: name or npub';

	/// en: 'Add {{name}}?'
	String cmAddTitle({required Object name}) => 'Add ${name}?';

	/// en: 'They become a member right away.'
	String get cmAddDesc => 'They become a member right away.';

	/// en: '{{name}} is a member now'
	String cmMemberAdded({required Object name}) => '${name} is a member now';

	/// en: 'Already a member'
	String get cmAlreadyMember => 'Already a member';

	/// en: 'Make admin'
	String get cmMakeAdmin => 'Make admin';

	/// en: 'Make moderator'
	String get cmMakeModerator => 'Make moderator';

	/// en: 'Remove role'
	String get cmRemoveRole => 'Remove role';

	/// en: 'Remove from community'
	String get cmRemoveMember => 'Remove from community';

	/// en: 'Make {{name}} an admin?'
	String cmMakeAdminTitle({required Object name}) => 'Make ${name} an admin?';

	/// en: 'Admins can change roles, remove people and delete the community.'
	String get cmMakeAdminDesc => 'Admins can change roles, remove people and delete the community.';

	/// en: 'Remove {{name}}?'
	String cmRemoveMemberTitle({required Object name}) => 'Remove ${name}?';

	/// en: 'They can't come back with an invite. Someone who manages the community has to add them.'
	String get cmRemoveMemberDesc => 'They can\'t come back with an invite. Someone who manages the community has to add them.';

	/// en: '{{name}} was removed'
	String cmMemberRemoved({required Object name}) => '${name} was removed';

	/// en: 'Role changed'
	String get cmRoleChanged => 'Role changed';

	/// en: 'Each link works once. Whoever opens it can join right away.'
	String get cmInvitesDesc => 'Each link works once. Whoever opens it can join right away.';

	/// en: 'New invite link'
	String get cmNewLink => 'New invite link';

	/// en: 'Created {{date}}'
	String cmCreatedOn({required Object date}) => 'Created ${date}';

	/// en: 'No invite links yet'
	String get cmNoInvites => 'No invite links yet';

	/// en: 'Anyone can join'
	String get cmInvitesPublic => 'Anyone can join';

	/// en: 'A public community doesn't need invites. To use them, change it to invite only in Access.'
	String get cmInvitesPublicDesc => 'A public community doesn\'t need invites. To use them, change it to invite only in Access.';

	/// en: 'The invites couldn't be loaded'
	String get cmInvitesFailed => 'The invites couldn\'t be loaded';

	/// en: 'Nothing is pinned'
	String get cmNoPins => 'Nothing is pinned';

	/// en: 'Hold a message in the chat to pin it.'
	String get cmNoPinsDesc => 'Hold a message in the chat to pin it.';

	/// en: 'Unpinned'
	String get cmUnpinned => 'Unpinned';

	/// en: 'You can't do this. Your role may have changed.'
	String get cmNotAllowed => 'You can\'t do this. Your role may have changed.';

	/// en: 'Only your subscribers will see this post. Anyone who has the direct file link can still open the file.'
	String get premiumPostNotice => 'Only your subscribers will see this post. Anyone who has the direct file link can still open the file.';

	/// en: 'No premium pictures or videos yet from the creators you subscribe to'
	String get premiumMediaEmpty => 'No premium pictures or videos yet from the creators you subscribe to';

	/// en: 'This community may have moved'
	String get cmMoveTitle => 'This community may have moved';

	/// en: '{{name}}, an admin, lists it on {{relay}}.'
	String cmMoveByAdmin({required Object name, required Object relay}) => '${name}, an admin, lists it on ${relay}.';

	/// en: 'Several admins, including {{name}}, list it on {{relay}}.'
	String cmMoveByAdmins({required Object name, required Object relay}) => 'Several admins, including ${name}, list it on ${relay}.';

	/// en: '{{name}} and other people you follow list it on {{relay}}.'
	String cmMoveByFollowed({required Object name, required Object relay}) => '${name} and other people you follow list it on ${relay}.';

	/// en: 'Ignore'
	String get cmMoveIgnore => 'Ignore';

	/// en: 'Switch'
	String get cmMoveSwitch => 'Switch';

	/// en: 'Switch to {{relay}}?'
	String cmMoveConfirmTitle({required Object relay}) => 'Switch to ${relay}?';

	/// en: 'It will replace {{relay}} in your communities list. Older messages may not be there, and you may need to join again.'
	String cmMoveConfirmDesc({required Object relay}) => 'It will replace ${relay} in your communities list. Older messages may not be there, and you may need to join again.';

	/// en: 'It could also be a copy run by other people. Switch only if you trust it.'
	String get cmMoveWarning => 'It could also be a copy run by other people. Switch only if you trust it.';

	/// en: 'The community wasn't found on {{relay}}. Nothing was changed.'
	String cmMoveNotThere({required Object relay}) => 'The community wasn\'t found on ${relay}. Nothing was changed.';

	/// en: 'You switched to {{relay}}'
	String cmMoveSwitched({required Object relay}) => 'You switched to ${relay}';

	/// en: 'You switched. Your list will be saved when your relays answer.'
	String get cmMoveNotSaved => 'You switched. Your list will be saved when your relays answer.';

	/// en: 'Unpaid notes'
	String get unpaidNotes => 'Unpaid notes';

	/// en: 'You have no unpaid notes.'
	String get noUnpaidNotes => 'You have no unpaid notes.';

	/// en: 'Your numbers'
	String get yourNumbers => 'Your numbers';

	/// en: 'Unfinished'
	String get unfinished => 'Unfinished';

	/// en: 'picture'
	String get picture => 'picture';

	/// en: 'Messages'
	String get rsMessages => 'Messages';

	/// en: 'Where your posts are saved and where the app reads from.'
	String get rsContentDesc => 'Where your posts are saved and where the app reads from.';

	/// en: 'Where people send you private messages.'
	String get rsMessagesDesc => 'Where people send you private messages.';

	/// en: 'Where the app searches for people and posts.'
	String get rsSearchDesc => 'Where the app searches for people and posts.';

	/// en: 'Changes here are saved right away.'
	String get rsSavedNow => 'Changes here are saved right away.';

	/// en: 'An address you type is saved right away, along with your other changes. Everything else waits for Save.'
	String get rsContentSaving => 'An address you type is saved right away, along with your other changes. Everything else waits for Save.';

	/// en: 'Add a relay address'
	String get rsAddHint => 'Add a relay address';

	/// en: 'Browse online relays'
	String get rsBrowse => 'Browse online relays';

	/// en: 'Browse search relays'
	String get rsBrowseSearch => 'Browse search relays';

	/// en: 'Waiting to be saved'
	String get rsWaiting => 'Waiting to be saved';

	/// en: 'Not connected'
	String get rsNotConnected => 'Not connected';

	/// en: 'Checking'
	String get rsChecking => 'Checking';

	/// en: 'Read and write'
	String get rsReadAndWrite => 'Read and write';

	/// en: 'Will be added'
	String get rsWillAdd => 'Will be added';

	/// en: 'Will be removed'
	String get rsWillRemove => 'Will be removed';

	/// en: 'Save changes ({{count}})'
	String rsSaveChanges({required Object count}) => 'Save changes (${count})';

	/// en: 'Leave without saving?'
	String get rsLeaveTitle => 'Leave without saving?';

	/// en: 'Your changes to your content relays will be lost.'
	String get rsLeaveDesc => 'Your changes to your content relays will be lost.';

	/// en: 'Leave'
	String get rsLeave => 'Leave';

	/// en: 'Read'
	String get rsRead => 'Read';

	/// en: 'Write'
	String get rsWrite => 'Write';

	/// en: 'Keep reading or writing on. To stop using this relay, remove it.'
	String get rsKeepOne => 'Keep reading or writing on. To stop using this relay, remove it.';

	/// en: 'Open its feed'
	String get rsOpenFeed => 'Open its feed';

	/// en: 'Relay details'
	String get rsDetails => 'Relay details';

	/// en: 'Copy address'
	String get rsCopyAddress => 'Copy address';

	/// en: 'Address copied'
	String get rsCopied => 'Address copied';

	/// en: 'No relay matches your search'
	String get rsNoMatch => 'No relay matches your search';

	/// en: 'This relay can't be reached'
	String get rsUnreachable => 'This relay can\'t be reached';

	/// en: '{{count}} of {{total}} connected'
	String rsConnectedCount({required Object count, required Object total}) => '${count} of ${total} connected';

	/// en: 'Account storage could not be opened. Your accounts have not been changed.'
	String get accountStorageUnavailable => 'Account storage could not be opened. Your accounts have not been changed.';

	/// en: 'Unlock or start your system keyring, then try again.'
	String get accountStorageLinuxHelp => 'Unlock or start your system keyring, then try again.';

	/// en: 'Account changes could not be saved. Restart the app before trying again.'
	String get accountStorageSaveFailed => 'Account changes could not be saved. Restart the app before trying again.';

	/// en: 'Your accounts need attention'
	String get accountStorageRecoveryTitle => 'Your accounts need attention';

	/// en: 'The saved account data could not be read. Nothing was deleted.'
	String get accountStorageRecoveryCorrupt => 'The saved account data could not be read. Nothing was deleted.';

	/// en: 'Account data was changed by another version or process. Choose which copy to keep.'
	String get accountStorageRecoveryLegacy => 'Account data was changed by another version or process. Choose which copy to keep.';

	/// en: 'Restore previous saved accounts'
	String get accountStorageRestoreBackup => 'Restore previous saved accounts';

	/// en: 'Keep saved accounts'
	String get accountStorageKeepSaved => 'Keep saved accounts';

	/// en: 'Use the other account data'
	String get accountStorageKeepLegacy => 'Use the other account data';

	/// en: 'No valid previous backup is available.'
	String get accountStorageBackupMissing => 'No valid previous backup is available.';

	/// en: 'Recovery could not be completed. Your account data was not changed.'
	String get accountStorageRecoveryFailed => 'Recovery could not be completed. Your account data was not changed.';

	/// en: 'Select a conversation'
	String get selectConversation => 'Select a conversation';

	/// en: 'Select something to open it here'
	String get selectContentToView => 'Select something to open it here';

	/// en: 'Play'
	String get desktopPlay => 'Play';

	/// en: 'Pause'
	String get desktopPause => 'Pause';

	/// en: 'Resize panes'
	String get desktopResizePanes => 'Resize panes';

	/// en: 'Desktop density'
	String get desktopDensity => 'Desktop density';

	/// en: 'Comfortable'
	String get desktopDensityComfortable => 'Comfortable';

	/// en: 'Compact'
	String get desktopDensityCompact => 'Compact';

	/// en: 'Know people'
	String get desktopKnowPeople => 'Know people';

	/// en: 'Network interface'
	String get desktopNetworkInterface => 'Network interface';

	/// en: 'Available'
	String get desktopInterfaceAvailable => 'Available';

	/// en: 'Relay connections'
	String get desktopRelayConnections => 'Relay connections';

	/// en: 'Connection details'
	String get desktopConnectionDetails => 'Connection details';

	/// en: 'Interface availability does not guarantee internet access. Relay status shows whether each socket is open.'
	String get desktopConnectionExplanation => 'Interface availability does not guarantee internet access. Relay status shows whether each socket is open.';

	/// en: 'Socket open'
	String get desktopSocketOpen => 'Socket open';

	/// en: 'Socket not open'
	String get desktopSocketClosed => 'Socket not open';

	/// en: 'Interactive signing is unavailable on this device. You can open the page in your browser.'
	String get desktopSmartWidgetUnavailable => 'Interactive signing is unavailable on this device. You can open the page in your browser.';

	/// en: 'Playback is unavailable in the app on this device.'
	String get desktopPlaybackUnavailable => 'Playback is unavailable in the app on this device.';

	/// en: 'Google sign-in is unavailable on Linux. Choose another sign-in method.'
	String get desktopGoogleSignInUnavailable => 'Google sign-in is unavailable on Linux. Choose another sign-in method.';

	/// en: 'Camera capture is unavailable on this device. Choose a file instead.'
	String get desktopCameraUnavailable => 'Camera capture is unavailable on this device. Choose a file instead.';

	/// en: 'Best posts from people you follow'
	String get notifDigestTitle => 'Best posts from people you follow';

	/// en: 'Send me a short summary of popular posts from people I follow. You can turn this off at any time.'
	String get notifDigestDesc => 'Send me a short summary of popular posts from people I follow. You can turn this off at any time.';

	/// en: 'YakiHonne news and offers'
	String get notifNewsTitle => 'YakiHonne news and offers';

	/// en: 'Send me YakiHonne news, feature updates and Premium offers. You can turn this off at any time.'
	String get notifNewsDesc => 'Send me YakiHonne news, feature updates and Premium offers. You can turn this off at any time.';

	/// en: 'What else would you like to receive?'
	String get notifTopicsTitle => 'What else would you like to receive?';

	/// en: 'Choose only what you want. You can change this later in the notification settings.'
	String get notifTopicsDesc => 'Choose only what you want. You can change this later in the notification settings.';

	/// en: 'Turn on'
	String get notifTurnOn => 'Turn on';

	/// en: 'Notifications can't reach this phone yet. YakiHonne will keep trying. Google Play services are needed.'
	String get pushRegistrationFailed => 'Notifications can\'t reach this phone yet. YakiHonne will keep trying. Google Play services are needed.';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return _flatMapFunction$0(path)
			?? _flatMapFunction$1(path)
			?? _flatMapFunction$2(path)
			?? _flatMapFunction$3(path)
			?? _flatMapFunction$4(path)
			?? _flatMapFunction$5(path);
	}

	dynamic _flatMapFunction$0(String path) {
		return switch (path) {
			'addNewBookmark' => 'No bookmarks list can be found, try to add one!',
			'setBookmarkTitleDescription' => 'Set a title & a description for your bookmark list.',
			'title' => 'title',
			'description' => 'description',
			'descriptionOptional' => 'description (optional)',
			'bookmarkLists' => 'Bookmark lists',
			'submit' => 'submit',
			'addBookmarkList' => 'Add bookmark list',
			'submitBookmarkList' => 'Submit bookmark list',
			'next' => 'next',
			'saveDraft' => 'Save draft',
			'deleteDraft' => 'Delete draft',
			'publish' => 'publish',
			'publishArticle' => 'Publish article',
			'smHaveOneWidget' => 'The smart widget should have atleast one component.',
			'smHaveTitle' => 'The smart widget should at least have a title',
			'whatsOnYourMind' => 'What\'s on your mind?',
			'sensitiveContent' => 'This is a sensitive content',
			'addYourTopics' => 'Add your topics',
			'article' => 'article',
			'articles' => 'articles',
			'video' => 'video',
			'videos' => 'videos',
			'curation' => 'curation',
			'curations' => 'curations',
			'thumbnailPreview' => 'Thumbnail preview',
			'selectAndUploadLocaleImage' => 'Select & upload a local image',
			'issueOccuredSelectingImage' => 'Issue occured while selecting the image.',
			'imageUploadHistory' => 'Images upload history',
			'noImageHistory' => 'No images history has been found',
			'cancel' => 'cancel',
			'uploadAndUse' => 'Upload & use',
			'publishRemoveDraft' => 'Publish and remove the draft',
			'clearChat' => 'Clear chat',
			'noDataFromGpt' => 'There are data to show from GPT.',
			'askMeSomething' => 'Ask me something!',
			'copy' => 'copy',
			'textSuccesfulyCopied' => 'Text successfully copied!',
			'insertText' => 'Insert text',
			'searchContentByTitle' => ({required Object type}) => 'Search ${type} by title',
			'noContentCanBeFound' => ({required Object type}) => 'No ${type} can be found',
			'noContentBelongToCuration' => ({required Object type}) => 'No ${type} belong to this curation',
			'byPerson' => ({required Object name}) => 'By ${name}',
			'allRelays' => 'All relays',
			'myArticles' => 'My articles',
			'myVideos' => 'My videos',
			'curationType' => 'Curation type',
			'update' => 'update',
			'invalidInvoiceLnurl' => 'Make sure to set a valid invoice or lnurl',
			'addValidUrl' => 'Make sure to add a valid url',
			'layoutCustomization' => 'Layout customization',
			'duoLayout' => 'Duolayout',
			'monoLayout' => 'MonoLayout',
			'warning' => 'warning',
			'switchToMonolayout' => 'You\'re switching to a mono layout whilst having elements on both sides, this will erase the container content, do you wish to proceed?',
			'erase' => 'erase',
			'textCustomization' => 'Text customization',
			'writeYourText' => 'Write your text',
			'size' => 'size',
			'weight' => 'weight',
			'color' => 'color',
			'videoCustomization' => 'Video customization',
			'videoUrl' => 'Video url',
			'zapPollCustomization' => 'Zap poll customization',
			'contentTextColor' => 'Content text color',
			'optionTextColor' => 'Option text color',
			'optionBackgroundColor' => 'Option background color',
			'fillColor' => 'Fill color',
			'imageCustomization' => 'Image customization',
			'imageUrl' => 'Image url',
			'imageAspectRatio' => 'Image aspect ratio',
			'buttonCustomization' => 'Button customization',
			'buttonText' => 'Button text',
			'type' => 'type',
			'useInvoice' => 'Use invoice',
			'invoice' => 'invoice',
			'lightningAddress' => 'Lightning address',
			'selectUserToZap' => 'Select a user to zap (optional)',
			'zapPollNevent' => 'Zap poll nevent',
			'textColor' => 'Text color',
			'buttonColor' => 'Button color',
			'url' => 'Url',
			'invoiceOrLN' => 'Invoice or Lightning address',
			'youtubeUrl' => 'Youtube url',
			'telegramUrl' => 'Telegram Url',
			'xUrl' => 'X url',
			'discordUrl' => 'Discord url',
			'nostrScheme' => 'Nostr Scheme',
			'containerCustomization' => 'Container customization',
			'backgroundColor' => 'Background color',
			'borderColor' => 'Border color',
			'value' => 'value',
			'pickYourComponent' => 'Pick your component',
			'selectComponent' => 'Select the component at convience and edit it.',
			'text' => 'text',
			'image' => 'image',
			'button' => 'button',
			'summaryOptional' => 'Summary (Optional)',
			'summary' => 'Summary',
			'smartWidgetsDrafts' => 'Smart widgets drafts',
			'noSmartWidget' => 'No smart widgets drafts can be found',
			'noSmartWidgetCanBeFound' => 'No smart widgets can be found',
			'smartWidgetConvention' => 'This smart widget does not follow the agreed on convention.',
			'monolayoutRequired' => 'Monolayout is required',
			'zapPoll' => 'Zap poll',
			'layout' => 'layout',
			'container' => 'container',
			'edit' => 'edit',
			'moveUp' => 'Move up',
			'moveDown' => 'Move down',
			'delete' => 'delete',
			'editToAddZapPoll' => 'Edit to add zap poll',
			'options' => 'options',
			'smartWidgetBuilder' => 'Smart widget builder',
			'startBuildingSmartWidget' => 'Start building and customize your smart widget to use on the Nostr network',
			'blankWidget' => 'Blank widget',
			'myDrafts' => 'My drafts',
			'templates' => 'templates',
			'communityPolls' => 'Community polls',
			'myPolls' => 'My polls',
			'noPollsCanBeFound' => 'No polls can be found',
			'totalNumber' => ({required Object number}) => 'Total: ${number}',
			'smartWidgetsTemplates' => 'Smart widgets templates',
			'noTemplatesCanBeFound' => 'No templates can be found in this category.',
			'useTemplate' => 'Use template',
			'pickYourVideo' => 'Pick your video',
			'canUploadPastLink' => 'You can upload, paste a link or choose a kind 1063 nevent to your video.',
			'gallery' => 'Gallery',
			'link' => 'Link',
			'fileSharing' => 'File sharing',
			'setUpYourLink' => 'Set up your link',
			'setUpYourNevent' => 'Set up your nevent',
			'pasteYourLink' => 'Paste your link and submit it',
			'pasteKind1063' => 'Paste your kind 1063 nevent and submit it',
			'addUrlNevent' => 'Add a proper url/nevent',
			'nevent' => 'nevent',
			'addProperUrlNevent' => 'Add a proper url/nevent',
			'horizontalVideo' => 'Horizontal video',
			'preview' => 'Preview',
			'writeSummary' => 'Write a summary',
			'uploadImage' => 'Upload image',
			'addToCuration' => 'Add to curation',
			'submitCuration' => 'Submit curation',
			'selectValidUrlImage' => 'Select a valid url image.',
			'noCurationsFound' => 'No curations have been found. Try to create one in order to be able to add content to it.',
			'availableArticles' => ({required Object number}) => '${number} available article(s)',
			'availableVideos' => ({required Object number}) => '${number} available video(s)',
			'articlesNum' => ({required Object number}) => '${number} article(s)',
			'videosNum' => ({required Object number}) => '${number} video(s)',
			'articlesAvailableCuration' => 'Articles available on this curation',
			'videosAvailableCuration' => 'Videos available on this curation',
			'articleAddedCuration' => 'Article has been added to your curation.',
			'videoAddedCuration' => 'Video has been added to your curation.',
			'validTitleCuration' => 'Make sure to add a valid title for this curation',
			'validDescriptionCuration' => 'Make sure to add a valid description for this curation',
			'validImageCuration' => 'Make sure to add a valid image for this curation',
			'addCuration' => 'Add curation',
			'postedBy' => 'Posted by',
			'follow' => 'follow',
			'unfollow' => 'unfollow',
			'postedFrom' => 'posted from',
			'noTitle' => 'No title',
			'itemsNumber' => ({required Object number}) => '${number} item(s)',
			'noArticlesInCuration' => 'No articles on this curation have been found',
			'noVideosInCuration' => 'No videos on this curation have been found',
			'add' => 'add',
			'noBookmarksListFound' => 'No booksmarks list were found, try to add one!',
			'deleteBookmarkList' => 'Delete bookmark list',
			'confirmDeleteBookmarkList' => 'You\'re about to delete this bookmarks list, do you wish to proceed?',
			'bookmarks' => 'Bookmarks',
			'bookmarksListCount' => ({required Object number}) => '${number} bookmarks lists',
			'noDescription' => 'No description',
			'editedOn' => ({required Object date}) => 'Edited on: ${date}',
			'publishedOn' => ({required Object date}) => 'Published on: ${date}',
			'publishedOnText' => 'Published on',
			'lastUpdatedOn' => ({required Object date}) => 'Last updated on: ${date}',
			'joinedOn' => ({required Object date}) => 'Joined on: ${date}',
			'list' => 'list',
			'noElementsInBookmarks' => 'No elements can be found in bookmarks list',
			'draft' => 'draft',
			'note' => 'note',
			'notes' => 'notes',
			'smartWidget' => 'Smart Widget',
			'widgets' => 'widgets',
			'postNote' => 'Post note',
			'postArticle' => 'Post article',
			'postCuration' => 'Post curation',
			'postVideo' => 'Post video',
			'postSmartWidget' => 'Post smart widget',
			'ongoing' => 'ongoing',
			'componentsSMCount' => ({required Object number}) => '${number} components in this widget',
			'share' => 'share',
			'copyNoteId' => 'Copy note ID',
			'noteIdCopied' => 'Note id was copied! 👏',
			'confirmDeleteDraft' => 'You\'re about to delete this draft, do you wish to proceed?',
			'confirmDeleteDraftChats' => 'You\'re about to delete this draft along with your AI assistant chat and second reader chat, do you wish to proceed?',
			'reposted' => 'reposted',
			'postInNote' => 'Post in note',
			'clone' => 'clone',
			'checkValidity' => 'Check validity',
			'copyNaddr' => 'copy naddr',
			'deleteContent' => ({required Object type}) => 'Delete ${type}',
			'confirmDeleteContent' => ({required Object type}) => 'You\'re about to delete this ${type}, do you wish to proceed?',
			'home' => 'Home',
			'followings' => 'Followings',
			'followers' => 'Followers',
			'replies' => 'replies',
			'zapReceived' => 'Zaps received',
			'totalAmount' => 'Total amount',
			'zapSent' => 'Zaps sent',
			'latest' => 'latest',
			'saved' => 'saved',
			'seeAll' => 'See all',
			'popularNotes' => 'Popular notes',
			'getStartedNow' => 'Get started now',
			'expandWorld' => 'Expand the world by adding what fascinates you. Select your interests and let the journey begins',
			'addInterests' => 'Add interests',
			'manageInterests' => 'Manage interests',
			'interests' => 'interests',
			'yakihonneImprovements' => 'YakiHonne\'s improvements',
			'yakihonneNote' => 'YakiHonne\'s note',
			'privacyNote' => 'Our app guarantees the utmost privacy by securely storing sensitive data locally on users\' devices, employing stringent encryption. Rest assured, we uphold a strict no-sharing policy, ensuring that sensitive information remains confidential and never leaves the user\'s device.',
			'pickYourMedia' => 'Pick your media',
			'uploadSendMedia' => 'You can upload and send media right after your selection or taking them.',
			'noMessagesToDisplay' => 'No messages to be displayed.',
			'enableSecureDmsMessage' => 'For more security & privacy, consider enabling Secure DMs.',
			'replyingTo' => ({required Object name}) => 'Replying to: ${name}',
			'writeYourMessage' => 'Write a message',
			'zap' => 'zap',
			'disableSecureDms' => 'Disable Secure DMs',
			'enableSecureDms' => 'Enable Secure DMs',
			'notUsingSecureDms' => 'You are no longer using Secure Dms',
			'usingSecureDms' => 'You are now using Secure Dms',
			'mute' => 'mute',
			'unmute' => 'unmute',
			'muteUser' => 'Mute user',
			'unmuteUser' => 'Unmute user',
			'muteUserDesc' => ({required Object name}) => 'Your are about to mute ${name}, do you wish to proceed?',
			'unmuteUserDesc' => ({required Object name}) => 'Your are about to unmute ${name}, do you wish to proceed?',
			'messageCopied' => 'Message successfully copied!',
			'messageNotDecrypted' => 'Message has not been decrypted yet!',
			'reply' => 'reply',
			'newMessage' => 'New message',
			'searchNameNpub' => 'Search by name, npub, nprofile',
			'searchByUserName' => 'Search by username',
			'known' => 'Known',
			'unknown' => 'Unknown',
			'noMessageCanBeFound' => 'No messages can be found',
			'you' => 'You: ',
			'decrMessage' => 'Decrypting message',
			'gifs' => 'gifs',
			'stickers' => 'stickers',
			'customizeYourFeed' => 'Customize your feed',
			'feedOptions' => 'Feed options',
			'recent' => 'recent',
			'recentWithReplies' => 'Recent with replies',
			'explore' => 'explore',
			'following' => 'following',
			'trending' => 'trending',
			'highlights' => 'highlights',
			'highlight' => 'highlight',
			'highlighted' => 'Highlighted',
			'highlightedFrom' => 'Highlighted from',
			'untitledArticle' => 'Untitled article',
			'untitledNote' => 'Untitled note',
			'loadingSource' => 'Loading source…',
			'paid' => 'paid',
			'others' => 'others',
			'suggestionsBox' => 'Suggestions box',
			'showSuggestions' => 'Show suggestions',
			'showSuggestedPeople' => 'Show suggested people to follow',
			'showArticlesNotesSuggestions' => 'Show articles/notes suggestions',
			'showSuggestedInterests' => 'Show suggested interests',
			'readTime' => ({required Object time}) => '${time}m read',
			'wordsCount' => ({required Object count}) => '${count} words',
			'watchNow' => 'watch now',
			'bookmark' => 'bookmark',
			'suggestions' => 'Suggestions',
			'hideSuggestions' => 'Hide suggestions',
			'enjoyExpOwnData' => 'Enjoy the experience of owning\nyour own data!',
			'signIn' => 'Sign in',
			'createAccount' => 'Create account',
			'byContinuing' => 'By continuing you agree with our\n',
			'eula' => 'End User Licence Agreement (EULA)',
			'continueAsGuest' => 'Continue as a guest',
			'heyWelcomeBack' => 'Hey,\nWelcome\nBack',
			'npubNsecHex' => 'npub, nsec or hex',
			'useAmber' => 'Use Amber',
			'setValidKey' => 'Set a valid key',
			'pasteYourKey' => 'Paste your key',
			'taylorExperienceInterests' => 'Tailor your experience by selecting your top interests',
			'peopleCountPlus' => ({required Object number}) => '+${number} people',
			'followAll' => 'Follow all',
			'unfollowAll' => 'Unfollow all',
			'details' => 'details',
			'shareGlimps' => 'Share a glimpse of you, in words that feel true.',
			'addCover' => 'Add cover',
			'editCover' => 'Edit cover',
			'yourName' => 'Your name',
			'setProperName' => 'Set a proper name',
			'aboutYou' => 'About you',
			'secKeyDesc' => 'You can find your account secret key in your settings. This key is essential to secure access to your account. Please keep it safe and private.',
			'secKeyWalletDesc' => 'You can find your account secret key and wallet connection secret in your settings. These keys are essential to secure access to your account and wallet. Please keep them safe and private.',
			'initializingAccount' => 'Initializing account...',
			'letsGetStarted' => 'Let\'s get started!',
			'dontHaveWallet' => 'Don\'t have a wallet?',
			'createWalletSendRecSats' => 'Create a wallet to send and receive sats',
			'createWallet' => 'Create wallet',
			'youreAllSet' => 'You\'re all set',
			'dashboard' => 'dashboard',
			'verifyNotes' => 'Verify notes',
			'settings' => 'settings',
			'manageAccounts' => 'Manage accounts',
			'login' => 'Login',
			'switchAccounts' => 'Switch accounts',
			'addAccount' => 'Add account',
			'logoutAllAccounts' => 'Logout all accounts',
			'search' => 'search',
			'smartWidgets' => 'Smart widgets',
			'notifications' => 'notifications',
			'inbox' => 'inbox',
			'discover' => 'discover',
			'wallet' => 'wallet',
			'publicKey' => 'Public key',
			'profileLink' => 'Profile link',
			'profileCopied' => 'Profile link was copied! 👏',
			'publicKeyCopied' => 'Public key was copied! 👏',
			'lnCopied' => 'lightning address was copied! 👏',
			'scanQrCode' => 'Scan QR code',
			'viewQrCode' => 'View QR code',
			'copyNpub' => 'Copy pubkey',
			'visitProfile' => 'Visit profile',
			'followMeOnNostr' => 'Follow me on Nostr',
			'close' => 'close',
			'loadingPreviousPosts' => 'Loading previous post(s)...',
			'noRepliesDesc' => 'No replies for this note can be found',
			'thread' => 'thread',
			'all' => 'all',
			'mentions' => 'mentions',
			'zaps' => 'zaps',
			'noNotificationCanBeFound' => 'No notifications can be found',
			'consumablePointsPerks1' => 'Redeem a subscription plan',
			'consumablePointsPerks2' => 'Publish paid notes',
			'consumablePointsPerks3' => 'Redeem points for SATs',
			'yakihonneConsPoints' => 'Yakihonne\'s Consumable Points',
			'soonUsers' => 'Your points are consumable and can be spent across the platform. Here\'s what you can do with them:',
			'startEarningPoints' => 'Start earning and make the most of your Yaki Points 🎉',
			'gotIt' => 'Got it!',
			'engagementChart' => 'Engagement chart',
			'lastGained' => ({required Object date}) => 'Last gained: ${date}',
			'attemptsRemained' => 'Attempts remained ',
			'congratulations' => 'Congratulations',
			'congratsDesc' => ({required Object number}) => 'You have been rewarded ${number} xp for the following actions, be active and earn rewards!',
			'yakihonneChest' => 'YakiHonne\'s Chest!',
			'noImGood' => 'No, I\'m good',
			'points' => 'Points',
			'unlocked' => 'Unlocked',
			'locked' => 'Locked',
			'whatsThis' => 'What\'s this?',
			'levelNumber' => ({required Object number}) => 'Level ${number}',
			'pointsSystem' => 'Points system',
			'oneTimeRewards' => 'One time rewards',
			'repeatedRewards' => 'Repeated rewards',
			'consumablePoints' => 'Consumable points',
			'pointsRemaining' => ({required Object number}) => '${number} remaining',
			'gain' => 'Gain',
			'forName' => ({required Object name}) => 'for ${name}',
			'min' => 'min',
			'levelsRequiredNum' => ({required Object number}) => '${number} levels required',
			'seeMore' => 'See more',
			'deleteCoverPic' => 'Delete cover picture!',
			'deleteCoverPicDesc' => 'You\'re about to delete your cover picture, do you wish to proceed?',
			'editProfile' => 'Edit profile',
			'uploadingImage' => 'Uploading image...',
			'updateProfile' => 'Update Profile',
			'userName' => 'User name',
			'displayName' => 'Display name',
			'yourDisplayName' => 'Your display name',
			'writeSomethingAboutYou' => 'Write something about you!',
			'website' => 'Website',
			'yourWebsite' => 'Your website',
			'verifyNip05' => 'Verified Nostr Address (NIP 05)',
			'enterNip05' => 'Enter your NIP-05 address',
			'enterLn' => 'Enter your address LUD-06 or LUD-16',
			'less' => 'Less',
			'more' => 'More',
			'pictureUrl' => 'Picture url',
			'coverUrl' => 'Cover url',
			'coverImage' => 'Cover image',
			'enterPictureUrl' => 'Enter your picture url',
			'enterCoverUrl' => 'Enter your cover url',
			'userNoArticles' => ({required Object name}) => '${name} has no articles',
			'userNoCurations' => ({required Object name}) => '${name} has no curations',
			'userNoNotes' => ({required Object name}) => '${name} has no notes',
			'userNoVideos' => ({required Object name}) => '${name} has no videos',
			'loadingFollowings' => 'Loading followings',
			'loadingFollowers' => 'loading followers',
			'followersNum' => ({required Object number}) => '${number} followers',
			'notFollowedByAnyoneYouFollow' => 'Not followed by anyone you follow.',
			'mutuals' => 'mutual(s)',
			'mutualsNum' => ({required Object number}) => '+ ${number} mutual(s)',
			'followsYou' => 'Follows you',
			'userNameCopied' => 'User name was successfully copied!',
			'profileRelays' => ({required Object number}) => 'Profile recommended relays - ${number}',
			'noUserRelays' => 'No relays for this user were found.',
			'userNoSmartWidgets' => ({required Object name}) => '${name} has no smart widgets',
			'un1' => 'Ratings of Not Helpful on notes that ended up with a status of Helpful',
			'un1Desc' => 'These ratings are counted twice because they often indicate support for notes that others deemed helpful.',
			'un2' => 'Notes with ongoing ratings',
			'un2Desc' => 'Ratings on notes that don\'t currently have a status of Helpful or Not Helpful',
			'unTextW1' => 'Notes that earned the status of Helpful',
			'unTextW1Desc' => 'These notes are now showing to everyone who sees the post, adding context and helping keep people informed.',
			'unTextR1' => 'Ratings that helped a note earn the status of Helpful',
			'unTextR1Desc' => 'These ratings identified Helpful notes that gets shown to everyone, adding context and helping keep people informed.',
			'unTextW2' => 'Notes that reached the status of Not Helpful',
			'unTextW2Desc' => 'These notes have been rated Not Helpful by enough contributors, including those who sometimes disagree in their past ratings.',
			'unTextR2' => 'Ratings that helped a note earn the status of Not Helpful',
			'unTextR2Desc' => 'These ratings improve Verified Notes by giving feedback to note authors, and allowing contributors to focus on the most promising notes',
			'unTextW3' => 'Notes that need more ratings',
			'unTextW3Desc' => 'Notes that don\'t yet have a status of Helpful or Not Helpful.',
			'unTextR3' => 'Ratings of Not Helpful on notes that ended up with a status of Helpful',
			'unTextR3Desc' => 'Don\'t worry, everyone gets some of these! These ratings are common and can lead to status changes if enough people agree that a \'Helpful\' note isn\'t sufficiently helpful.',
			'refresh' => 'refresh',
			'userImpact' => 'User\'s impact',
			'userRelays' => 'User\'s relays',
			'rewards' => 'rewards',
			'noRewards' => 'You have no rewards, interact with or write verified notes in order to obtain them.',
			'onDate' => ({required Object date}) => 'On ${date}',
			'youHaveRated' => 'You have rated',
			'theFollowingNote' => 'the following note:',
			'youHaveLeftNote' => 'You have left a note on this paid note:',
			'paidNoteLoading' => 'Paid note loading',
			'yourNoteSealed' => 'Your following note just got sealed:',
			'ratedNoteSealed' => 'You have rated the following note which got sealed:',
			'claimTime' => ({required Object time}) => 'Claim in ${time}',
			'claim' => 'Claim',
			'requestInProgress' => 'Request in progress',
			'granted' => 'Granted',
			'interested' => 'Interested',
			'notInterested' => 'Not interested',
			'noResKeyword' => 'No result for this keyword',
			'noResKeywordDesc' => 'No results have been found using this keyword, try to use another keywords in order to get a better results.',
			'startSearchPeople' => 'Start searching for people',
			'startSearchContent' => 'Start searching for content',
			'keys' => 'Keys',
			'myPublicKey' => 'My public key',
			'mySecretKey' => 'My secret key',
			'show' => 'show',
			'showSecret' => 'Show secret key!',
			'showSecretDesc' => 'Make sure to keep it safe as it gives a full access to your account.',
			'usingExternalSign' => 'Using an external signer',
			'usingExternalSignDesc' => 'You are using an external signer',
			'privKeyCopied' => 'Private key was copied! 👏',
			'muteList' => 'Mute list',
			'noMutedUserFound' => 'No muted users have been found.',
			'searchRelay' => 'Search relay',
			'deleteAccount' => 'Delete account',
			'clearAppCache' => 'Clear app cache',
			'clearAppCacheDesc' => 'You are about to clear the app cache, do you wish to proceed?',
			'clear' => 'clear',
			'fontSize' => 'Font Size',
			'appTheme' => 'App theme',
			'contentModeration' => 'Content moderation',
			'mediaUploader' => 'Media uploader',
			'secureDirectMessaging' => 'Secure direct messaging',
			'customization' => 'Customization',
			'hfCustomization' => 'Home feed customization',
			'newPostGesture' => 'New post long press gesture',
			'profilePreview' => 'Profile preview',
			'relaySettings' => ({required Object number}) => 'Relay settings ${number}',
			'yakihonne' => 'YakiHonne',
			'wallets' => 'wallets',
			'addWallet' => 'Add wallet',
			'externalWallet' => 'External wallet',
			'yakiChest' => 'Yaki chest',
			'connected' => 'Connected',
			'connect' => 'Connect',
			'owner' => 'Owner',
			'contact' => 'Contact',
			'software' => 'Software',
			'version' => 'Version',
			'supportedNips' => 'Supported Nips',
			'instantConntect' => 'Instant connect to relay',
			'invalidRelayUrl' => 'Invalid relay url',
			'relays' => 'Relays',
			'readOnly' => 'Read only',
			'writeOnly' => 'Write only',
			'readWrite' => 'Read/Write',
			'defaultKey' => 'Default',
			'viewProfile' => 'View profile',
			'appearance' => 'Appearance',
			'untitled' => 'Untitled',
			'smartWidgetChecker' => 'Smart widget checker',
			'naddr' => 'naddr',
			'noComponentsDisplayed' => 'No components can be displayed',
			'metadata' => 'metadata',
			'createdAt' => 'Created at',
			'identifier' => 'Identifier',
			'enterSMaddr' => 'Enter a smart widget naddr to check for its validity.',
			'notFindSMwithAddr' => 'Could not find smart widget with such address',
			'unableToOpenUrl' => 'Unable to open url',
			'voteToSeeStats' => 'You should vote to be able to see stats',
			'votesByZaps' => 'Votes by zaps',
			'votesByUsers' => 'Votes by users',
			'alreadyVoted' => 'You have already voted on this poll',
			'userCannotBeFound' => 'User cannot be found',
			'votesNumber' => ({required Object number}) => 'Votes: ${number}',
			'voteRequired' => 'Vote is required to display stats.',
			'showStats' => 'Show stats',
			'pollClosesAt' => ({required Object date}) => 'Closes at: ${date}',
			'pollClosedAt' => ({required Object date}) => 'Closed at: ${date}',
			'checkSmartWidget' => 'Check a smart widget',
			_ => null,
		};
	}

	dynamic _flatMapFunction$1(String path) {
		return switch (path) {
			'emptyVerifiedNote' => 'Empty verified note content!',
			'post' => 'Post',
			'seeAnything' => 'See anything you want to improve?',
			'writeNote' => 'Write a note',
			'whatThinkThis' => 'What do you think about this ?',
			'sourceRecommended' => 'Source (recommended)',
			'findPaidNoteCorrect' => 'You find this paid note correct.',
			'findPaidNoteMisleading' => 'You find this paid note misleading.',
			'selectOneReason' => 'Select at least one reason',
			'rateHelpful' => 'Rate helpful',
			'rateNotHelpful' => 'Rate not helpful',
			'ratedHelpful' => 'Rated helpful',
			'ratedNotHelpful' => 'Rated not helpful',
			'youRatedHelpful' => 'you rated this as helpful',
			'youRatedNotHelpful' => 'you rated this as not helpful',
			'findThisHelpful' => 'Do you find this helpful?',
			'findThisNotHelpful' => 'Do you find this not helpful?',
			'setYourRating' => 'Set your rating',
			'whatThinkOfThat' => 'What do you think of that?',
			'changeRatingNote' => 'Note: changing your rating will only be valid for 5 minutes, after that you will no longer have the option to undo or change it.',
			'paidNote' => 'Paid note',
			'undo' => 'Undo',
			'undoRating' => 'Undo rating',
			'undoRatingDesc' => 'You are about to undo your rating, do you wish to proceed?',
			'seeAllAttempts' => 'See all attempts',
			'addNote' => 'Add note',
			'alreadyContributed' => 'You have already contributed',
			'notesFromCommunity' => 'Notes from the community',
			'noCommunityNotes' => 'It\'s quiet here! No community notes yet.',
			'notHelpful' => 'Not helpful',
			'sealed' => 'Sealed',
			'notSealed' => 'Not sealed',
			'notSealedYet' => 'Not sealed yet',
			'needsMoreRating' => 'Needs more rating',
			'source' => 'Source',
			'thisNoteAwaitRating' => 'this note is awaiting community rating.',
			'yourNoteAwaitRating' => 'this note is awaiting community rating.',
			'topReasonsSelected' => 'Top reasons selected by raters:',
			'noReasonsSpecified' => 'No reasons are specified!',
			'postedOn' => ({required Object date}) => 'Posted on ${date}',
			'explanation' => 'Explanation',
			'readAboutVerifyingNotes' => 'Read about verifying notes',
			'readAboutVerifyingNotesDesc' => 'We\'ve made an article for you to help you understand our purpose',
			'readArticle' => 'Read article',
			'whyVerifyingNotes' => 'Why the verifying notes?',
			'contributeUnderstanding' => 'Contribute to build understanding',
			'actGoodFaith' => 'Act in good faith',
			'beHelpful' => 'Be helpful, even to those who disagree',
			'readMore' => 'Read more',
			'newKey' => 'New',
			'needsYourHelp' => 'Needs your helpful',
			'communityWallet' => 'Community wallet',
			'noPaidNotesCanBeFound' => 'No paid notes can be found.',
			'updatesNews' => 'Updates news',
			'updates' => 'Updates',
			'toBeAbleSendSats' => 'To be able to send zaps, please make sure to connect your bitcoin lightning wallet.',
			'receiveSats' => 'Receive sats',
			'messageOptional' => 'Message (optional)',
			'amountInSats' => 'Amount in sats',
			'invoiceCopied' => 'Invoice code copied!',
			'copyInvoice' => 'Copy invoice',
			'ensureLnSet' => 'Ensure that your lightning address is well set',
			'errorGeneratingInvoice' => 'Error occured while generating invoice',
			'generateInvoice' => 'Generate invoice',
			'qrCode' => 'QR code',
			'scanPay' => 'Scan & pay',
			'slideToPay' => 'Slide to pay',
			'invalidInvoice' => 'Invalid invoice',
			'invalidInvoiceDesc' => 'It seems that the scanned invoice is invalid, re-scan and try again.',
			'scanAgain' => 'Scan again',
			'sendSats' => 'Send sats',
			'send' => 'Send',
			'recentTransactions' => 'Recent transactions',
			'noTransactionCanBeFound' => 'No transactions can be found',
			'selectWalletTransactions' => 'Select a wallet to obtain latest transactions.',
			'noUserCanBeFound' => 'No users can be found.',
			'balance' => 'Balance',
			'noLnInNwc' => 'We could not retrieve your address from your NWC secret, kindly check your lightning address service provider to copy your address or to update your profile accordinaly.',
			'copyLn' => 'Copy lightning address',
			'receive' => 'Receive',
			'clickBelowToConnect' => 'Click below to connect',
			'connectWithNwc' => 'Connect with NWC',
			'pasteNwcAddress' => 'Paste NWC address',
			'createYakiWallet' => 'Create YakiHonne\'s wallet',
			'yakiNwc' => 'YakiHonne\'s NWC',
			'yakiNwcDesc' => 'Create wallet using YakiHonne\'s channel',
			'yakiPoints' => 'Yaki Points',
			'yakiPro' => 'Yaki Pro',
			'orUseYourWallet' => 'Or use your wallet',
			'nostrWalletConnect' => 'Nostr wallet connect',
			'nostrWalletConnectDesc' => 'Native nostr wallet connection',
			'alby' => 'Alby',
			'albyConnect' => 'Alby connect',
			'walletDataNote' => 'Note: All the data related to your wallet will be safely and securely stored locally and are never shared outside the confines of the application.',
			'availableWallets' => 'Available wallets',
			'noWalletLinkedToYouProfile' => 'You have no wallet linked to your profile.',
			'noWalletConnectedToYourProfile' => 'None of the connected wallets are linked to your profile.',
			'click' => 'Click',
			'onSelectedWalletLinkIt' => 'on your selected wallet & link it.',
			'noWalletCanBeFound' => 'No wallet can be found',
			'currentlyLinkedMessage' => 'Currently linked with your profile for zaps receiving',
			'linked' => 'Linked',
			'linkWallet' => 'Link wallet',
			'linkWalletDesc' => 'You are about to override your previous wallet and link a new one to your profile, do you wish to proceed?',
			'copyNwc' => 'Copy NWC',
			'nwcCopied' => 'NWC has been successfuly copied!',
			'deleteWallet' => 'Delete wallet',
			'deleteWalletDesc' => 'You are about to delete this wallet, do you wish to proceed?',
			'userSentSat' => ({required Object name, required Object number}) => '${name} sent you ${number} Sats',
			'userReceivedSat' => ({required Object name, required Object number}) => '${name} received from you ${number} Sats',
			'ownSentSat' => ({required Object number}) => 'You sent ${number} Sats',
			'ownReceivedSat' => ({required Object number}) => 'You received ${number} Sats',
			'comment' => 'Comment',
			'supportYakihonne' => 'Support YakiHonne',
			'fuelYakihonne' => 'Fuel YakiHonne\'s growth! Your support drives new features and a better experience for everyone.',
			'supportUs' => '❤︎ Support us',
			'peopleToFollow' => 'People to follow',
			'donations' => 'Donations',
			'inTag' => ({required Object name}) => 'In ${name}',
			'shareProfile' => 'Share profile',
			'shareProfileDesc' => 'Share your profile to reach more people, connect with others, and grow your network',
			'moreDots' => 'more...',
			'comments' => 'Comments',
			'noCommentsCanBeFound' => 'No comments can be found',
			'beFirstCommentThisVideo' => 'Be the first to comment on this video !',
			'errorLoadingVideo' => 'Error while loading the video',
			'seeAlso' => 'See also',
			'viewsNumber' => ({required Object number}) => '${number} view',
			'upvotes' => 'Upvotes',
			'downvotes' => 'Downvotes',
			'views' => 'Views',
			'createdAtEditedAt' => ({required Object date1, required Object date2}) => 'created at ${date1}, edited on ${date2}',
			'loading' => 'Loading',
			'loadingThread' => 'Loading thread',
			'releaseToLoad' => 'Release to load more',
			'finished' => 'finished!',
			'noMoreData' => 'No more data',
			'refreshed' => 'Refreshed',
			'refreshing' => 'Refreshing',
			'pullToRefresh' => 'Pull to refresh',
			'suggestedInterests' => 'Suggested interests',
			'reveal' => 'Reveal',
			'wantToShareRevenues' => 'I want to share this revenues',
			'splitRevenuesWithUsers' => 'Split revenues with users',
			'addUser' => 'Add user',
			'selectAdate' => 'Select a date',
			'clearDate' => 'Clear date',
			'nothingToShowHere' => 'Oops! Nothing to show here!',
			'confirmPayment' => 'Confirm payment',
			'payWithNwc' => 'Pay with NWC',
			'important' => 'Important',
			'adjustVolume' => 'Adjust volume',
			'adjustSpeed' => 'Adjust speed',
			'updateInterests' => 'Update interests',
			'usingViewMode' => 'You\'re using view mode',
			'usingViewModeDesc' => 'Sign in with your private key and join the community.',
			'noInternetAccess' => 'No internetAccess',
			'checkModelRouter' => 'Check your modem or router',
			'reconnectWifi' => 'Reconnect to a wifi',
			'somethingWentWrong' => 'Something went wrong !',
			'somethingWentWrongDesc' => 'It looks like something happened while loading the data, try again!',
			'tryAgain' => 'Try again',
			'postNotFound' => 'Post could not be found',
			'user' => 'user',
			'view' => 'view',
			'itsLive' => 'It\'s live!',
			'contentIsLive' => ({required Object contentType}) => '${contentType} is live!',
			'justNow' => 'just now',
			'spreadWordSharingContent' => 'Spread the word by sharing your content everywhere.',
			'successfulRelays' => 'Successful relays',
			'noRelaysCanBeFound' => 'No relays can be found',
			'dismiss' => 'dismiss',
			'deleteAccountMessage' => 'You are attempting to login to a deleted account.',
			'exit' => 'Exit',
			'shareContent' => 'Share content',
			'profile' => 'Profile',
			'by' => 'by',
			'shareLink' => 'Share link',
			'shareImage' => 'Share image',
			'shareNoteId' => 'Share note id',
			'shareNprofile' => 'Share nprofile',
			'shareNaddr' => 'Share naddr',
			'bio' => ({required Object content}) => 'Bio: ${content}',
			'earnSats' => 'Earn SATs',
			'earnSatsDesc' => 'Help us provide more decentralized insights to review this paid note.',
			'verifyingNote' => 'Verifying note',
			'pickYourImage' => 'Pick your image',
			'uploadPasteUrl' => 'You can upload or paste a url for your preffered image',
			'back' => 'back',
			'camera' => 'Camera',
			'communityWidgets' => 'Community widgets',
			'myWidgets' => 'My widgets',
			'pendingUnfollowing' => 'Unfollowing...',
			'pendingFollowing' => 'Following...',
			'zappers' => 'Zappers',
			'noZappersCanBeFound' => 'No zappers can be found.',
			'payPublish' => 'Pay & Publish',
			'payPublishNote' => 'Note: Ensure that all the content that you provided is final since the publishing is deemed irreversible & the spent SATS are non refundable.',
			'userSubmittedPaidNote' => ({required Object name}) => '${name} has submitted a paid note',
			'getInvoice' => 'Get invoice',
			'pay' => 'Pay',
			'compose' => 'Compose',
			'writeSomething' => 'Write something...',
			'highlightedNote' => 'A highlighted note for more exposure.',
			'typeValidZapQuestion' => 'Type a valid poll question!',
			'pollOptions' => 'Poll options',
			'minimumSatoshis' => 'Minimum satoshis',
			'minSats' => 'Min sats',
			'maxSats' => 'Max sats',
			'maximumSatoshis' => 'Maximum satoshis',
			'pollCloseDate' => 'Poll close date',
			'optionsNumber' => ({required Object number}) => 'Options: ${number}',
			'zapSplits' => 'Zap splits',
			'minimumOfOneRequired' => 'A minimum amount of 1 is required',
			'valueBetweenMinMax' => 'The value should be between the min and max sats amount',
			'writeCommentOptional' => 'Write a comment (optional)',
			'splitZapsWith' => 'Split zaps with',
			'useCannotBeZapped' => 'This user cannot be zapped',
			'waitingGenerationOfInvoice' => 'Waiting for the generation of invoices.',
			'userInvoiceGenerated' => ({required Object name}) => 'An invoice for ${name} has been generated',
			'userInvoiceNotGenerated' => 'Could not create an invoice for this user.',
			'payAmount' => ({required Object number}) => 'Pay ${number} sats',
			'generateInvoices' => 'Generate invoices',
			'userZappedSuccesfuly' => 'User was zapped successfuly',
			'useValidTitle' => 'A valid title needs to be used',
			'errorAddingBookmark' => 'Error occured when adding the bookmark',
			'bookmarkAdded' => 'Bookmark list has been added',
			'voteNotSubmitted' => 'Vote could not be submitted',
			'zapSplitsMessage' => 'For zap splits, there should be at least one person',
			'errorUpdatingCuration' => 'An error occured while updating the curation',
			'errorAddingCuration' => 'An error occured while adding the curation',
			'errorDeletingContent' => 'Error occured while deleting content',
			'errorSigningEvent' => 'Error occured while signing the event',
			'errorSendingEvent' => 'Error occured while sending the event',
			'errorSendingMessage' => 'error occured while sending the message',
			'userHasBeenMuted' => 'User has been muted',
			'userHasBeenUnmuted' => 'User has been unmuted',
			'messageCouldNotBeDecrypted' => 'message could not be decrypted',
			'interestsUpdateMessage' => 'Interest list has been updated successfuly!',
			'errorGeneratingEvent' => 'Error occured while generating event',
			'oneFeedOptionAvailable' => 'There should be at least one feed option available.',
			'walletCreated' => 'Wallet has been created successfuly',
			'walletLinked' => 'Wallet has been linked successfuly',
			'errorCreatingWallet' => 'Error occurred while creating wallet',
			'walletNotLinked' => 'Wallet cannot be linked. Wrong lighting address',
			'invalidPairingSecret' => 'Invalid pairing secret',
			'errorSettingToken' => 'Error occured while setting up the token',
			'nwcInitialized' => 'Nostr wallet connect has been initialized',
			'noWalletLinkedMessage' => 'You have no wallet linked to your profile, do you wish to link this wallet?',
			'errorUsingWallet' => 'Error occured while using wallet!',
			'submitValidData' => 'Make sure you submit a valid data',
			'submitValidInvoice' => 'Make sure you submit a valid invoice',
			'paymentSucceeded' => 'Payment succeeded',
			'paymentFailed' => 'Payment failed',
			'notEnoughBalance' => 'Not enough balance to make this payment.',
			'permissionInvoiceNotGranted' => 'Permission to pay invoices is not granted.',
			'allUsersZapped' => 'All the users have been zapped!',
			'partialUsersZapped' => 'Partial users are zapped!',
			'noUserZapped' => 'No user has been zapped!',
			'errorZappingUsers' => 'Error occured while zapping users',
			'selectDefaultWallet' => 'Select a default wallet in the settings.',
			'noInvoiceAvailable' => 'No invoices are available',
			'invoicePaid' => 'Invoice has been paid successfuly',
			'errorPayingInvoice' => 'Error occured while paying using invoice',
			'errorUsingExternalWallet' => 'Error while using external wallet.',
			'paymentSurpassMax' => 'Payment Surpasses the maximum amount allowed.',
			'errorSendingSats' => 'Error occured while sending sats',
			'setSatsMoreThanZero' => 'Set a sats amount greater than 0',
			'processCompleted' => 'Process has been completed',
			'relayingStuff' => 'Relaying stuff...',
			'amberNotInstalled' => 'Amber app is not installed',
			'alreadyLoggedIn' => 'You are already logged in!',
			'loggedIn' => 'You are logged in!',
			'attemptConnectAmber' => 'Attempt to connect with Amber has been rejected.',
			'errorUploadingImage' => 'Error ocurred while uploading image',
			'invalidPrivateKey' => 'Invalid private key!',
			'invalidHexKey' => 'Invalid hex key!',
			'fetchingArticle' => 'Fetching article',
			'articleNotFound' => 'Article could not be found',
			'fetchingCuration' => 'Fetching curation',
			'curationNotFound' => 'Curation could not be found',
			'fetchingSmartWidget' => 'Fetching smart widget',
			'smartWidgetNotFound' => 'Smart widget could not be found',
			'fetchingVideo' => 'Fetching video',
			'videoNotFound' => 'Video could not be found',
			'fetchingNote' => 'Fetching note',
			'noteNotFound' => 'Note could not be found',
			'eventNotFound' => 'Event could not be found',
			'verifiedNoteNotFound' => 'Verified note could not be found',
			'eventNotRecognized' => 'Event could not be recognized',
			'fetchingEventUserRelays' => 'Fetching event from user\'s relays',
			'fetchingProfile' => 'Fetching profile',
			'fetchingEvent' => 'Fetching event',
			'loggedToYakiChest' => 'You are logged in to Yakihonne\'s chest',
			'errorLoggingYakiChest' => 'Error occured while logging in to Yakihonne\'s chest',
			'relayInUse' => 'Relay already in use',
			'communityRelayNotAdded' => 'This is a community relay. You can add it from Relays settings.',
			'errorConnectingRelay' => 'Error occured while connecting to relay',
			'submitValidLud' => 'Make sure to get a valid lud16/lud06.',
			'errorUpdatingData' => 'Error occured while updating data',
			'updatedSuccesfuly' => 'Updated successfuly',
			'relaysListUpdated' => 'Relays list has been updated',
			'couldNotUpdateRelaysList' => 'Could not update relays list',
			'errorUpdatingRelaysList' => 'Error occured while updating relays list',
			'errorClaimingReward' => 'Error occured while claimaing a reward',
			'errorDecodingData' => 'Error occured while decoding data',
			'loggingIn' => 'Logging in...',
			'loggingOut' => 'Logging out...',
			'disconnecting' => 'Disconnecting...',
			'ratingSubmittedCheckReward' => 'Your rating has been submitted, check your rewards page to claim your rating reward',
			'errorSubmittingRating' => 'Error occured while submitting your rating',
			'verifiedNoteAdded' => 'Your verified note has been added, check your rewards page to claim your writing reward',
			'errorAddingVerifiedNote' => 'Error occured while adding your verified note',
			'ratingDeleted' => 'Your rating has been deleted',
			'errorDeletingRating' => 'Error occured while deleting your rating',
			'autoSavedArticleDeleted' => 'Auto-saved article has been deleted',
			'articlePublished' => 'Your article has been published!',
			'errorAddingArticle' => 'An error occured while adding the article',
			'writeValidNote' => 'Write down a valid note!',
			'setOutboxRelays' => 'Make sure to set up your outbox relays',
			'notePublished' => 'Note has been published!',
			'paidNotePublished' => 'Paid note has been published!',
			'invoiceNotPayed' => 'It seemse that you didn\'t pay the invoice, recheck again',
			'autoSavedSMdeleted' => 'Auto-saved smart widget has been deleted',
			'errorUploadingMedia' => 'Error occured while uploading the media',
			'smartWidgetPublishedSuccessfuly' => 'Smart widget has been published successfuly',
			'errorAddingWidget' => 'An error occured while adding the smart widget',
			'setAllRequiredContent' => 'Make sure to set all the required content.',
			'noEventIdCanBeFound' => 'No event with this id can be found!',
			'notValidVideoEvent' => 'This event is not a valid video event!',
			'emptyVideoUrl' => 'This nevent has an empty url',
			'submitValidVideoEvent' => 'Please submit a valid video event',
			'errorUploadingVideo' => 'Error occured while uploading the video',
			'errorAddingVideo' => 'An error occured while adding the video',
			'submitMinMaxSats' => 'Make sure to submit valid minimum & maximum satoshis',
			'submitValidCloseDate' => 'Make sure to submit valid close date.',
			'submitValidOptions' => 'Make sure to submit valid options.',
			'pollZapPublished' => 'Poll zap has been published!',
			'relaysNotReached' => 'Relays could not be reached',
			'loginYakiChestPoints' => 'Login to Yakihonne\'s chest, accumulate points by being active on the platform and win precious awards!',
			'inaccessibleLink' => 'Inaccessible link',
			'mediaExceedsMaxSize' => 'Media exceeds the maximum size which is 21 mb',
			'fetchingUserInboxRelays' => 'Fetching user inbox relays',
			'userZappedYou' => ({required Object name, required Object number}) => '${name} zapped you ${number} sats',
			'userReactedYou' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to you',
			'highlightsDesc' => 'Get notified when someone highlights your content.',
			'userHighlightedFromYourArticle' => ({required Object name}) => '${name} highlighted from your article',
			'userHighlightedFromYourNote' => ({required Object name}) => '${name} highlighted from your note',
			'userHighlightedYourContent' => ({required Object name}) => '${name} highlighted your content',
			'userRepostedYou' => ({required Object name}) => '${name} reposted your content',
			'userMentionedYouInComment' => ({required Object name}) => '${name} mentioned you in a comment',
			'userMentionedYouInNote' => ({required Object name}) => '${name} mentioned you in a note',
			'userMentionedYouInPaidNote' => ({required Object name}) => '${name} mentioned you in a paid note',
			'userMentionedYouInArticle' => ({required Object name}) => '${name} mentioned you in an article',
			'userMentionedYouInVideo' => ({required Object name}) => '${name} mentioned you in a video',
			'userMentionedYouInCuration' => ({required Object name}) => '${name} mentioned you in a curation',
			'userMentionedYouInSmartWidget' => ({required Object name}) => '${name} mentioned you in a smart widget',
			'userMentionedYouInPoll' => ({required Object name}) => '${name} mentioned you in a poll',
			'userPublishedPaidNote' => ({required Object name}) => '${name} published a paid note',
			'userPublishedPremiumNote' => ({required Object name}) => '${name} published a new premium note',
			'userPublishedArticle' => ({required Object name}) => '${name} published an article',
			'userPublishedPremiumArticle' => ({required Object name}) => '${name} published a new premium article',
			'userPublishedVideo' => ({required Object name}) => '${name} published a video',
			'userPublishedCuration' => ({required Object name}) => '${name} published a curation',
			'userPublishedSmartWidget' => ({required Object name}) => '${name} published a smart widget',
			'userPublishedPoll' => ({required Object name}) => '${name} published a poll',
			'userZappedYourArticle' => ({required Object name, required Object number}) => '${name} zapped your article ${number} sats',
			'userZappedYourCuration' => ({required Object name, required Object number}) => '${name} zapped your curation ${number} sats',
			'userZappedYourVideo' => ({required Object name, required Object number}) => '${name} zapped your video ${number} sats',
			'userZappedYourSmartWidget' => ({required Object name, required Object number}) => '${name} zapped your smart widget ${number} sats',
			'userZappedYourPoll' => ({required Object name, required Object number}) => '${name} zapped your poll ${number} sats',
			'userZappedYourNote' => ({required Object name, required Object number}) => '${name} zapped your note ${number} sats',
			'userZappedYourPaidNote' => ({required Object name, required Object number}) => '${name} zapped your paid note ${number} sats',
			'userReactedYourArticle' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your article',
			'userReactedYourCuration' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your curation',
			'userReactedYourVideo' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your video',
			'userReactedYourSmartWidget' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your smart widget',
			'userReactedYourPoll' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your poll',
			'userReactedYourNote' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your note',
			'userReactedYourPaidNote' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your paid note',
			'userReactedYourMessage' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your message',
			'userRepostedYourNote' => ({required Object name}) => '${name} reposted your note',
			'userRepostedYourPaidNote' => ({required Object name}) => '${name} reposted your paid note',
			'userRepliedYourArticle' => ({required Object name}) => '${name} replied to your article',
			'userRepliedYourCuration' => ({required Object name}) => '${name} replied to your curation',
			'userRepliedYourVideo' => ({required Object name}) => '${name} replied to your video',
			'userRepliedYourSmartWidget' => ({required Object name}) => '${name} replied to your smart widget',
			'userRepliedYourPoll' => ({required Object name}) => '${name} replied to your poll',
			'userRepliedYourNote' => ({required Object name}) => '${name} replied to your note',
			'userRepliedYourPaidNote' => ({required Object name}) => '${name} replied to your paid note',
			'userCommentedYourArticle' => ({required Object name}) => '${name} commented on your article',
			'userCommentedYourCuration' => ({required Object name}) => '${name} commented on your curation',
			'userCommentedYourVideo' => ({required Object name}) => '${name} commented on your video',
			'userCommentedYourSmartWidget' => ({required Object name}) => '${name} commented on your smart widget',
			'userCommentedYourPoll' => ({required Object name}) => '${name} commented on your poll',
			'userCommentedYourNote' => ({required Object name}) => '${name} commented on your note',
			'userCommentedYourPaidNote' => ({required Object name}) => '${name} commented on your paid note',
			'userQuotedYourArticle' => ({required Object name}) => '${name} quoted your article',
			'userQuotedYourCuration' => ({required Object name}) => '${name} quoted your curation',
			'userQuotedYourVideo' => ({required Object name}) => '${name} quoted your video',
			'userQuotedYourNote' => ({required Object name}) => '${name} quoted your note',
			'userQuotedYourPaidNote' => ({required Object name}) => '${name} quoted your paid note',
			'userReactedArticleYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to an article you were mentioned in',
			'userReactedCurationYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a curation you were mentioned in',
			'userReactedVideoYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a video you were mentioned in',
			'userReactedSmartWidgetYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a smart widget you were mentioned in',
			'userReactedPollYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a poll you were mentioned in',
			'userReactedNoteYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a note you were mentioned in',
			'userReactedPaidNoteYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a paid note you were mentioned in',
			'userRepostedNoteYouIn' => ({required Object name}) => '${name} reposted a note you were mentioned in',
			'userRepostedPaidNoteYouIn' => ({required Object name}) => '${name} reposted a paid note you were mentioned in',
			'userRepliedArticleYouIn' => ({required Object name}) => '${name} replied to a article you were mentioned in',
			'userRepliedCurationYouIn' => ({required Object name}) => '${name} replied to a curation you were mentioned in',
			'userRepliedVideoYouIn' => ({required Object name}) => '${name} replied to a video you were mentioned in',
			'userRepliedSmartWidgetYouIn' => ({required Object name}) => '${name} replied to a smart widget you were mentioned in',
			'userRepliedPollYouIn' => ({required Object name}) => '${name} replied to a poll you were mentioned in',
			'userRepliedNoteYouIn' => ({required Object name}) => '${name} replied to a note you were mentioned in',
			'userRepliedPaidNoteYouIn' => ({required Object name}) => '${name} replied to a paid note you were mentioned in',
			'userCommentedArticleYouIn' => ({required Object name}) => '${name} commented on an article you were mentioned in',
			'userCommentedCurationYouIn' => ({required Object name}) => '${name} commented on a curation you were mentioned in',
			'userCommentedVideoYouIn' => ({required Object name}) => '${name} commented on a video you were mentioned in',
			'userCommentedSmartWidgetYouIn' => ({required Object name}) => '${name} commented on a smart you were mentioned in widget',
			'userCommentedPollYouIn' => ({required Object name}) => '${name} commented on a poll you were mentioned in',
			'userCommentedNoteYouIn' => ({required Object name}) => '${name} commented on a note you were mentioned in',
			'userCommentedPaidNoteYouIn' => ({required Object name}) => '${name} commented on a paid you were mentioned in note',
			'userQuotedArticleYouIn' => ({required Object name}) => '${name} quoted an article you were mentioned in',
			'userQuotedCurationYouIn' => ({required Object name}) => '${name} quoted a curation you were mentioned in',
			'userQuotedVideoYouIn' => ({required Object name}) => '${name} quoted a video you were mentioned in',
			'userQuotedNoteYouIn' => ({required Object name}) => '${name} quoted a note you were mentioned in',
			'userQuotedPaidNoteYouIn' => ({required Object name}) => '${name} quoted a paid note you were mentioned in',
			'reactedWith' => ({required Object name, required Object reaction}) => '${name} reacted with ${reaction}',
			'verifiedNoteSealed' => 'Your verified note has been sealed.',
			'verifiedNoteRateSealed' => 'An verified note you have rated has been sealed.',
			'userNewVideo' => ({required Object name}) => '${name}\'s video',
			'titleData' => ({required Object description}) => 'Title: ${description}',
			'checkoutVideo' => 'checkout my video',
			'yakihonneNotification' => 'YakiHonne\'s notification',
			'unknownVerifiedNote' => 'Unknown\'s verified note',
			'userReply' => ({required Object name}) => '${name}\'s replied',
			'userPaidNote' => ({required Object name}) => '${name}\'s new paid note',
			'contentData' => ({required Object description}) => 'Content: ${description}',
			'checkoutPaidNote' => 'check out my paid note',
			'userNewCuration' => ({required Object name}) => '${name}\'s new curation',
			'userNewArticle' => ({required Object name}) => '${name}\'s new article',
			'userNewSmartWidget' => ({required Object name}) => '${name}\'s new smart widget',
			'checkoutArticle' => 'check out my article',
			'checkoutCuration' => 'check out my curation',
			'checkoutSmartWidget' => 'check out my smart widget',
			'languagePreferences' => 'Language preferences',
			'contentTranslation' => 'Content Translation',
			'appLanguage' => 'App language',
			'apiKeyRequired' => 'Api key (required)',
			'getApiKey' => 'Get API Key',
			'seeTranslation' => 'See translation',
			'seenOn' => 'Seen on',
			'seeOriginal' => 'See original',
			'plan' => 'Plan',
			'free' => 'Free',
			'pro' => 'Pro',
			'errorTranslating' => 'Error occured while translating content.',
			'errorMissingKey' => 'Missing API Key or expired subscription. Check Settings -> Language Preferences for more.',
			'comingSoon' => 'Coming soon',
			'content' => 'Content',
			'expiresOn' => ({required Object date}) => 'Expires on: ${date}',
			'collapseNote' => 'Collapse note',
			'reactions' => 'Reactions',
			'reposts' => 'Reposts',
			'notifDisabled' => 'Notifications are disabled!',
			'notifDisabledMessage' => 'Notifications are disabled for this type, you can enable it in the notifications settings.',
			'oneNotifOptionAvailable' => 'There should be at least one notification option available.',
			'readAll' => 'Read all',
			'usernameTaken' => 'Username is taken',
			'usernameRequired' => 'Username is required',
			'deleteWalletConfirmation' => 'Please ensure you securely save your NWC connection phrase, as we cannot assist with recovering lost wallets.',
			'unsupportedKind' => 'Unsupported kind',
			'analyticsCrashlytics' => 'Crashlytics',
			'analyticsCache' => 'Crashlytics & cache',
			'analyticsCacheOn' => 'Crashlytics have been turned on.',
			'analyticsCacheOff' => 'Crashlytics have been turned off.',
			'shareNoUsage' => 'You share no crashlytics with us at the moment.',
			'wantShareAnalytics' => 'Want to share crashlytics?',
			'yakihonneAnCr' => 'YakiHonne\'s crashlytics',
			'crashlyticsTerms' => 'Collecting anonymized crashlytics is vital for refining our app\'s features and user experience. It enables us to identify user preferences, enhance popular features, and make informed optimizations, ensuring a more personalized and efficient app for our users.',
			'collectAnonymised' => 'We collect anonymised crashlytics to improve the app experience.',
			'linkWalletToProfile' => 'Link wallet with your profile',
			'linkWalletToProfileDesc' => 'The linked wallet is going to be used to receive sats',
			'noWalletLinked' => 'You have no wallet linked to your profile consider linking one of yours in the menu above',
			'addPoll' => 'Add poll',
			'browsePolls' => 'Browse polls',
			'maciPolls' => 'MACI poll',
			'beta' => 'Beta',
			'choosePollType' => 'Choose a poll type',
			'created' => 'Created',
			'tallying' => 'Tallying',
			'ended' => 'Ended',
			'closed' => 'Closed',
			'voteResultsBy' => 'Vote results by',
			'votes' => 'votes',
			'voiceCredit' => 'Voice credit',
			'viewDetails' => 'View details',
			'signup' => 'Signup',
			'notDownloadProof' => 'Could not download proofs',
			'name' => 'Name',
			'status' => 'Status',
			'circuit' => 'Circuit',
			'votingSystem' => 'Voting system',
			'proofSystem' => 'Proof system',
			'gasStation' => 'Gas station',
			'totalFund' => '(total fund)',
			'roundStart' => 'Round start',
			'roundEnd' => 'Round end',
			'operator' => 'Operator',
			_ => null,
		};
	}

	dynamic _flatMapFunction$2(String path) {
		return switch (path) {
			'contractCreator' => 'Contract creator',
			'contractAddress' => 'Contract address',
			'blockHeight' => 'Block height',
			'atContractCreation' => ({required Object number}) => '${number} (at contract creation)',
			'zkProofs' => 'ZK proofs',
			'downloadZkProofs' => 'Download proofs',
			'walletConnectionString' => 'Wallet Connection String',
			'walletConnectionStringDesc' => 'Please make sure to securely copy or export your wallet connection string. We do not store this information, and if lost, it cannot be recovered.',
			'export' => 'Export',
			'logout' => 'Log out',
			'exportAndLogout' => 'Export & log out',
			'exportWalletsDesc' => 'It looks like you have wallets linked to your account. Please download your wallet secrets before logging out.',
			'manageWallets' => 'Manage wallets',
			'roundDuration' => 'Round duration',
			'startAt' => ({required Object date}) => 'Starts at: ${date}',
			'loginAction' => 'Log in',
			'addPicture' => 'Add picture',
			'editPicture' => 'Edit picture',
			'exportKeys' => 'Export keys',
			'mutedUser' => 'Muted user',
			'unaccessibleContent' => 'Inaccessible content',
			'mutedUserDesc' => 'You have muted this user, consider unmuting to view this content',
			'commentHidden' => 'This comment is hidden',
			'upcoming' => 'Upcoming',
			'exportCredentials' => 'Export credentials',
			'loginToYakihonne' => 'Log in to Yakihonne',
			'loginBuiltOnNostr' => '✦ Built on Nostr',
			'loginTagline' => 'Your keys.\nYour voice.\nYour audience.',
			'loginPlatformDesc' => 'Yakihonne is a social client built on the Nostr protocol. No accounts. No servers holding your content. Just your key.',
			'loginFactSelfSovereign' => 'Self-sovereign identity',
			'loginFactLightning' => 'Lightning payments',
			'loginFactCensorshipResistant' => 'Censorship-resistant',
			'loginFactRelayRedundant' => 'Relay-redundant',
			'alreadyUser' => 'Already a user?',
			'createPoll' => 'Create poll',
			'gasStationTotal' => 'Gas station (total funded)',
			'gasStationRemaining' => 'Gas station (remaining balance)',
			'paste' => 'Paste',
			'manual' => 'Manual',
			'contacts' => 'Contacts',
			'typeManualDesc' => 'Type lightning Address, Lightning invoice or LNURL',
			'useValidPaymentRequest' => 'Please use valid payment request',
			'save' => 'Save',
			'saveImageGallery' => 'Image has been downloaded to your gallery',
			'errorSavingImage' => 'Error occured while downloading the image',
			'copyImageGallery' => 'Image has been copied to your Clipboard',
			'errorCopyImage' => 'Error occured while copying the image',
			'scan' => 'Scan',
			'invalidLightningAddress' => 'Invalid lightning address',
			'deleteAccountDesc' => 'You are about to delete your account, do you wish to proceed?',
			'paymentFailedInvoice' => 'Payment failed: check the validity of this invoice',
			'validSatsAmount' => 'Set a valid sats amount',
			'placeholder' => 'Placeholder',
			'inputFieldCustomization' => 'Input field customization',
			'addInputField' => 'Add input field',
			'addButton' => 'Add button',
			'selectImage' => 'Select image',
			'moveLeft' => 'Move left',
			'moveRight' => 'Move right',
			'buttonRequired' => 'There should be at least one button available',
			'missingInputDesc' => 'It looks like you\'re using one of the custom functions that requires an input field component without embedding one in your smart widget, please add an input field so the function works properly.',
			'countdown' => 'Countdown',
			'contentEndsAt' => 'Content ends at',
			'countdownTime' => 'Countdown time is mandatory',
			'contentEndsDate' => 'Content ends date is mandatory',
			'lnMandatory' => 'Lightning address is mandatory',
			'pubkeysMandatory' => 'At least one profile is mandatory',
			'buttonNoUrl' => 'Buttons urls are mandatory',
			'shareWidgetImage' => 'Share widget image',
			'inputField' => 'Input field',
			'noReplies' => 'No replies',
			'noVisibleReplies' => 'No visible replies',
			'spamRepliesHiddenHint' => 'Potential spam replies are hidden below.',
			'message' => 'Message',
			'chat' => 'Chat',
			'onlyLettersNumber' => 'Only letters & numbers allowed',
			'appCache' => 'App cache',
			'cachedData' => 'Cached data',
			'cachedMedia' => 'Cached media',
			'cacheCleared' => 'Cache has been cleared',
			'closeAppClearingCache' => 'It is preferable to restart the app upon clearing cache to ensure all changes take effect and the app runs smoothly',
			'appCacheNotice' => 'Your app cache is growing in size. To ensure smooth performance, it\'s recommended to clear old data.',
			'manageCache' => 'Manage cache',
			'filterByTime' => 'Filter by time',
			'allTime' => 'All time',
			'oneMonth' => '1 month',
			'threeMonths' => '3 months',
			'sixMonths' => '6 months',
			'oneYear' => '1 year',
			'defaultZapAmount' => 'Default zap amount',
			'oneTapZap' => 'Enable one tap zap',
			'verify' => 'Verify',
			'reset' => 'reset',
			'appCannotVerified' => 'App cannot be verified or invalid',
			'useValidAppUrl' => 'Use a valid app url',
			'app' => 'App',
			'userNotConnected' => 'User not connected',
			'userCannotSignEvent' => 'This user cannot sign events.',
			'invalidEvent' => 'Invalid event',
			'eventCannotBeSigned' => 'Event cannot be signed',
			'signEvent' => 'Sign event',
			'sign' => 'Sign',
			'signPublish' => 'Sign & publish',
			'signEventDes' => 'You are about to sign the following event',
			'enableAutomaticSigning' => 'Automatic signing',
			'tools' => 'Tools',
			'searchSmartWidgets' => 'Search for smart widgets',
			'noToolsAvailable' => 'No tools available',
			'underMaintenance' => 'Under maintenance',
			'smartWidgetMaintenance' => 'Smart Widget is down for maintenance. We\'re fixing it up and will have it back soon!',
			'mySavedTools' => 'My saved tools',
			'availableTools' => 'Available tools',
			'remove' => 'Remove',
			'youHaveNoTools' => 'You have no tools',
			'discoverTools' => 'Discover published tools to help you with your content creation',
			'addWidgetTools' => 'Add widget tools',
			'widgetSearch' => 'Widget search',
			'widgetSearchDesc' => 'searching for published smart widgets and what people made',
			'getInspired' => 'Get inspired',
			'getInspirtedDesc' => 'ask our AI to help you build your smart widget',
			'trySearch' => 'Try out different methods of searching',
			'typeForCommands' => 'Type / for commands',
			'loadMore' => 'Load more',
			'searchingFor' => ({required Object name}) => 'Search for: ${name}',
			'playground' => 'Playground',
			'typeKeywords' => 'Type keywords (ie: Keyword1, Keyword2..)',
			'enableGossip' => 'Gossip model',
			'enableGossipDesc' => 'Gossip model is disabled by default. You can enable it, in Settings, under Content moderation.',
			'enableExternalBrowser' => 'Use external browser',
			'restartAppTakeEffect' => 'Restart the app for the action to take effect',
			'tips' => 'Tips',
			'docs' => 'Docs',
			'tryMiniApp' => 'Try out your mini-app with hands-on, interactive testing.',
			'exploreOurRepos' => 'Explore our repos or check our Smart Widgets docs.',
			'bringAi' => 'We\'re bringing AI!',
			'bringAiDesc' => 'We\'re crafting an AI assistant to streamline your work with programmable widgets and mini-app development—keep an eye out!',
			'notesCount' => ({required Object number}) => '${number} note(s)',
			'mixedContentCount' => ({required Object number}) => '${number} content',
			'noApp' => 'No suited app can be found to open the exported file',
			'andMore' => ({required Object number}) => '& ${number} other(s)',
			'addFilter' => 'Add filter',
			'entitleFilter' => 'Entitle of filter',
			'includedWords' => 'Included words',
			'excludedWords' => 'Excluded words',
			'hideSensitiveContent' => 'Hide sensitive content',
			'mustIncludeThumbnail' => 'Must include thumbnail',
			'forArticles' => 'For articles',
			'forVideos' => 'For videos',
			'forCurations' => 'For curations',
			'articleMinWords' => 'Content minimum words count',
			'showOnlyArticleMedia' => 'Show only articles with media',
			'showOnlyNotesMedia' => 'Show only notes with media',
			'curationsType' => 'Curations type',
			'minItemCount' => 'Minimum items count',
			'addWord' => 'Add a proper word',
			'wordNotInIncluded' => 'Make sure the word is not in the included words',
			'wordNotInExcluded' => 'Make sure the word is not in the excluded words',
			'fieldRequired' => 'Field required',
			'filterAdded' => 'Filter has been added',
			'filterUpdated' => 'Filter has been updated',
			'filterDeleted' => 'Filter has been deleted',
			'filters' => 'Filters',
			'contentFeed' => 'Content feed',
			'communityFeed' => 'Community feed',
			'relaysFeed' => 'Relays feed',
			'marketplaceFeed' => 'Marketplace feed',
			'addYourFeed' => 'Add your preferred feed',
			'myList' => 'My list',
			'allFreeFeeds' => 'All free feeds',
			'noRelays' => 'No relays are present',
			'addRelays' => 'Add your relay list to enjoy a clean and custom feed',
			'adjustYourFeedList' => 'Adjust your feed list',
			'addRelayUrl' => 'Add relay url',
			'feedOptionEnabled' => 'At least one feed option should be enabled',
			'feedSetUpdate' => 'Feed set has been updated',
			'global' => 'Global',
			'fromNetwork' => 'From network',
			'top' => 'Top',
			'showFollowingList' => 'Your current feed is based on someone else\'s following list, start following people to tailor your feed on your preference',
			'from' => 'From',
			'to' => 'To',
			'dayMonthYear' => 'dd/MM/yyyy',
			'fromDateMessage' => '\'From\' date must be earlier than \'To\' date',
			'toDateMessage' => '\'To\' date must be later than \'From\' date',
			'noResults' => 'No results',
			'noResultsFilterMessage' => 'It looks like you\'re applying a custom filter, please adjust the parameters and dates to acquire more data',
			'noResultsNoFilterMessage' => 'Nothing was found, please change your content source or apply different filter params',
			'addToNotes' => 'Add to notes',
			'addToDiscover' => 'Add to discover',
			'shareRelayContent' => 'Share relay content',
			'shareRelayUrl' => 'Share relay URL',
			'basic' => 'Basic',
			'privateMessages' => 'Private messages',
			'pushNotifications' => 'Push notifications',
			'repliesView' => 'Replies view',
			'threadView' => 'Thread',
			'boxView' => 'Box',
			'viewAs' => 'View as',
			'feedSettings' => 'Feed settings',
			'appliedFilterDesc' => 'This note is hidden due to the current applied filter.',
			'showNote' => 'Show note',
			'allMedia' => 'All media',
			'searchInNostr' => 'Search in Nostr',
			'findPeopleContent' => 'Find people, notes & content',
			'activeService' => 'Active service',
			'regularServers' => 'Regular servers',
			'blossomServers' => 'BLOSSOM servers',
			'mirrorAllServer' => 'Mirror all servers',
			'mainServer' => 'Main server',
			'select' => 'Select',
			'noServerFound' => 'No server found',
			'serverExists' => 'Server already exists on your list',
			'invalidUrl' => 'Invalid url format',
			'serverPath' => 'Server path',
			'errorAddingBlossom' => 'Error occured while adding blossom server',
			'errorSelectBlossom' => 'Error occured while selecting blossom server',
			'errorDeleteBlossom' => 'Error occured while deleting blossom server',
			'wotConfig' => 'Web of trust configuration',
			'wot' => 'web of trust',
			'wotThreshold' => 'Web of trust threshold',
			'postActions' => 'Post actions',
			'enabledFor' => 'Enabled for',
			'dmRelayTitle' => 'Private messages relays are not configured!',
			'dmRelayDesc' => 'Update your relays list accordingly. ',
			'youFollow' => 'You follow',
			'quotaLimit' => 'You have exceeded your daily quota limit',
			'alwaysUseExternal' => 'Always use external wallet zaps',
			'alwaysUseExternalDesc' => 'Use an external Lightning wallet app instead of YakiHonne\'s built-in wallet for all zap transactions.',
			'unreachableExternalWallet' => 'Unreachable external wallet',
			'secureStorageDesc' => 'Your keys are stored securely on your device and never shared with us or anyone else.',
			'pubkeySharedDesc' => 'Safe to share - this identifies you on Nostr.',
			'privKeyDesc' => 'Keep private - backup securely to access your account elsewhere.',
			'settingsKeysDesc' => 'Manage your Nostr keys for network identity, event signing, and post authentication.',
			'settingsRelaysDesc' => 'Configure Nostr relay connections for storing and distributing events.',
			'settingsCustomizationDesc' => 'Personalize your YakiHonne feed display, gestures, previews, and preferences for better Nostr experience.',
			'settingsNotificationsDesc' => 'Control notifications for messages, mentions, reactions, and other Nostr events.',
			'settingsContentDesc' => 'Control content interactions, privacy settings, media handling, and messaging preferences on Nostr.',
			'settingsLanguageDesc' => 'Choose your preferred language for YakiHonne interface and content translation.',
			'settingsWalletDesc' => 'Connect and manage Bitcoin Lightning wallets for sending/receiving zaps with customizable amounts and external integration.',
			'settingsAppearanceDesc' => 'Customize YakiHonne\'s visual appearance to match your preferences and viewing comfort.',
			'settingsCacheDesc' => 'Manage app performance monitoring, error reporting, and storage optimization for smooth operation.',
			'addQuickRelayDesc' => 'Quickly add a new relay by entering its URL.',
			'fewerRelays' => 'Fewer stable relays = better performance and faster syncing.',
			'greenDotsDesc' => 'Green dots show active connections.',
			'redDotsDesc' => 'Red dots show offline relays.',
			'greyDotsDesc' => 'Grey dots show pending relays.',
			'homeFeedCustomDesc' => 'Choose reply display style (Box or Thread) and manage suggestion preferences for people, content, and interests.',
			'NewPostDesc' => 'Choose what happens when you long-press while creating posts (currently set to Note).',
			'profilePreviewDesc' => 'Show user profile previews when tapping usernames in your feed.',
			'collapseNoteDesc' => 'Automatically minimize long posts to keep your feed clean and readable.',
			'pushNotificationsDesc' => 'Get instant alerts on your device. Privacy-focused using secure FCM and APNS protocols',
			'privateMessagesDesc' => 'Get alerted for new direct messages and private conversations.',
			'followingDesc' => 'Get notified when people you follow post new content.',
			'mentionsDesc' => 'Get alerted when someone mentions you or replies to your posts.',
			'repostsDesc' => 'Get alerted when someone shares or reposts your content.',
			'reactionsDesc' => 'Get notified when some likes or react to your posts.',
			'zapDesc' => 'Get notified when you receive Bitcoin tips (zaps) on your posts.',
			'muteListDesc' => 'View and manage users you\'ve blocked from appearing in your feed.',
			'mediaUploaderDesc' => 'Choose which service uploads your images and media files.',
			'autoSignDesc' => 'Let mini apps publish notes, comments, reactions, reposts and polls without asking each time. Everything else, like your profile or follow list, always asks.',
			'miniAppMovedAway' => 'This other site can\'t use your account. Refresh to go back.',
			'gossipDesc' => 'Sophisticated relay management that automatically finds your followees\' posts across different relays while minimizing connections and adapting to offline relays.',
			'useExternalBrowsDesc' => 'Open links in your default browser app instead of the built-in browser.',
			'secureDmDesc' => 'Use the latest private messaging standard (NIP-17) with advanced encryption. Disable to use the older NIP-4 format for compatibility.',
			'wotConfigDesc' => 'A decentralized trust mechanism using social attestations to establish reputation within the Nostr protocol.',
			'appLangDesc' => 'Choose the language for YakiHonne\'s interface, menus, and buttons.',
			'contentLanguage' => 'Content language',
			'contentLangDesc' => 'Language used when translating notes and articles. Defaults to the app language.',
			'contentTransDesc' => 'Select translation service for posts in foreign languages.',
			'planDesc' => 'Your current translation plan tier and usage limits.',
			'manageWalletsDesc' => 'Add and organize your Lightning wallets for sending and receiving Bitcoin zaps on Nostr.',
			'defaultZapDesc' => 'Set the default Bitcoin amount (in sats) when sending quick zaps to posts.',
			'enableZapDesc' => 'One tap sends default amount instantly. Double tap opens zap options (amount, wallet, message). When disabled, double tap sends default amount.',
			'externalWalletDesc' => 'Use an external Lightning wallet app instead of YakiHonne\'s built-in wallet for all zap transactions.',
			'fontSizeDesc' => 'Adjust text size throughout the app for better readability - use the slider to make text larger or smaller.',
			'appThemeDesc' => 'Switch between light and dark mode to customize the app\'s visual appearance.',
			'crashlyticsDesc' => 'Anonymous crash reporting and app analytics to help improve performance and fix bugs. We use Umami analytics to improve your experience. Opt out anytime.',
			'showSuggDesc' => 'Display general content recommendations in your feed.',
			'showSuggPeople' => 'Show recommended users to follow based on your activity.',
			'showSuggContent' => 'Display recommended posts and articles in your feed.',
			'showSuggInterests' => 'Show topic and interest recommendations for discovery.',
			'striveToMake' => 'We strive to make the best out of Nostr, Support us below or send us your valuable feed: zap, dms, github.',
			'errorAmber' => 'You either rejected or you are already connected with amber',
			'useOneRelay' => 'You should at least leave one relay connected',
			'automaticPurge' => 'Automatic cache purge',
			'automaticPurgeDesc' => 'Auto-clear app cache when it reaches 2GB. Maintains performance and prevents excessive storage usage.',
			'customServices' => 'Custom services',
			'defaultServices' => 'Default services',
			'addService' => 'Add service',
			'customServicesDesc' => 'Available custom services added by you.',
			'urlRequired' => 'Url required',
			'serviceAdded' => 'Service has been added',
			'showRawEvent' => 'Show raw event',
			'rawEventData' => 'Raw event data',
			'copyRawEventData' => 'Raw event data was copied! 👏',
			'kind' => 'Kind',
			'shortNote' => 'Short note',
			'postedOnDate' => 'Posted on',
			'showMore' => '... show more',
			'accountDeleted' => 'This account has been deleted and can no longer be accessed.',
			'ok' => 'OK',
			'redeem' => 'Redeem',
			'redeemCode' => 'Redeem code',
			'redeemAndEarn' => 'Redeem & Earn',
			'redeemingFailed' => 'Redeeming failed',
			'redeemInProgress' => 'Redeeming code in progress...',
			'redeemCodeDesc' => 'Enter your code to redeem it',
			'missingCode' => 'Missing code',
			'missingPubkey' => 'Missing pubkey',
			'invalidPubkey' => 'Invalid pubkey',
			'missingLightningAddress' => 'Missing lightning address',
			'codeNotFound' => 'Code not found',
			'redeemCodeRequired' => 'Redeem code is required',
			'redeemCodeInvalid' => 'Redeem code is invalid',
			'codeBeingRedeemed' => 'Your code is being redeemed. If it doesn\'t complete successfully, please try again shortly.',
			'redeemCodeSuccess' => 'Code has been successfully redeemed',
			'redeemFailed' => 'Could not redeem the code, please try again later.',
			'codeAlreadyRedeemed' => 'Code has already been redeemed',
			'satsEarned' => ({required Object amount}) => '+${amount} sats earned.',
			'selectReceivingWallet' => 'Select receiving wallet',
			'redeemCodeMessage' => 'Claim free sats with YakiHonne redeemable codes — simply enter your code and boost your balance instantly.',
			'scanCode' => 'Scan code',
			'enterCode' => 'Enter code',
			'errorSharingMedia' => 'Error occured while sharing media',
			'open' => 'Open',
			'openUrl' => 'Open URL',
			'openUrlDesc' => ({required Object url}) => 'Do you want to open "${url}"?',
			'openUrlPrompt' => 'Open url prompt',
			'openUrlPromptDesc' => 'A safety prompt that displays the full URL before opening it in your browser.',
			'actionsPopups' => 'Actions popups',
			'actionsPopupsDesc' => 'Enable or disable popups for success, error, and information messages.',
			'waitingForNetwork' => 'Waiting for network...',
			'reconnecting' => 'Reconnecting...',
			'whatsNew' => 'What\'s new',
			'appCustom' => 'App custom',
			'poll' => 'Poll',
			'pendingEvents' => 'Pending events',
			'pendingEventsDesc' => 'Pending events are created while offline or with poor connection. They\'ll be automatically sent when your internet connection is restored.',
			'singleColumnFeed' => 'Single column feed',
			'singleColumnFeedDesc' => 'Show the home feed as a single wide column for better readability.',
			'waitingPayment' => 'Waiting for payment',
			'copyId' => 'Copy id',
			'idCopied' => 'Id was copied! 👏',
			'republish' => 'Republish',
			'useRelayRepublish' => 'You should at least choose one relay to republish to.',
			'republishSucces' => 'Event has been republished successfully!',
			'errorRepublishEvent' => 'Error occured while republishing event',
			'remoteSigner' => 'Remote signer',
			'amber' => 'Amber',
			'useUrlBunker' => 'Use the below URL to connect to your bunker',
			'or' => 'Or',
			'messagesDisabled' => 'Messages are disabled',
			'messagesDisabledDesc' => 'You are connected with a remote signer. Direct messages may contain large amounts of data and might not work properly. For the best experience, please use a local signer to enable direct messaging.',
			'sharedOn' => ({required Object date}) => 'Shared on ${date}',
			'shareAsImage' => 'Share as image',
			'viewOptions' => 'View options',
			'feedCustomization' => 'Feed customization',
			'defaultReaction' => 'Default reaction',
			'defaultReactionDesc' => 'Set a default reaction to react to posts.',
			'oneTapReaction' => 'Enable one tap reaction',
			'oneTapReactionDesc' => 'One tap react with the default reaction instantly. Double tap opens emojis list to choose from. When disabled, double tap sends default reaction',
			'sendingTo' => 'Sending to',
			'shareEmptyUsers' => 'Your followings list and friends will appear here for faster sharing experience',
			'publishOnly' => 'Publish only to',
			'protectedEvent' => 'Protected event',
			'protectedEventDesc' => 'A protected event is an event that only its author can republish. This keeps the content authentic and prevents others from copying or reissuing it.',
			'browseRelay' => 'Browse relay',
			'addFavorite' => 'Add favorite',
			'removeFavorite' => 'Remove favorite',
			'collections' => 'Collections',
			'online' => 'Online',
			'offline' => 'Offline',
			'network' => 'Network',
			'followedBy' => ({required Object number}) => 'Followed by ${number}',
			'favoredBy' => ({required Object number}) => 'Favored by ${number}',
			'requiredAuthentication' => 'Required authentication',
			'relayOrbits' => 'Relay orbits',
			'relayOrbitsDesc' => 'Browse and explore relay feeds',
			'people' => 'People',
			'youNotConnected' => 'You\'re not connected',
			'youNotConnectedDesc' => 'Log in to your account to browse your network relays',
			'checkingRelayConnectivity' => 'Checking relay connectivity',
			'unreachableRelay' => 'Unreachable relay',
			'engageWithUsers' => 'Engage to expand',
			'engageWithUsersDesc' => 'Engaging with more users helps you discover new relays and grow your relay list for a richer, more connected experience.',
			'loadingChatHistory' => 'Loading chat history...',
			'contentActionsOrder' => 'Content actions order',
			'contentActionsOrderDesc' => 'Easily rearrange your post interactions to match your preferred order.',
			'quotes' => 'Quotes',
			'eventLoading' => 'Event loading...',
			'loadMessages' => 'Load messages',
			'messagesNotLoaded' => 'Messages Not Loaded',
			'messagesNotLoadedDesc' => 'Messages are not loaded due to using a local remote signer, if you wish to load them, please click the button below.',
			'noteLoading' => 'Note loading...',
			'hideNonFollowedMedia' => 'Hide non-followed media',
			'hideNonFollowedMediaDesc' => 'Automatically hide images & videos from non-followed users until you tap to reveal.',
			'clickToView' => 'Click to view',
			'relayFeedListEmpty' => 'Relays feed list is empty',
			'relayFeedListEmptyDesc' => 'Add more relays to your list to enjoy a tailored feed.',
			'addRelay' => 'Add relays',
			'hiddenContent' => 'Hidden content',
			'hiddenContentDesc' => 'We\'ve hidden this content because you don\'t follow this account.',
			'enabledActions' => 'Enabled actions',
			'enabledActionsDesc' => 'No enabled actions available.',
			'fetchingNotificationEvent' => 'Fetching notification event',
			'notificationEventNotFound' => 'Notification event not found',
			'fiatCurrency' => 'Fiat currency',
			'fiatCurrencyDesc' => 'Convert sats into your selected fiat currency to better understand their value',
			'linkPreview' => 'Link preview',
			'linkPreviewDesc' => 'Toggle to display or hide previews for shared links in posts.',
			'muteThread' => 'Mute thread',
			'muteThreadDesc' => 'Your are about to mute the thread, do you wish to proceed?',
			'unmuteThread' => 'Unmute thread',
			'unmuteThreadDesc' => 'Your are about to unmute the thread, do you wish to proceed?',
			'threadMuted' => 'Thread has been muted',
			'threadUnmuted' => 'Thread has been unmuted',
			'noMutedEventsFound' => 'No muted events have been found.',
			'editCode' => 'Edit code',
			'previewCode' => 'Preview code',
			'liveCode' => 'Live code',
			'tag' => 'Tag',
			'quickConnectRelay' => 'Quick connect to relay',
			'exploreSearchRelays' => 'Explore search relays',
			'navigateToSearch' => 'Navigate & add active search relays',
			'errorSavingVideo' => 'Error occured while downloading the video',
			'saveVideoGallery' => 'Video has been downloaded to your gallery',
			'downloadingVideo' => 'Downloading video',
			'primaryColor' => 'Primary color',
			'primaryColorDesc' => 'Pick the accent color that shapes the app\'s overall mood and highlights key elements.',
			'single' => 'Single',
			'sets' => 'Sets',
			'selectFromRelaySets' => 'Select from your relay sets',
			'favoriteRelays' => 'Favorite relays',
			'favoriteRelaySets' => 'Favorite relay sets',
			'addRelaySet' => 'Add relay set',
			'updateRelaySet' => 'Update relay set',
			'relaySetCreated' => 'Relay set created',
			'errorOnCreatingRelaySet' => 'Error occured while creating relay set',
			'errorOnUpdatingRelaySet' => 'Error occured while updating relay set',
			'relaySetDeleted' => 'Relay set deleted',
			'errorDeletingRelaySet' => 'Error occured while deleting relay set',
			'relaysNumber' => ({required Object number}) => '${number} relays',
			'relaySetNotFound' => 'Relay set not found',
			'relaySetNotFoundDesc' => 'Relay set is missing or has been deleted.',
			'savedRelaySets' => 'Saved relay sets',
			'relaysets' => 'Relay sets',
			'relaySetListEmpty' => 'Relay set list is empty',
			'relaySetListEmptyDesc' => 'Create relay sets to organize your relays for different purposes and scenarios.',
			'favoriteRelaysFeed' => 'Favorite relays feed',
			'maxMentions' => 'Max mentions',
			'maxMentionsDesc' => 'Hide notifications from notes with more than 10 user mentions.',
			'media' => 'Media',
			'pinned' => 'Pinned',
			'pictures' => 'Pictures',
			'unpin' => 'Unpin',
			'pin' => 'Pin',
			'userPublishedPicture' => ({required Object name}) => '${name} published a picture',
			'userZappedYourPicture' => ({required Object name, required Object number}) => '${name} zapped your picture ${number} sats',
			'userReactedYourPicture' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to your picture',
			'userReactedPictureYouIn' => ({required Object name, required Object reaction}) => '${name} reacted ${reaction} to a picture you were mentioned in',
			'userRepliedYourPicture' => ({required Object name}) => '${name} replied to your picture',
			'userRepliedPictureYouIn' => ({required Object name}) => '${name} replied to a picture you were mentioned in',
			'userMentionedYouInPicture' => ({required Object name}) => '${name} mentioned you in a picture',
			'userCommentedYourPicture' => ({required Object name}) => '${name} commented on your picture',
			'userCommentedPictureYouIn' => ({required Object name}) => '${name} commented on a picture you were mentioned in',
			'userQuotedYourPicture' => ({required Object name}) => '${name} quoted your picture',
			'userQuotedPictureYouIn' => ({required Object name}) => '${name} quoted a picture you were mentioned in',
			'cameraPermission' => 'Either the app does not have permission to access the camera or there are no cameras available on this device.',
			'fetchingPicture' => 'Fetching picture...',
			'addDescription' => 'Add description...',
			'uploadingVideo' => 'Uploading video...',
			'uploadThumbnail' => 'Upload thumbnail',
			'chooseThumbnailVideo' => 'Choose a proper thumbnail for your video',
			'videoQuality' => 'Video quality',
			'originalMedia' => 'original:',
			'publishing' => 'Publishing...',
			'giveMeCatchyTitle' => 'Give me a catchy title',
			'autoPlay' => 'Enable video auto play',
			'autoPlayDesc' => 'Automatically play videos when you scroll through your feed.',
			'copyText' => 'Copy text',
			'errorSelectingMedia' => 'Error occured while selecting media',
			'fetchingUserOutboxRelays' => 'Fetching user outbox relays',
			'noMediaSelected' => 'No media selected',
			'memoOptional' => 'Memo (optional)',
			'payOrSwap' => 'Pay or Swap',
			'payOrSwapDesc' => 'Pay Lightning invoice or to lightning address',
			'claimed' => 'Claimed',
			'cashuWallet' => 'Cashu Wallet',
			'walletBalance' => 'Wallet Balance',
			'mintBalance' => 'Mint Balance',
			'mintHasBeenCopied' => 'Mint has been copied',
			'swap' => 'Swap',
			'swapTokens' => 'Swap tokens',
			'swapTokensDesc' => 'Swap tokens between mints',
			'swapFrom' => 'Swap from',
			'swapTo' => 'Swap to',
			'selectMint' => 'Select mint',
			'amount' => 'Amount',
			'cashuHistory' => 'Cashu History',
			'history' => 'History',
			'nutzaps' => 'Nutzaps',
			'recommended' => 'Recommended',
			'mints' => 'Mints',
			'swapModesMint' => 'Mint',
			'swapModesWallet' => 'Wallet',
			'redeemEcash' => 'Redeem eCash',
			'deposit' => 'Deposit',
			'redeemEcashDesc' => 'Redeem ecash tokens to your wallet',
			'depositDesc' => 'Mint new ecash tokens by depositing sats',
			'pasteToken' => 'Paste token',
			'scanToken' => 'Scan',
			'tokenDetails' => 'Token Details',
			_ => null,
		};
	}

	dynamic _flatMapFunction$3(String path) {
		return switch (path) {
			'issuingMint' => 'Issuing Mint',
			'proofs' => 'Proofs',
			'redeemToken' => 'Redeem Token',
			'invalidToken' => 'Invalid token',
			'tokenRedeemed' => 'Token redeemed successfully',
			'noMintsAvailable' => 'No mints available',
			'currencies' => 'Currencies',
			'nuts' => 'NUTs',
			'errorUpdatingMint' => 'Error occured while updating mints list',
			'active' => 'Active',
			'inactive' => 'Inactive',
			'addCashuWallet' => 'Add Cashu Wallet & start sending and receiving Ecash over nostr.',
			'mintUrl' => 'Mint URL',
			'mintUnavailable' => 'Mint you are trying to add is not available',
			'inactiveMints' => 'Inactive mints',
			'inactiveMintsDesc' => 'Inactive mints are mints that are not included in your wallet but still hold ecash in them.',
			'errorAddingMint' => 'Error occured while adding mint',
			'restoreWallet' => 'Restore wallet',
			'restoreWalletDesc' => 'Restore proofs of your wallet in this mint to save them on NOSTR',
			'seedPhraseLocallyOnly' => 'Your seed phrase is only used locally to derive your wallet keys.',
			'proofsRestored' => 'Proofs restored',
			'noProofsFound' => 'No proofs found',
			'errorRestoringProofs' => 'Error occured while restoring proofs',
			'invalidAmount' => 'Invalid amount',
			'broadcastingNew' => 'Broadcasting new tokens',
			'broadcastingSpent' => 'Broadcasting spending history',
			'finalizing' => 'Finalizing',
			'selectingTokens' => 'Selecting tokens',
			'requestingMeltQuote' => 'Requesting melt quote',
			'melting' => 'Melting',
			'requestingMintQuote' => 'Requesting mint quote',
			'minting' => 'Minting',
			'cantSwapWithWallet' => 'Can\'t swap directly with a lightning wallet destination. Please select a mint to swap between mints or use the \'to\' field to select a wallet destination.',
			'selectDestination' => 'Select destination',
			'internalWallets' => 'Internal wallets',
			'verifyToken' => 'Verify Token',
			'memo' => 'Memo',
			'payingInvoice' => 'Paying invoice',
			'addMint' => 'Add mint',
			'gettingMintInfo' => 'Getting mint info',
			'generatingInvoice' => 'Generating invoice',
			'checkPaymentStatus' => 'Check Payment Status',
			'paidNoteWaitingPayment' => 'Waiting for payment confirmation…',
			'paidNotePublishing' => 'Payment received — publishing your note…',
			'paidNoteSuccessTitle' => 'you\'re all set',
			'paidNoteNoExternalWallet' => 'no external wallet is available to complete this payment',
			'depositSuccess' => 'Deposit Succeeded',
			'sendEcash' => 'Send eCash',
			'sendEcashDesc' => 'Create and share a Cashu token',
			'insufficientFunds' => 'Insufficient funds',
			'copyToken' => 'Copy Token',
			'shareToken' => 'Share Token',
			'createToken' => 'Create Token',
			'eCash' => 'eCash',
			'noTokenCanBeFound' => 'No token can be found',
			'alreadySpent' => 'Already spent',
			'checkStatus' => 'Check Status',
			'deleteToken' => 'Delete Token',
			'deleteTokenDesc' => 'Are you sure you want to delete this token? This action cannot be undone.',
			'nutZap' => 'Nut Zap',
			'nutZapDesc' => 'Send sats to a user via Nostr',
			'syncData' => 'Sync',
			'checkingTokensValidity' => 'Checking tokens validity',
			'nutZapSent' => 'Nut Zap Sent',
			'noNutzapsFound' => 'No NutZaps found',
			'noNutzapsFoundDesc' => 'You haven\'t received any NutZaps yet.',
			'swapSuccessful' => 'Swap was Successful',
			'nutzapClaimedSuccessful' => 'NutZap Claimed Successfully',
			'initializing' => 'Initializing',
			'userNutZappedYou' => ({required Object name, required Object number}) => '${name} nut zapped you ${number} sats',
			'noteDeletedSuccessfully' => 'Note deleted successfully',
			'ecashCreated' => 'eCash Created',
			'toMint' => 'To Mint',
			'toLightning' => 'To Lightning',
			'payOrWithdraw' => 'Pay or Withdraw',
			'withdraw' => 'Withdraw',
			'ecash' => 'Ecash',
			'lightningNetwork' => 'Lightning Network',
			'lightningNetworkDesc' => 'Pay Lightning invoice or to lightning address',
			'info' => 'Info',
			'followPacks' => 'Follow packs',
			'followPacksDesc' => 'Explore and find packs to use on Nostr',
			'starterPacks' => 'Starter packs',
			'mediaPacks' => 'Media packs',
			'noPacksFound' => 'No packs found',
			'noPacksFoundDesc' => 'You haven\'t followed any packs yet.',
			'browsePack' => 'Browse pack',
			'inThisPack' => ({required Object number}) => 'In this pack (${number})',
			'community' => 'Community',
			'packCreated' => 'Pack created successfully',
			'errorOnCreatingPack' => 'Error occured while creating pack',
			'errorOnUpdatingPack' => 'Error occured while updating pack',
			'clonePack' => 'Clone pack',
			'addPack' => 'Add pack',
			'updatePack' => 'Update pack',
			'peopleCount' => ({required Object number}) => 'People (${number})',
			'peopleCountDesc' => 'Number of people in this pack',
			'packDeleted' => 'Pack deleted successfully',
			'errorDeletingEvent' => 'Error occured while deleting event',
			'packUpdated' => 'Pack updated successfully',
			'packCloned' => 'Pack cloned successfully',
			'deletePack' => 'Delete Pack',
			'deletePackDesc' => 'Are you sure you want to delete this pack? This action cannot be undone.',
			'starterPacksDesc' => 'Pick a pack and start your feed with content from its creators',
			'othersNumber' => ({required Object number}) => '+ ${number} others',
			'noPacksFoundSettingsDesc' => 'Add more follow packs to enjoy a tailored feed.',
			'deleteMessage' => 'Delete Message',
			'deleteMessageDesc' => 'Are you sure you want to delete this message? This action cannot be undone.',
			'errorDeletingMessage' => 'Error occured while deleting message',
			'messageDeleted' => 'Message deleted successfully',
			'relayAlreadyExists' => 'Relay already exists',
			'selected' => 'selected',
			'threadMutedDescription' => 'This note and its thread are muted, you won\'t get notifications or see new replies in your feed',
			'scheduleYourPost' => 'Schedule your post',
			'scheduleYourPostDesc' => 'Schedule your post to be published at a later time',
			'paidNoteScheduled' => 'Paid note scheduled',
			'noteScheduled' => 'Note scheduled',
			'published' => 'Published',
			'drafts' => 'Drafts',
			'scheduled' => 'Scheduled',
			'schedule' => 'Schedule',
			'scheduledOn' => ({required Object date}) => 'Scheduled on: ${date}',
			'deleteScheduledNote' => 'Delete Scheduled Note',
			'deleteScheduleNoteDesc' => 'Are you sure you want to delete this scheduled note? This action cannot be undone.',
			'reschedule' => 'Reschedule',
			'noScheduledNotesFound' => 'No scheduled notes found',
			'noScheduledNotesFoundDesc' => 'You haven\'t scheduled any notes yet.',
			'sharePack' => 'Share Pack',
			'errorSubmittingReview' => 'Error occured while submitting review',
			'reviewSubmitted' => 'Review submitted successfully',
			'reviews' => 'Reviews',
			'noReviews' => 'No reviews',
			'noReviewsDesc' => 'No reviews found',
			'writeReview' => 'Write review',
			'writeComment' => 'Write a comment...',
			'submitReview' => 'Submit Review',
			'loadingReviews' => 'Loading reviews',
			'reviewsCount' => ({required Object number}) => '(${number}) review(s) ',
			'requestCode' => 'Request code',
			'noInviteCodeFound' => 'No invite code found',
			'relayInviteCode' => 'Relay Invite Code',
			'codeCopiedToClipboard' => 'Code copied to clipboard',
			'joinRequestSent' => 'Join request sent',
			'errorJoiningRelay' => 'Error joining relay',
			'errorLeavingRelay' => 'Error leaving relay',
			'getInviteCode' => 'Get invite code',
			'joinRelayDesc' => 'Enter the invite code to join the relay',
			'autoTranslation' => 'Auto Translation',
			'autoTranslationDesc' => 'Automatically translate notes to your preferred language',
			'pending' => 'Pending',
			'sendGift' => 'Send gift',
			'sendGiftDesc' => 'Send sats as gifts, the receiver will get a notification to claim it',
			'chooseCover' => 'Choose cover',
			'giftSentSuccessfully' => 'Gift sent successfully!',
			'sats' => 'Sats',
			'writeMessageOptional' => 'Write a message (optional)',
			'refundWallet' => 'Refund wallet',
			'previous' => 'previous',
			'errorGeneratingBridgeInvoice' => 'Failed to generate invoice from gift bridge',
			'giftClaimedSuccessfully' => 'Gift claimed successfully!',
			'errorClaimingGift' => 'Error claiming gift. Please try again later.',
			'claimBefore' => 'Claim before',
			'expired' => 'Expired',
			'giftSent' => 'Gift sent',
			'youReceivedGift' => 'You received a gift',
			'enterLightningAddress' => 'Enter lightning address',
			'encryptionFailed' => 'Encryption failed',
			'refunded' => 'Refunded',
			'blossomManagement' => 'Blossom management',
			'blossomManagementDesc' => 'Your files across BLOSSOM servers',
			'blossomStorage' => 'Blossom storage',
			'manageBlossomContent' => 'Manage blossom content',
			'allServers' => 'All servers',
			'copyUrl' => 'Copy URL',
			'confirmDeleteMedia' => 'Are you sure you want to delete this media from the server?',
			'upload' => 'Upload',
			'deleteSuccessful' => 'Media deleted successfully',
			'deleteFailed' => 'Failed to delete media',
			'contentFound' => 'content found',
			'noContentFound' => 'no content found',
			'downloadFile' => 'Download file',
			'copyHash' => 'Copy hash',
			'mirror' => 'Mirror',
			'mirroring' => 'Mirroring media...',
			'mirrorSuccessful' => 'Media mirrored successfully',
			'mirrorFailed' => 'Failed to mirror media',
			'downloadSuccessful' => 'File downloaded successfully',
			'downloadFailed' => 'Failed to download file',
			'downloading' => 'Downloading file...',
			'noFileChosen' => 'No file chosen',
			'uploadFile' => 'Upload file',
			'servers' => 'Servers',
			'dragAndDropOrSelectFile' => 'Drag and drop or select a file',
			'uploadSuccessful' => 'File uploaded successfully',
			'uploadFailed' => 'Failed to upload file',
			'videoSelected' => 'Video selected',
			'mime' => 'MIME',
			'hashLabel' => 'Hash',
			'dateLabel' => 'Date',
			'sizeLabel' => 'Size',
			'mathEquation' => 'Math equation',
			'table' => 'table',
			'rows' => 'rows',
			'columns' => 'columns',
			'invalidEquation' => 'Invalid equation',
			'tagUser' => 'Tag a user',
			'exportPdf' => 'Export as PDF',
			'separator' => 'Separator',
			'privacyPolicies' => 'Privacy policies',
			'termsAndConditions' => 'Terms & conditions',
			'refundPolicy' => 'Refund policy',
			'premium' => 'Premium',
			'consumablePointsPerksDesc1' => 'Spend your points to unlock Basic or Premium subscription plans and their perks.',
			'consumablePointsPerksDesc2' => 'Cover the fee for a paid note with your points instead of paying in SATs.',
			'consumablePointsPerksDesc3' => 'Request a redeem code once you\'re eligible and cash it out to your lightning address.',
			'consumedPoints' => 'Consumed points',
			'relayListRequiredTitle' => 'Relay list required',
			'relayListRequiredDesc' => 'To update your profile, you need to set up a relay list first.',
			'goToRelaySettings' => 'Go to relay settings',
			'transactions' => 'Transactions',
			'joinRelay' => 'Join relay',
			'leaveRelay' => 'Leave relay',
			'inviteCode' => 'Invite code',
			'enterInviteCode' => 'Enter invite code',
			'repost' => 'Repost',
			'nestedReplies' => 'Nested replies',
			'nestedRepliesDesc' => 'Display note replies in a nested tree structure instead of a flat list.',
			'contentCards' => 'Content cards',
			'contentCardsDesc' => 'Wrap feed items in a bordered card. Available in fluid mode only.',
			'quote' => 'Quote',
			'appThemeMode' => 'Glass Mode',
			'appThemeModeDesc' => 'Enable glass theme for a frosted, translucent design.',
			'glassQuality' => 'Glass quality',
			'glassQualityDesc' => 'Higher quality looks richer but uses more GPU power.',
			'glassQualityPremium' => 'Premium',
			'glassQualityStandard' => 'Standard',
			'glassQualityMinimal' => 'Minimal',
			'switchToCashu' => 'Switch to Cashu',
			'switchToNwc' => 'Switch to NWC',
			'quickPost' => 'Quick post',
			'longForm' => 'Long-form',
			'photoOrClip' => 'Photo or clip',
			'smartEmbed' => 'Smart embed',
			'lightning' => 'Lightning',
			'subscription' => 'Subscription & Usage',
			'keep' => 'Keep',
			'settings_plan_period' => '/ month',
			'settings_payment_method_lightning' => 'Lightning',
			'settings_payment_method_card' => 'Card',
			'sub_current_plan' => 'Current plan',
			'sub_current' => 'Current plan',
			'sub_plan_label' => 'Plan',
			'sub_status_label' => 'Status',
			'sub_status_active' => 'Active',
			'sub_status_trial' => 'Trial',
			'sub_status_cancelling' => 'Cancelling',
			'sub_status_inactive' => 'Inactive',
			'sub_billing_details' => 'Billing details',
			'sub_next_renewal' => 'Next renewal',
			'sub_payment_method' => 'Payment method',
			'sub_last_payment' => 'Last payment',
			'sub_trial_active' => ({required Object date}) => 'Trial active — ends ${date}',
			'sub_ending_on' => ({required Object date}) => 'Subscription ending on ${date} — will revert to Free',
			'sub_pending_change' => 'Pending plan change',
			'sub_change_label' => 'Change',
			'sub_takes_effect' => 'Takes effect on',
			'sub_scheduled_on' => 'Scheduled on',
			'sub_cancel_change' => 'Cancel this change',
			'sub_cancel_change_success' => 'Pending plan change cancelled.',
			'sub_manage_plans' => 'Manage plans',
			'sub_switch' => 'Switch',
			'sub_note_lightning' => 'You can upgrade your plan or switch payment methods once your current billing cycle ends.',
			'sub_note_stripe' => 'Changing your payment method requires a cancellation of your current subscription.',
			'sub_actions' => 'Actions',
			'sub_upgrade_now' => 'Upgrade now',
			'sub_manage_subscription' => 'Manage subscription',
			'sub_manage_billing' => 'Manage billing',
			'sub_cancel' => 'Cancel subscription',
			'sub_cancel_confirm' => 'Yes, cancel',
			'sub_cancel_success' => 'Subscription will end at the current period.',
			'sub_resume' => 'Resume subscription',
			'sub_resume_success' => 'Subscription resumed successfully.',
			'sub_change_success' => 'Plan change scheduled for next cycle.',
			'sub_action_failed' => 'Action failed. Please try again.',
			'sub_payment_history' => 'Payment history',
			'sub_no_payments' => 'No payments recorded yet',
			'sub_load_error' => 'Failed to load subscription data. Please try again.',
			'sub_retry' => 'Retry',
			'sub_usage' => 'Usage',
			'sub_subscription_tab' => 'Subscription',
			'sub_usage_tab' => 'Usage',
			'sub_usage_unlimited' => 'Unlimited',
			'sub_usage_locked' => 'Locked',
			'sub_usage_upgrade_prompt' => 'Upgrade to unlock this feature',
			'usage_quota_exceeded' => 'Quota exceeded',
			'usage_quota_exceeded_renews' => ({required Object time}) => 'Quota exceeded — renews in ${time}',
			'usage_renews_days' => ({required Object count}) => '${count} days',
			'usage_renews_hours' => ({required Object count}) => '${count} hours',
			'usage_renews_soon' => 'moments',
			'usage_limit_reached_short' => 'Limit reached',
			'usage_upgrade' => 'Upgrade',
			'media_consumed_storage' => 'Consumed storage',
			'media_search_hint' => 'Search by hash, type or URL',
			'media_yakipro_server_action' => 'Add server',
			'trial_banner_label' => 'Free trial',
			'trial_banner_days_left' => ({required Object days}) => '${days} days left',
			'sub_usage_resets_in' => ({required Object time}) => 'Resets in ${time}',
			'sub_usage_resets_soon' => 'Resets soon',
			'sub_usage_load_error' => 'Could not load usage data',
			'sub_login_required' => 'Log in to view your subscription and usage details.',
			'sub_connect_required' => 'Connect to Yaki to view your subscription and usage details.',
			'sub_connect_btn' => 'Connect to Yaki',
			'sub_usage_period_daily' => 'daily',
			'sub_usage_period_monthly' => 'monthly',
			'pricing' => 'Pricing',
			'pricing_toggle_usd' => '\$ USD',
			'pricing_toggle_sats' => '⚡ Sats',
			'pricing_sats_period' => 'sats / month',
			'pricing_approx_usd' => ({required Object price}) => '≈ ${price} / month',
			'pricing_approx_sats' => ({required Object sats}) => '≈ ${sats} sats / month',
			'pricing_approx_sats_discount' => ({required Object sats}) => '≈ ${sats} sats / month · 10% off with ⚡',
			'pricing_plan_label' => ({required Object plan}) => '${plan} plan',
			'pricing_welcome_back' => 'WELCOME BACK,',
			'pricing_headline_1' => 'You\'re one plan away from',
			'pricing_headline_2' => 'owning your creative future.',
			'pricing_body' => 'Your keys, your content, your revenue. Join thousands of creators publishing on Nostr — censorship-resistant, Lightning-native, and fully yours.',
			'pricing_pill_no_commission' => 'No commission on earnings',
			'pricing_pill_cancel' => 'Cancel anytime',
			'pricing_pill_pay' => 'Pay in sats or fiat',
			'pricing_pill_sovereign' => 'Self-sovereign identity',
			'pricing_ln_discount_off' => 'Pay with Bitcoin Lightning and get 10% off any plan.',
			'pricing_ln_discount_on' => 'Sats prices already include a 10% Lightning discount.',
			'pricing_most_popular' => 'Most popular',
			'pricing_footer' => 'Cancel anytime from settings. Billed monthly.',
			'pricing_free_cta_downgrade' => 'Downgrade',
			'pricing_free_feature_classic_editor' => 'Classic editor',
			'pricing_free_feature_nostr_identity' => 'Nostr-native identity',
			'pricing_free_feature_points' => 'Pay notes & subscriptions with Yaki Points',
			'pricing_free_feature_publishing' => 'Articles & Notes publishing',
			'pricing_free_feature_storage' => '500 MB Blossom storage',
			'pricing_free_feature_translations' => 'Limited daily translations',
			'pricing_free_feature_wallet' => '1 YakiHonne wallet',
			'pricing_free_name' => 'Free',
			'pricing_free_price' => '\$0',
			'pricing_pay_lightning' => 'Pay with Lightning',
			'pricing_waiting' => 'Waiting for payment…',
			'pricing_cancel' => 'Cancel',
			'pricing_invoice_copied' => 'Invoice copied!',
			'pricing_payment_confirmed' => 'Payment confirmed!',
			'onboarding_title' => 'Choose your name',
			'onboarding_eyebrow' => 'Welcome aboard',
			'onboarding_heading' => 'Claim your name',
			'onboarding_desc' => 'Pick one name and we\'ll set up your profile link, your NIP-05 address and your Lightning address at once.',
			'onboarding_name_label' => 'Username',
			'onboarding_name_hint' => 'yourname',
			'onboarding_nostr_address' => 'NIP-05 address',
			'onboarding_lightning_address' => 'Lightning address',
			'onboarding_username_rules' => 'Usernames are lowercase, 3–30 characters, letters, numbers, _ and - only. They cannot be changed once set.',
			'onboarding_username_invalid' => 'Use 3–30 lowercase letters, numbers, _ or - only.',
			'onboarding_claim' => 'Claim my name',
			'onboarding_done_title' => 'You\'re all set',
			'onboarding_done_desc' => 'Your identity is ready across Yakihonne.',
			'onboarding_done_cta' => 'Continue',
			'onboarding_maybe_later' => 'Maybe later',
			'onboarding_override_nip05' => 'Replace the NIP-05 address on my Nostr profile',
			'onboarding_override_lud16' => 'Replace the Lightning address on my Nostr profile',
			'onboarding_override_both' => 'Replace the NIP-05 and Lightning addresses on my Nostr profile',
			'onboarding_override_desc' => ({required Object current}) => 'Your profile currently uses ${current}. Unchecking keeps your profile as it is — the name is still claimed on your account.',
			'onboarding_wallet_taken' => 'That name is already taken for a wallet. Try another one.',
			'onboarding_wallet_unreadable' => 'The wallet was set up but the response couldn\'t be read. Try again.',
			'onboarding_claim_failed' => 'That didn\'t go through. Try again.',
			'onboarding_status_available' => 'Available',
			'onboarding_status_taken' => 'Taken',
			'onboarding_status_already_set' => 'Already yours',
			'yakiNip05' => 'Yaki NIP-05',
			'yakiUsername' => 'Yaki username',
			'yakiNip05AlreadySet' => 'This address is already set on your Nostr profile.',
			'yakiNip05ChangeName' => 'Change name',
			'yakiNip05ReplaceWarning' => 'Claiming a new name replaces your current Yaki NIP-05 and updates your Nostr profile.',
			'yakiNip05ClaimAndUse' => 'Claim & use',
			'yakiNip05Revert' => 'Revert changes',
			'useConnectedWallet' => 'Link wallet',
			'pricing_plan_activated' => ({required Object plan}) => '${plan} plan activated',
			'pricing_renews' => ({required Object date}) => '· renews ${date}',
			'pricing_refreshing' => 'Refreshing your session…',
			'pricing_connection_lost' => 'Connection lost. Please refresh if payment was sent.',
			'pricing_error_checkout' => 'Failed to get checkout link. Please try again.',
			'pricing_restore_nothing' => 'Nothing to restore',
			'pricing_restore_other_account' => 'This purchase is already linked to another account. Sign in with that account to use it.',
			'pricing_restore_already_active' => 'Your subscription is already active.',
			'pricing_error_iap_already_active' => 'You already have an active subscription on this plan.',
			'pricing_error_iap_manage_in_other_app' => 'Your subscription was purchased in another app. Change or cancel it there first.',
			'pricing_error_restore_failed' => 'Couldn\'t restore purchases. Please check your connection and try again.',
			'pricing_error_validation' => 'We couldn\'t confirm your purchase. If you were charged, use Restore purchases or contact support.',
			'pricing_iap_switching_plan' => 'Confirming your new plan with the store. This can take a moment — no need to buy again.',
			'pricing_error_store' => 'The store couldn\'t complete the purchase. You have not been charged.',
			'pricing_error_product_unavailable' => 'This plan isn\'t available from the store right now. Please try again later.',
			'pricing_error_stripe_active' => 'You already have an active web subscription. Manage it from the web to switch plans.',
			'pricing_error_other_active' => 'You already have an active subscription. Manage or cancel it from Settings before paying here to avoid being charged twice.',
			'pricing_error_ln_not_configured' => 'Lightning payments are not configured.',
			'pricing_error_ln_fetch' => 'Failed to fetch Lightning address.',
			'pricing_error_ln_invalid' => 'Invalid Lightning address response.',
			'pricing_error_ln_invoice' => 'Failed to generate Lightning invoice.',
			'checkout_title' => 'Checkout',
			'checkout_processing' => 'Completing your purchase…',
			'checkout_processing_hint' => 'Keep this screen open — this usually takes a few seconds.',
			'checkout_order_summary' => 'Order summary',
			'checkout_plan' => 'Plan',
			'checkout_total' => 'Total',
			'checkout_method' => 'Payment method',
			'checkout_method_iap' => 'In-app purchase',
			'checkout_method_stripe' => 'Card',
			'checkout_method_ln' => 'Bitcoin Lightning',
			'checkout_failed' => 'Payment couldn\'t be completed',
			'checkout_retry' => 'Try again',
			'checkout_stripe_opened' => 'We opened checkout in your browser. Come back once you\'re done — your plan activates automatically.',
			'pricing_current_plan' => 'Current Plan',
			'pricing_upgrade_to_pro' => 'Upgrade to Premium',
			'pricing_cta_subscribe' => 'Subscribe',
			'paid_note_sheet_title' => 'This is paid content',
			'paid_note_sheet_body_subscribe' => 'Subscribe to Premium to stop seeing paid notes like this in your feed.',
			'paid_note_sheet_body_upgrade' => 'Upgrade to Premium to stop seeing paid notes like this in your feed.',
			'pricing_plan_creator_name' => 'Basic',
			'pricing_plan_creator_price' => '\$11.99',
			'pricing_plan_creator_cta' => 'Get Basic',
			'pricing_plan_creator_desc' => 'For writers who want to publish, monetize, and understand their audience.',
			'pricing_plan_pro_name' => 'Premium',
			'pricing_plan_pro_price' => '\$22.99',
			'pricing_plan_pro_cta' => 'Get Premium',
			'pricing_plan_pro_desc' => 'For serious creators who want AI in their corner and the full analytics picture.',
			'pricing_feature_unlimited_publishing' => 'Unlimited articles & notes publishing',
			'pricing_feature_nostr_identity' => 'Nostr-native identity (npub / nsec)',
			'pricing_feature_content_gating' => 'Premium content gating (NIP-63)',
			'pricing_feature_subscriber_mgmt' => 'Subscriber management',
			'pricing_feature_ln_paywall' => 'Lightning paywall — no commission',
			'pricing_feature_analytics_3m' => 'Creator Analytics — up to 3 months',
			'pricing_feature_storage_50' => '50 GB Blossom media storage',
			'pricing_feature_ai_writing' => 'AI Writing Assistant',
			'pricing_feature_second_reader' => 'Second Reader AI',
			'pricing_feature_energy_mapper' => 'Energy Mapper',
			'pricing_feature_everything_creator' => 'Everything in Basic',
			'pricing_feature_ai_writing_unlimited' => 'AI Writing Assistant — unlimited',
			'pricing_feature_second_reader_all' => 'Second Reader AI (all personas)',
			'pricing_feature_energy_mapper_full' => 'Energy Mapper — per-sentence emotion graph',
			'pricing_feature_diff_viewer' => 'Inline diff viewer — accept / reject changes',
			'pricing_feature_analytics_3y' => 'Analytics — up to 3 years of history',
			'pricing_feature_bar_drilldown' => 'Click-through bar drill-down per note/article',
			'pricing_feature_storage_100' => '100 GB Blossom media storage',
			'pricing_feature_early_access' => 'Early access to new features',
			'aiPanel_upgrade_title' => 'Premium AI Features',
			'aiPanel_feature1' => 'Chat with your article',
			'aiPanel_feature2' => 'AI writing suggestions',
			'aiPanel_feature3' => 'Second reader AI review',
			'ask_ai_title' => 'Ask AI',
			'ask_ai_placeholder' => 'Ask anything…',
			'ask_ai_empty_hint' => 'Ask me to improve your article, rewrite a section, add an introduction, adjust tone, or anything else.',
			'ask_ai_error' => 'Failed to get AI response',
			'ask_ai_prefill_fix' => ({required Object index, required Object comment}) => 'Fix paragraph ${index}: ${comment}',
			'ask_ai_review_changes' => ({required Object count}) => 'Review changes (${count})',
			'ask_ai_changes_applied' => 'Changes applied',
			'diff_viewer_title' => 'AI Suggestions',
			'diff_viewer_accept_all' => 'Accept all',
			'diff_viewer_reject_all' => 'Reject all',
			'diff_viewer_accept' => 'Accept',
			'diff_viewer_reject' => 'Reject',
			'diff_viewer_accepted' => 'Accepted',
			'diff_viewer_rejected' => 'Rejected',
			'ai_upsell_badge' => 'Premium',
			'ai_upsell_description' => 'Upgrade to Premium to unlock AI-powered article tools.',
			'ai_upsell_upgrade' => 'Upgrade to Premium',
			'energy_upsell_title' => 'Unlock Energy Mapper',
			'energy_mapper_title' => 'Energy Mapper',
			'energy_mapper_loading' => 'Analyzing...',
			'energy_mapper_empty' => 'No sentences could be analyzed. Try writing more content.',
			'energy_mapper_tap_hint' => 'Tap a dot or chip to explore',
			'energy_mapper_label_low' => 'Low',
			'energy_mapper_label_medium' => 'Medium',
			'energy_mapper_label_high' => 'High',
			'second_reader_title' => 'Second Reader',
			'second_reader_choose' => 'Choose a reader persona',
			'second_reader_loading' => 'Reading your article...',
			'second_reader_error' => 'Failed to analyze. Please try again.',
			'second_reader_min_words' => 'Article needs at least 50 words.',
			'second_reader_no_reactions' => 'No reactions from this persona.',
			'second_reader_last_used' => 'Last used',
			'second_reader_resolved' => ({required Object count}) => 'Resolved (${count})',
			'second_reader_paragraph' => ({required Object index}) => 'Paragraph ${index}',
			'second_reader_fixed_with_ai' => 'Fixed with AI',
			'second_reader_marked_read' => 'Marked as read',
			'second_reader_fix_with_ai' => 'Fix with AI',
			'second_reader_improve_with_ai' => 'Improve with AI',
			'second_reader_ignore' => 'Ignore',
			'second_reader_switch' => 'Switch',
			'editor_classic' => 'Classic',
			'editor_advanced' => 'Premium',
			'creator_subscribe' => 'Subscribe',
			'creator_payment_providers' => 'Payment providers',
			'creator_choose_gateway' => 'Choose a gateway to pay for your subscription',
			'creator_subscription_plans' => 'Subscription Plans',
			'creator_subscribe_now' => 'Subscribe Now',
			'creator_subscribe_error' => 'Could not initiate subscription',
			'creator_no_plans' => 'No subscription plans available',
			'creator_lightning_unavailable' => 'Lightning address not available',
			'creator_view_subscriptions' => 'View My Subscriptions',
			'creator_subscribed' => 'Subscribed',
			'creator_subscribe_per_interval' => ({required Object interval}) => '/ ${interval}',
			'loginWithGoogle' => 'Login with Google',
			'recoverWithGoogle' => 'Recover via Google',
			'retry' => 'Retry',
			'pomSignInWithGoogle' => 'Sign in with Google',
			'pomLoginDesc' => 'Sign in using your Google account via the Pomegranate protocol',
			'pomAuthenticating' => 'Authenticating with Google…',
			_ => null,
		};
	}

	dynamic _flatMapFunction$4(String path) {
		return switch (path) {
			'pomCheckingAccount' => 'Checking account…',
			'pomCreatingAccount' => 'Creating account…',
			'pomNewAccountTitle' => 'Save your private key',
			'pomSaveKeyDesc' => 'Your private key has been generated. Save it securely before creating your account.',
			'pomCreateAccount' => 'Create Account',
			'pomTokenExpired' => 'Google session expired. Please try again.',
			'pomAccountTimeout' => 'Account confirmation timed out. Please try again.',
			'pomRecoverTitle' => 'Recover Private Key',
			'pomRecoverDesc' => ({required Object threshold, required Object total}) => 'Connect to operator servers to recover your private key. You need ${threshold} of ${total} shards.',
			'pomRecoverShard' => 'Recover shard',
			'pomShardCollected' => 'Shard collected',
			'pomShardsProgress' => ({required Object collected, required Object threshold}) => '${collected}/${threshold} shards collected',
			'pomRecoverSuccess' => 'Private key recovered',
			'pomDownloadKey' => 'Download key',
			'pomUnlinkTitle' => 'Unlink account',
			'pomUnlinkIntro' => 'First recover your private key and copy it — you\'ll need it to sign back in after unlinking.',
			'pomUnlinkContinue' => 'I\'ve saved my key — continue',
			'pomUnlinkConfirmTitle' => 'Unlink this account?',
			'pomUnlinkConfirmDesc' => ({required Object host}) => 'Your account will be removed from ${host}. You\'ll be signed out and must sign back in with your private key.',
			'pomUnlinkConfirmAction' => 'Unlink',
			'pomUnlinkProgress' => 'Unlinking your account…',
			'pomUnlinkSuccess' => 'Account unlinked. You\'ve been signed out.',
			'pomUnlinkFailed' => 'Couldn\'t unlink your account. Please try again.',
			'pomKeyCopied' => 'Private key copied',
			'pomServerTitle' => 'Identity central',
			'pomServerDesc' => 'Your account lives on this central. You can use ours, another provider, or your own.',
			'pomServerDefault' => 'Default',
			'pomServerSuggested' => 'Suggested',
			'pomServerCustom' => 'Custom',
			'pomServerCustomHint' => 'https://auth.example.com',
			'pomServerInvalid' => 'Enter a valid https:// address',
			'pomServerChange' => 'Change',
			'pomFoundElsewhereTitle' => 'Choose your identity',
			'pomFoundElsewhereDesc' => 'This Google account already has identities set up. Connect to one of them, or create another.',
			'pomNotYou' => 'Not you?',
			'pomNotYouDesc' => 'Set up a different identity',
			'pomSearchingSetup' => 'Looking for an existing account…',
			'pomKeyChoiceTitle' => 'Choose your key',
			'pomKeyChoiceDesc' => 'This key is your Nostr identity. It is split across the operator servers so it can be recovered.',
			'pomKeyGenerate' => 'Generate a new key',
			'pomKeyGenerateDesc' => 'Recommended. Creates a brand new identity.',
			'pomKeyOwn' => 'Use my own key',
			'pomKeyOwnDesc' => 'Import an existing nsec or hex private key.',
			'pomKeyOwnHint' => 'nsec1… or 64-character hex',
			'pomKeyInvalid' => 'Not a valid nsec or hex private key',
			'pomKeyExistingWarning' => ({required Object count}) => 'This key already has a Nostr identity. Shards of it will be stored with ${count} operator servers.',
			'pomContinue' => 'Continue',
			'pomExportKey' => 'Export to file',
			'pomExportError' => 'Could not export the key',
			'pomAdvancedOptions' => 'Advanced options',
			'pomOperatorsTitle' => 'Operators',
			'pomOperatorsDesc' => 'Your key is split across these servers. None of them can use it alone, and you can recover it from any few of them.',
			'pomOperatorAddHint' => 'Add operator URL',
			'pomOperatorAdd' => 'Add',
			'pomOperatorRecommended' => 'Recommended',
			'pomOperatorInvalid' => 'Enter a valid https:// address',
			'pomOperatorDuplicate' => 'That operator is already in the list',
			'pomThresholdTitle' => 'Signing threshold',
			'pomThresholdDesc' => ({required Object total}) => 'of ${total} operators must agree to sign',
			'pomStepPreparingKey' => 'Preparing key',
			'pomStepSplittingSecret' => 'Splitting secret',
			'pomStepRegisteringCentral' => ({required Object host}) => 'Registering with ${host}',
			'pomStepRegisteringOperator' => ({required Object host}) => 'Registering with ${host}',
			'pomStepPublishingSetup' => 'Publishing setup',
			'pomStepConfirmingAccount' => 'Confirming account',
			'pomStepSigningIn' => 'Signing you in',
			'pomStepFindingAccount' => 'Looking for your account',
			'pomSettingUpTitle' => 'Setting up your account',
			'pomSigningInTitle' => 'Hang on there',
			'pomSetupFailedTitle' => 'Something went wrong',
			'pomWelcomeBack' => 'Welcome back',
			'googleManageTitle' => 'Manage Google sign-in',
			'googleManageDesc' => 'Recover your private key or unlink your account.',
			'googleManageRecover' => 'Recover',
			'googleManageRecoverDesc' => 'Reconstruct your private key from the shards held by operators.',
			'googleManageUnlink' => 'Unlink',
			'googleManageUnlinkDesc' => 'Remove this account from the central. Sign back in with your private key.',
			'pricing_restore_purchases' => 'Restore purchases',
			'pricing_manage_on_store' => 'Manage subscription',
			'pricing_web_managed' => 'You have an active subscription managed at yakihonne.com. Visit there to change or cancel your plan.',
			'sub_managed_via_web' => 'Your subscription is active.',
			'pricing_toggle_store' => '🛍️ Store',
			'pricing_toggle_points' => '🏆 Points',
			'pricing_points_period' => 'pts / month',
			'pricing_points_cost' => ({required Object points}) => '${points} points',
			'pricing_redeem_with_points' => 'Redeem with Points',
			'pricing_points_not_eligible' => 'Not enough points',
			'pricing_points_success' => 'Subscription activated with points',
			'settings_payment_method_points' => 'Points',
			'points_pay_with_points' => 'Pay with Points',
			'points_publish_success' => 'Note published with points',
			'points_insufficient' => 'Insufficient points',
			'points_insufficient_code' => 'Your available points are not enough to create a redeem code',
			'points_request_login' => 'Log in to your Yaki Chest to create a redeem code',
			'points_request_limit' => 'You\'ve reached the limit for creating redeem codes right now',
			'points_redeem_codes' => 'Redeem Codes',
			'points_request_code' => 'Request Code',
			'points_no_codes' => 'No codes yet',
			'points_code_redeemed' => 'Redeemed',
			'points_code_pending' => 'Pending',
			'points_code_use' => 'Use',
			'points_code_copy' => 'Copy',
			'points_code_unused' => 'unused',
			'points_code_used' => 'redeemed',
			'points_enter_lightning' => 'Enter lightning address to receive sats',
			'points_redeem_success' => 'Sats sent successfully',
			'points_request_success' => 'Code requested',
			'points_redeem_action' => 'Receive Sats',
			'points_ad_label' => 'Promoted',
			'points_redeem_error' => 'Failed to redeem code',
			'points_request_error' => 'Failed to request code',
			'skip' => 'Skip',
			'tourProfile' => 'Your identity, settings and connected accounts live here.',
			'tourFeedTitle' => 'Feed',
			'tourFeed' => 'Switch between your sources and customize what you see.',
			'tourSearch' => 'Find notes, profiles and topics instantly.',
			'tourHome' => 'Your main feed — notes and updates from people you follow.',
			'tourMedia' => 'Browse videos and media shared across the network.',
			'tourCreateTitle' => 'Create',
			'tourCreate' => 'Post a note, write an article, share media or build a widget.',
			'tourWallet' => 'Send and receive sats, and track your balance.',
			'tourMessagesTitle' => 'Messages',
			'tourMessages' => 'Chat privately with anyone on Nostr.',
			'tourNotifications' => 'Stay up to date with replies, zaps and mentions.',
			'newInYakihonne' => 'New in YakiHonne',
			'fluidModeTitle' => 'Fluid mode',
			'fluidModeDesc' => 'A new translucent look with bars that get out of the way as you scroll.',
			'aiToolsTitle' => 'AI tools & Premium',
			'aiToolsDesc' => 'Ask AI, Second Reader and Energy Mapper for your writing — plus creator subscriptions.',
			'redesignedNavTitle' => 'Redesigned navigation',
			'redesignedNavDesc' => 'A faster bottom bar with create always within reach.',
			'takeTheTour' => 'Take the tour',
			'maybeLater' => 'Maybe later',
			'tourDone' => 'Done',
			'register' => 'Register',
			'registrationClosed' => 'Registration closed',
			'nRegistered' => ({required Object number}) => '${number} registered',
			'youAreRegistered' => 'You\'re registered',
			'youAreRegisteredDesc' => 'You\'re all set. See you at the workshop!',
			'openWorkshopLink' => 'Open workshop link',
			'errorLoadingWorkshop' => 'Unable to load this workshop',
			'errorRegisteringWorkshop' => 'Registration failed, please try again',
			'creatorsSubscriptions' => 'Creators subscriptions',
			'creatorsSubscriptionsDesc' => 'Manage the paid subscriptions supporting your favorite creators, and review every invoice in one place.',
			'subscribedCreators' => 'Subscribed creators',
			'paidInvoices' => 'Paid invoices',
			'paidTo' => 'paid to',
			'manageBilling' => 'Manage billing',
			'endsOn' => ({required Object date}) => 'Ends ${date}',
			'paymentMethod' => 'Payment method',
			'subscriptionDate' => 'Subscription',
			'failed' => 'Failed',
			'creatorBillingPortalError' => 'Could not open the billing portal',
			'canceled' => 'Canceled',
			'pastDue' => 'Past due',
			'unpaid' => 'Unpaid',
			'incomplete' => 'Incomplete',
			'spamFilter' => 'Potential spam filter',
			'spamFilterDesc' => 'Collapse replies from authors that look like spam. You can always expand them.',
			'seePotentialSpams' => ({required Object count}) => 'See ${count} potential spams',
			'showSpamReplies' => 'Show potentially spam replies',
			'hideSpamReplies' => 'Hide potentially spam replies',
			'markAsSpam' => 'Mark as spam',
			'notSpam' => 'Not spam',
			'addZapGoal' => 'Add a zap goal',
			'zapGoalLabel' => 'Zap goal',
			'zapGoalHelp' => 'Set a target in sats and let people fund it with zaps.',
			'zapGoalAmount' => 'Goal amount',
			'zapGoalDescription' => 'What is this goal for?',
			'zapGoalEndDate' => 'Add an end date (optional)',
			'zapGoalUpgrade' => 'Upgrade to Basic or Premium to set a goal above 1,000,000 sats.',
			'zapGoalWalletRequired' => 'Add a Lightning address that supports Nostr zaps to create a goal.',
			'invalidZapGoal' => 'Enter a positive amount, a description, and a future end date if needed.',
			'replaceZapGoal' => 'Replace',
			'keepZapGoal' => 'Keep goal',
			'zapGoalWillRemove' => 'This goal will be removed when you publish. The sats you already received stay in your wallet.',
			'zapGoalWillReplace' => 'The new goal will replace this one when you publish.',
			'zapGoalReached' => 'Goal reached',
			'zapGoalUnverified' => 'Progress can’t be verified',
			'zapGoalEnds' => ({required Object date}) => 'Ends on ${date}',
			'zapGoalTally' => ({required Object received, required Object target}) => '${received} of ${target} sats',
			'contributeZapGoal' => 'Contribute',
			'customEmojis' => 'Custom emojis',
			'customEmojisDescription' => 'Emoji packs you can react and write with.',
			'standardEmojis' => 'Emojis',
			'emojiSingles' => 'Single emojis',
			'myEmojiPacks' => 'My packs',
			'newEmojiPacks' => 'New',
			'createEmojiPack' => 'Create a pack',
			'editEmojiPack' => 'Edit emoji pack',
			'deleteEmojiPack' => 'Delete emoji pack?',
			'deleteEmojiPackNotice' => 'This sends a deletion request. Relays may keep the pack and people who saved it may still see it.',
			'searchEmojiPacks' => 'Search emoji packs',
			'emojiPackSearchScope' => 'Search covers packs used by people you follow, the packs shown here and the nostr.wine relay.',
			'emojiPackCount' => ({required Object count}) => 'Emojis: ${count}',
			'emojiPackFollowingCount' => ({required Object count}) => 'People you follow: ${count}',
			'noEmojiPackFollows' => 'Follow people to see the emoji packs they use.',
			'noEmojiPacksFound' => 'No emoji packs found.',
			'noEmojiSearchResults' => 'No matching emojis.',
			'emojiPackName' => 'Pack name',
			'emojiPackAddImages' => 'Add images',
			'emojiShortcode' => 'Shortcode',
			'emojiPackTooManyImages' => 'A pack can contain up to 200 emojis.',
			'emojiPackValidation' => 'Enter a pack name and add at least one image. Use unique shortcodes with letters, numbers, hyphens or underscores.',
			'emojiPackImageError' => 'An image could not be prepared or uploaded. Each image must be 2 MB or smaller.',
			'emojiListUnavailable' => 'We couldn\'t load your emoji list, please try again.',
			'noCustomEmojis' => 'No custom emojis yet',
			'manageEmojiPacks' => 'Manage emoji packs',
			'emojiPackAddress' => 'Emoji pack address',
			'addEmojiPack' => 'Add emoji pack',
			'removeEmojiPack' => 'Remove emoji pack',
			'invalidEmojiPack' => 'Enter a valid Nostr emoji pack address.',
			'profileStatusLabel' => 'Status',
			'setProfileStatus' => 'Set status',
			'editProfileStatus' => 'Edit status',
			'clearProfileStatus' => 'Clear status',
			'invalidProfileStatus' => 'Enter a status of up to 100 characters and an HTTP or HTTPS link if needed.',
			'statusLink' => 'Link (optional)',
			'statusAddLink' => 'Add a link',
			'statusClearAfter' => 'Clear after',
			'statusNever' => 'Never',
			'statusOneHour' => '1 hour',
			'statusFourHours' => '4 hours',
			'statusOneDay' => '1 day',
			'statusOneWeek' => '1 week',
			'statusKeepExpiry' => 'Keep current expiry',
			'cmTitle' => 'Communities',
			'cmGroupChat' => 'Group chat',
			'cmYourTools' => 'Your tools',
			'cmGetYakiHonne' => 'Get YakiHonne',
			'cmPacksAndOrbits' => 'Packs and relay orbits',
			'cmTour' => 'Group chats with people who share your interests. A dot means there are new messages.',
			'cmNewDesc' => 'Group chats, threads and events with people who share your interests.',
			'cmSetHowTitle' => 'How community relays work',
			'cmSetHowHome' => 'Every community lives on one relay. The relay keeps its messages and decides who can read and post.',
			'cmSetHowJoin' => 'When you join a community, its relay is added for you. Leave all its communities and it goes away.',
			'cmSetHowBrowse' => 'Add a relay below to browse its communities in Discover, even before you join any of them.',
			'cmSetCreateTitle' => 'Where new communities are created',
			'cmSetCreateDesc' => 'New communities go to this relay if you can create there. You can still pick another one each time.',
			'cmSetFindTitle' => 'Find communities on more relays',
			'cmSetFindDesc' => 'Discover also shows communities from these relays. Adding a relay never joins you to anything.',
			'cmSetRelayHint' => 'Relay address',
			'cmSetRelayNoNames' => 'No communities to show yet',
			'cmSetRelayAdded' => 'Relay added',
			'cmSetRelayRemoved' => 'Relay removed',
			'cmSetRelayKnown' => 'You already have this relay',
			'cmSetRelayBad' => 'This isn\'t a relay address',
			'cmSetRelayNotSaved' => 'Your list couldn\'t be saved. Please try again.',
			'cmSetNotifTitle' => 'Notifications from communities',
			'cmSetNotifDesc' => 'Shown in your notifications, like replies to your notes. Muted communities stay silent.',
			'cmSetNotifEvery' => 'Every new message',
			'cmSetNotifEveryDesc' => 'Can be a lot in busy communities',
			'cmSetNotifMentions' => 'Only mentions and replies to me',
			'cmSetNotifOff' => 'Off',
			'cmSetNotifOffDesc' => 'You\'ll still see a dot on communities with new messages',
			'cmSetOwnTitle' => 'Relays of communities you\'re in',
			'cmSetOwnDesc' => 'Added automatically. To remove one, leave the communities that live on it.',
			'cmSetSignIn' => 'Sign in automatically',
			'cmSetSignInDesc' => 'Private communities here open without asking you first.',
			'cmSetReplied' => ({required Object name, required Object community}) => '${name} replied to you in ${community}',
			'cmSetMentioned' => ({required Object name, required Object community}) => '${name} mentioned you in ${community}',
			'cmSetWrote' => ({required Object name, required Object community}) => '${name} wrote in ${community}',
			'cmYours' => 'Your communities',
			'cmDiscover' => 'Discover',
			'cmPasteLink' => 'Paste a community link',
			'cmBadLink' => 'This isn\'t a community link',
			'cmFromFollows' => 'From people you follow',
			'cmNewest' => 'Newest',
			'cmPublic' => 'Public',
			'cmInviteOnly' => 'Invite only',
			'cmYouFollow' => ({required Object number}) => '${number} you follow',
			'cmMembersCount' => ({required Object number}) => '${number} members',
			'cmOneMember' => '1 member',
			'cmMembers' => 'Members',
			'cmAdmins' => 'Admins',
			'cmShowAll' => 'Show all',
			'cmJoin' => 'Join',
			'cmEmptyTitle' => 'You\'re not in a community yet',
			'cmEmptyDesc' => 'Find one in Discover, or paste a link someone sent you.',
			'cmFind' => 'Find communities',
			'cmNothingFound' => 'No communities found',
			'cmNotLoaded' => 'Your communities couldn\'t be loaded',
			'cmRelayOffline' => 'The relay isn\'t answering',
			'cmNotFound' => 'This community wasn\'t found',
			'cmLoginDesc' => 'Log in to see your communities and to join new ones.',
			'cmNoMessages' => 'No messages yet',
			'cmNewMessages' => 'New messages',
			'cmToday' => 'Today',
			'cmYesterday' => 'Yesterday',
			'cmPinnedOf' => ({required Object index, required Object total}) => 'Pinned ${index} of ${total}',
			'cmReplyingTo' => ({required Object name}) => 'Replying to ${name}',
			'cmChat' => 'Chat',
			'cmThreads' => 'Threads',
			'cmThread' => 'Thread',
			'cmNewThread' => 'New thread',
			'cmThreadTitle' => 'Title',
			'cmThreadText' => 'What do you want to talk about?',
			'cmReplyToThread' => 'Reply to the thread',
			'cmRepliesCount' => ({required Object number}) => '${number} replies',
			'cmOneReply' => '1 reply',
			'cmNoThreads' => 'No threads yet',
			'cmPost' => 'Post',
			'cmVisitor' => 'You\'re reading as a visitor.',
			'cmNeedsInvite' => 'Joining needs an invite code.',
			'cmInviteCode' => 'Invite code',
			'cmOnlyMembers' => 'Only members can read this community',
			'cmSubType' => 'Subscribers',
			'cmSubTypeDesc' => 'Only your paying subscribers can read and post. They join with their subscription.',
			'cmSubNeedsPlans' => 'You need subscription plans first. Create them in YakiPro.',
			'cmSubPlansNotLoaded' => 'Your plans couldn\'t be loaded. Tap to try again.',
			'cmSubRelayNo' => 'Doesn\'t work with subscriptions',
			'cmSubPlansNotUpdated' => 'Your community is made, but it isn\'t in your plans yet. Tap Create community to finish.',
			'cmSubOnly' => 'Subscribers only',
			'cmSubLockedTitle' => ({required Object name}) => 'This chat is for ${name}\'s subscribers',
			'cmSubLockedDesc' => ({required Object name}) => 'One subscription gives you all of ${name}\'s subscriber communities and premium posts. You can join right after paying.',
			'cmSubNoPrices' => 'No subscription plans available for this creator',
			'cmSubConnectHint' => 'Already subscribed? Connect to YakiHonne to join.',
			'cmSubActiveTitle' => ({required Object name}) => 'You\'re subscribed to ${name}',
			'cmSubActiveDesc' => 'Your subscription includes this community. Join to start reading and posting.',
			'cmSubJoin' => ({required Object name}) => 'Join ${name}',
			'cmSubJoining' => ({required Object name}) => 'Joining ${name}',
			'cmSubStepSubscription' => 'Checking your subscription',
			'cmSubStepInvite' => 'Getting your invite',
			'cmSubStepJoin' => 'Joining the community',
			'cmSubWaitingTitle' => 'You\'re on the list',
			'cmSubWaitingDesc' => ({required Object name}) => 'Your subscription is confirmed, but there are no invites ready right now. You\'ll be added the next time ${name} syncs in YakiPro.',
			'cmSubEnded' => ({required Object name}) => 'Your subscription to ${name} ended. Renew to stay in this community.',
			'cmSubEndedOn' => ({required Object name, required Object date}) => 'Your subscription to ${name} ended on ${date}. Renew to stay in this community.',
			'cmSubRenew' => 'Renew',
			'cmSubIncluded' => 'Included with your subscription',
			'cmSubIncludedPosts' => 'Premium notes, articles and media',
			'cmSubCommunity' => 'Community',
			'cmSubCheckingPayment' => 'Checking your payment',
			'cmSubNotActive' => 'Your subscription isn\'t active yet. Try again in a moment.',
			'cmSubContinue' => 'Continue',
			'cmSignInTitle' => ({required Object relay}) => 'Sign in to ${relay}?',
			'cmSignInDesc' => 'A private community on this relay needs you to sign in. You turned off automatic sign-in for this relay.',
			'cmNotNow' => 'Not now',
			'cmJoined' => 'You\'re in!',
			'cmJoinedNotSaved' => 'You\'re in! Your list will be saved when your relays answer.',
			'cmBadInvite' => 'This invite doesn\'t work. A code can only be used once.',
			'cmRemoved' => 'An admin removed you. Only an admin can add you back.',
			'cmNoAnswer' => 'The relay didn\'t answer. Please try again.',
			'cmRefused' => 'The relay refused this.',
			'cmSignInNeeded' => 'Sign in to this relay first',
			'cmLeave' => 'Leave',
			'cmLeaveTitle' => ({required Object name}) => 'Leave ${name}?',
			'cmLeaveDesc' => 'You can join again later if the community is public. Otherwise you\'ll need a new invite.',
			'cmLeft' => ({required Object name}) => 'You left ${name}',
			'cmLeftNotSaved' => 'You left. Your list will be saved when your relays answer.',
			'cmRemoveFromList' => 'Remove from my list',
			'cmRemoveFromListDesc' => 'The relay didn\'t answer. You can take the community off your list, but the relay may still count you as a member.',
			'cmCopyLink' => 'Copy link',
			'cmLinkCopied' => 'Link copied',
			'cmMuteTitle' => 'Mute',
			'cmMuteDesc' => 'No notifications and no dot',
			'cmAdmin' => 'Admin',
			'cmModerator' => 'Moderator',
			'cmDeleteTitle' => 'Delete this message?',
			'cmDeleteDesc' => 'It disappears for everyone in the community.',
			'cmMessageGone' => 'Message not available',
			'cmNotSent' => 'Not sent',
			'cmDiscard' => 'Discard',
			'cmPoll' => 'Poll',
			'cmPstAdd' => 'Add to chat',
			'cmPstMedia' => 'Photo or video',
			'cmPstNewPoll' => 'New poll',
			'cmPstQuestion' => 'Question',
			'cmPstOption' => ({required Object number}) => 'Option ${number}',
			'cmPstAddOption' => 'Add option',
			'cmPstMultiple' => 'Allow multiple answers',
			'cmPstEndsIn' => 'Ends in',
			'cmPstOneDay' => '1 day',
			'cmPstDays' => ({required Object number}) => '${number} days',
			'cmPstNoEnd' => 'No end date',
			'cmPstPostPoll' => 'Post poll',
			'cmPstVote' => 'Vote',
			'cmPstEnds' => ({required Object date}) => 'Ends ${date}',
			'cmPstEnded' => 'Ended',
			'cmPstNewEvent' => 'New event',
			'cmPstLocation' => 'Location (optional)',
			'cmPstDetails' => 'Details (optional)',
			'cmPstEventHint' => 'Members can answer Going, Maybe or Can\'t go. The event also shows in the Events tab.',
			'cmPstPickFuture' => 'Choose a time in the future.',
			'cmPstPostEvent' => 'Post event',
			'cmPstUpcoming' => 'Upcoming',
			'cmPstPast' => 'Past',
			'cmPstNoEvents' => 'No events yet',
			'cmPstAllDay' => 'All day',
			'cmPstGoing' => 'Going',
			'cmPstMaybe' => 'Maybe',
			'cmPstCantGo' => 'Can\'t go',
			'cmPstGoingCount' => ({required Object number}) => '${number} going',
			'cmPstNewGoal' => 'New zap goal',
			'cmPstPinGoal' => 'Pin above the chat',
			'cmPstGoalHint' => 'A community can run several goals at once. Zaps are counted from public relays, because the community relay doesn\'t accept zap receipts.',
			'cmPstCreateGoal' => 'Create goal',
			'cmPstPinFailed' => 'The goal was created, but it couldn\'t be pinned.',
			'cmEvent' => 'Event',
			'cmZapGoal' => 'Zap goal',
			'cmActionFailed' => 'That didn\'t work. Please try again.',
			'cmNoPosting' => 'This community doesn\'t accept this kind of post.',
			'cmYouPrefix' => ({required Object text}) => 'You: ${text}',
			'cmWidget' => 'Widget',
			'cmDeleteThreadTitle' => 'Delete this thread?',
			'cmLeaveRefusedDesc' => 'The relay refused, so you\'re still a member until an admin removes you. You can take it off your list.',
			'cmCreate' => 'Create',
			'cmCreateTitle' => 'Create a community',
			'cmStepBasics' => ({required Object index, required Object total}) => 'Step ${index} of ${total}: basics',
			'cmStepAccess' => ({required Object index, required Object total}) => 'Step ${index} of ${total}: access',
			'cmStepRelay' => ({required Object index, required Object total}) => 'Step ${index} of ${total}: relay',
			'cmStepReview' => ({required Object index, required Object total}) => 'Step ${index} of ${total}: review',
			'cmAddBanner' => 'Add a banner',
			'cmAbout' => 'About',
			'cmPicturesNote' => 'Pictures are uploaded to your media server, like your profile picture.',
			'cmPublicDesc' => 'Anyone can read and join.',
			'cmInviteOnlyDesc' => 'Anyone can read. Joining needs an invite link.',
			'cmRelayPremiumDesc' => 'YakiHonne\'s premium relay. Recommended.',
			'cmRelayFromYours' => 'From one of your communities.',
			'cmCheckPrivate' => 'Private communities',
			'cmCheckCanCreate' => 'You can create here',
			'cmCheckAsks' => 'The relay answers when you create',
			'cmCheckNeedsInvite' => 'Needs an invite to this relay',
			'cmCheckNeedsPlan' => 'Needs a paid plan',
			'cmCheckNoGroups' => 'No communities on this relay',
			'cmSeePlans' => 'See plans',
			'cmAccess' => 'Access',
			'cmRelay' => 'Relay',
			'cmMembersCanPost' => 'Members can post',
			'cmMembersCanPostList' => 'Messages, threads, polls, events, zap goals',
			'cmKeepOpen' => 'Keep the app open until it\'s done.',
			'cmCreateButton' => 'Create community',
			'cmCreated' => 'Your community is ready',
			'cmCreateStopped' => 'It stopped partway. Tap Create community to continue where it left off.',
			'cmCreateRefused' => 'This relay doesn\'t let you create a community.',
			'cmCopyInvite' => 'Copy an invite link',
			'cmInviteCopied' => 'Invite link copied. It works once.',
			'cmYourPlan' => 'Your plan',
			'cmUpgrade' => 'Upgrade',
			'cmManage' => 'Manage',
			'cmManageTitle' => 'Manage community',
			'cmInvites' => 'Invites',
			'cmPins' => 'Pins',
			'cmSaved' => 'Changes saved',
			'cmDeleteCommunity' => 'Delete community',
			'cmDeleteCommunityTitle' => ({required Object name}) => 'Delete ${name}?',
			'cmDeleteCommunityDesc' => 'It disappears for everyone, with all its messages. This can\'t be undone.',
			'cmCommunityDeleted' => 'Community deleted',
			'cmPolls' => 'Polls',
			'cmEvents' => 'Events',
			'cmZapGoals' => 'Zap goals',
			'cmReactions' => 'Reactions',
			'cmMembersOnly' => 'Members only',
			'cmMembersOnlyDesc' => 'Only members can read it. Change who can join in YakiPro.',
			'cmMakePublicTitle' => 'Make it public?',
			'cmMakePublicDesc' => 'Everyone will be able to read it, including older messages.',
			'cmMakePublic' => 'Make public',
			'cmAddPerson' => 'Add someone: name or npub',
			'cmAddTitle' => ({required Object name}) => 'Add ${name}?',
			'cmAddDesc' => 'They become a member right away.',
			'cmMemberAdded' => ({required Object name}) => '${name} is a member now',
			'cmAlreadyMember' => 'Already a member',
			'cmMakeAdmin' => 'Make admin',
			'cmMakeModerator' => 'Make moderator',
			'cmRemoveRole' => 'Remove role',
			'cmRemoveMember' => 'Remove from community',
			'cmMakeAdminTitle' => ({required Object name}) => 'Make ${name} an admin?',
			'cmMakeAdminDesc' => 'Admins can change roles, remove people and delete the community.',
			'cmRemoveMemberTitle' => ({required Object name}) => 'Remove ${name}?',
			'cmRemoveMemberDesc' => 'They can\'t come back with an invite. Someone who manages the community has to add them.',
			'cmMemberRemoved' => ({required Object name}) => '${name} was removed',
			'cmRoleChanged' => 'Role changed',
			'cmInvitesDesc' => 'Each link works once. Whoever opens it can join right away.',
			'cmNewLink' => 'New invite link',
			'cmCreatedOn' => ({required Object date}) => 'Created ${date}',
			'cmNoInvites' => 'No invite links yet',
			'cmInvitesPublic' => 'Anyone can join',
			'cmInvitesPublicDesc' => 'A public community doesn\'t need invites. To use them, change it to invite only in Access.',
			'cmInvitesFailed' => 'The invites couldn\'t be loaded',
			'cmNoPins' => 'Nothing is pinned',
			'cmNoPinsDesc' => 'Hold a message in the chat to pin it.',
			'cmUnpinned' => 'Unpinned',
			'cmNotAllowed' => 'You can\'t do this. Your role may have changed.',
			'premiumPostNotice' => 'Only your subscribers will see this post. Anyone who has the direct file link can still open the file.',
			'premiumMediaEmpty' => 'No premium pictures or videos yet from the creators you subscribe to',
			'cmMoveTitle' => 'This community may have moved',
			'cmMoveByAdmin' => ({required Object name, required Object relay}) => '${name}, an admin, lists it on ${relay}.',
			'cmMoveByAdmins' => ({required Object name, required Object relay}) => 'Several admins, including ${name}, list it on ${relay}.',
			'cmMoveByFollowed' => ({required Object name, required Object relay}) => '${name} and other people you follow list it on ${relay}.',
			'cmMoveIgnore' => 'Ignore',
			'cmMoveSwitch' => 'Switch',
			'cmMoveConfirmTitle' => ({required Object relay}) => 'Switch to ${relay}?',
			'cmMoveConfirmDesc' => ({required Object relay}) => 'It will replace ${relay} in your communities list. Older messages may not be there, and you may need to join again.',
			'cmMoveWarning' => 'It could also be a copy run by other people. Switch only if you trust it.',
			'cmMoveNotThere' => ({required Object relay}) => 'The community wasn\'t found on ${relay}. Nothing was changed.',
			'cmMoveSwitched' => ({required Object relay}) => 'You switched to ${relay}',
			'cmMoveNotSaved' => 'You switched. Your list will be saved when your relays answer.',
			'unpaidNotes' => 'Unpaid notes',
			'noUnpaidNotes' => 'You have no unpaid notes.',
			'yourNumbers' => 'Your numbers',
			'unfinished' => 'Unfinished',
			'picture' => 'picture',
			'rsMessages' => 'Messages',
			'rsContentDesc' => 'Where your posts are saved and where the app reads from.',
			'rsMessagesDesc' => 'Where people send you private messages.',
			'rsSearchDesc' => 'Where the app searches for people and posts.',
			'rsSavedNow' => 'Changes here are saved right away.',
			'rsContentSaving' => 'An address you type is saved right away, along with your other changes. Everything else waits for Save.',
			'rsAddHint' => 'Add a relay address',
			'rsBrowse' => 'Browse online relays',
			'rsBrowseSearch' => 'Browse search relays',
			'rsWaiting' => 'Waiting to be saved',
			_ => null,
		};
	}

	dynamic _flatMapFunction$5(String path) {
		return switch (path) {
			'rsNotConnected' => 'Not connected',
			'rsChecking' => 'Checking',
			'rsReadAndWrite' => 'Read and write',
			'rsWillAdd' => 'Will be added',
			'rsWillRemove' => 'Will be removed',
			'rsSaveChanges' => ({required Object count}) => 'Save changes (${count})',
			'rsLeaveTitle' => 'Leave without saving?',
			'rsLeaveDesc' => 'Your changes to your content relays will be lost.',
			'rsLeave' => 'Leave',
			'rsRead' => 'Read',
			'rsWrite' => 'Write',
			'rsKeepOne' => 'Keep reading or writing on. To stop using this relay, remove it.',
			'rsOpenFeed' => 'Open its feed',
			'rsDetails' => 'Relay details',
			'rsCopyAddress' => 'Copy address',
			'rsCopied' => 'Address copied',
			'rsNoMatch' => 'No relay matches your search',
			'rsUnreachable' => 'This relay can\'t be reached',
			'rsConnectedCount' => ({required Object count, required Object total}) => '${count} of ${total} connected',
			'accountStorageUnavailable' => 'Account storage could not be opened. Your accounts have not been changed.',
			'accountStorageLinuxHelp' => 'Unlock or start your system keyring, then try again.',
			'accountStorageSaveFailed' => 'Account changes could not be saved. Restart the app before trying again.',
			'accountStorageRecoveryTitle' => 'Your accounts need attention',
			'accountStorageRecoveryCorrupt' => 'The saved account data could not be read. Nothing was deleted.',
			'accountStorageRecoveryLegacy' => 'Account data was changed by another version or process. Choose which copy to keep.',
			'accountStorageRestoreBackup' => 'Restore previous saved accounts',
			'accountStorageKeepSaved' => 'Keep saved accounts',
			'accountStorageKeepLegacy' => 'Use the other account data',
			'accountStorageBackupMissing' => 'No valid previous backup is available.',
			'accountStorageRecoveryFailed' => 'Recovery could not be completed. Your account data was not changed.',
			'selectConversation' => 'Select a conversation',
			'selectContentToView' => 'Select something to open it here',
			'desktopPlay' => 'Play',
			'desktopPause' => 'Pause',
			'desktopResizePanes' => 'Resize panes',
			'desktopDensity' => 'Desktop density',
			'desktopDensityComfortable' => 'Comfortable',
			'desktopDensityCompact' => 'Compact',
			'desktopKnowPeople' => 'Know people',
			'desktopNetworkInterface' => 'Network interface',
			'desktopInterfaceAvailable' => 'Available',
			'desktopRelayConnections' => 'Relay connections',
			'desktopConnectionDetails' => 'Connection details',
			'desktopConnectionExplanation' => 'Interface availability does not guarantee internet access. Relay status shows whether each socket is open.',
			'desktopSocketOpen' => 'Socket open',
			'desktopSocketClosed' => 'Socket not open',
			'desktopSmartWidgetUnavailable' => 'Interactive signing is unavailable on this device. You can open the page in your browser.',
			'desktopPlaybackUnavailable' => 'Playback is unavailable in the app on this device.',
			'desktopGoogleSignInUnavailable' => 'Google sign-in is unavailable on Linux. Choose another sign-in method.',
			'desktopCameraUnavailable' => 'Camera capture is unavailable on this device. Choose a file instead.',
			'notifDigestTitle' => 'Best posts from people you follow',
			'notifDigestDesc' => 'Send me a short summary of popular posts from people I follow. You can turn this off at any time.',
			'notifNewsTitle' => 'YakiHonne news and offers',
			'notifNewsDesc' => 'Send me YakiHonne news, feature updates and Premium offers. You can turn this off at any time.',
			'notifTopicsTitle' => 'What else would you like to receive?',
			'notifTopicsDesc' => 'Choose only what you want. You can change this later in the notification settings.',
			'notifTurnOn' => 'Turn on',
			'pushRegistrationFailed' => 'Notifications can\'t reach this phone yet. YakiHonne will keep trying. Google Play services are needed.',
			_ => null,
		};
	}
}

