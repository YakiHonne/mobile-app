import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/common/community_links.dart';
import 'package:yakihonne/logic/community_room_cubit/community_timeline.dart';
import 'package:yakihonne/models/community_models.dart';

void main() {
  final group = GroupId('g', 'wss://groups.example');
  final alice = 'a' * 64;
  final bob = 'b' * 64;

  Event event(
    int id, {
    int kind = EventKind.CHAT_MESSAGE,
    String? pubkey,
    String content = '',
    List<List<String>> tags = const [],
  }) =>
      Event.partial(
        id: id.toRadixString(16).padLeft(64, '0'),
        pubkey: pubkey ?? alice,
        createdAt: 1000 + id,
        kind: kind,
        tags: [
          ['h', 'g'],
          ...tags,
        ],
        content: content,
      );

  Event reaction(int id, Event target, String content, {String? by}) => event(
        id,
        kind: EventKind.REACTION,
        pubkey: by ?? bob,
        content: content,
        tags: [
          ['e', target.id],
        ],
      );

  test('messages are newest first and arrive once', () {
    final timeline = CommunityTimeline();
    expect(timeline.add(event(1)), isTrue);
    expect(timeline.add(event(2)), isTrue);
    expect(timeline.add(event(1)), isFalse);
    expect(
      timeline.messages().map((m) => m.event.createdAt),
      [1002, 1001],
    );
    expect(timeline.oldest, 1001);
  });

  test('a deletion hides its message whichever comes first', () {
    final timeline = CommunityTimeline();
    final first = event(1);
    final second = event(2);
    final deletion = event(
      3,
      kind: EventKind.GROUP_DELETE_EVENT,
      tags: [
        ['e', first.id],
        ['e', second.id],
      ],
    );
    timeline.add(first);
    expect(timeline.add(deletion), isTrue);
    expect(timeline.add(second), isFalse);
    expect(timeline.messages(), isEmpty);
  });

  test('reactions count one per person and emoji', () {
    final timeline = CommunityTimeline();
    final message = event(1);
    timeline
      ..add(message)
      ..add(reaction(2, message, '🔥'))
      ..add(reaction(3, message, '🔥'))
      ..add(reaction(4, message, '🔥', by: alice))
      ..add(reaction(5, message, '+'));
    final reactions = timeline.messages().single.reactions;
    expect(
      {for (final r in reactions) r.emoji: r.count},
      {'🔥': 2, CommunityTimeline.heart: 1},
    );
  });

  test('a reply points at its parent and hides the quoted line', () {
    final timeline = CommunityTimeline();
    final parent = event(1);
    final reply = CommunityTimeline.reply(
      groupId: group,
      parent: parent,
      text: 'Looking now.\nSecond line',
    );
    expect(reply.content, startsWith('nostr:nevent1'));
    expect(reply.tags, [
      ['q', parent.id, 'wss://groups.example', alice],
      ['p', alice, 'wss://groups.example'],
    ]);

    final sent = event(2, content: reply.content, tags: reply.tags);
    final message = timeline.messageOf(sent);
    expect(message.parentId, parent.id);
    expect(message.parentPubkey, alice);
    expect(message.text, 'Looking now.\nSecond line');
  });

  test('people mentioned in the text get a p tag once', () {
    final npub = Nip19.encodePubkey(bob);
    expect(
      CommunityTimeline.mentionTags('hi nostr:$npub and nostr:$npub'),
      [
        ['p', bob],
      ],
    );
    expect(
      CommunityTimeline.mentionTags('hi nostr:$npub', author: bob),
      [
        ['p', bob],
      ],
    );
  });

  test('membership follows the relay lists', () {
    GroupInfo info({bool isSubscribers = false}) => GroupInfo(
          groupId: group,
          isPrivate: isSubscribers,
          isRestricted: isSubscribers,
          isClosed: isSubscribers,
        );
    CommunityMembership of({
      bool isSubscribers = false,
      List<String>? admins,
      List<String>? members,
      bool isInList = false,
      String? pubkey,
    }) =>
        communityMembershipOf(
          pubkey: pubkey ?? alice,
          info: info(isSubscribers: isSubscribers),
          admins: admins == null
              ? null
              : GroupAdmins(
                  groupId: group,
                  admins: [for (final a in admins) GroupAdmin(a, const [])],
                ),
          members: members == null
              ? null
              : GroupMembers(groupId: group, pubkeys: members),
          isInList: isInList,
        );

    expect(of(members: [alice]), CommunityMembership.member);
    expect(of(admins: [alice], members: [bob]), CommunityMembership.member);
    expect(of(members: [bob], isInList: true), CommunityMembership.visitor);
    expect(of(admins: [bob], isInList: true), CommunityMembership.member);
    expect(of(admins: [bob]), CommunityMembership.visitor);
    expect(
      of(isSubscribers: true, isInList: true),
      CommunityMembership.visitor,
    );
  });

  test('community links are read from every form', () {
    final naddr = GroupLink.encodeNaddr(group, 'c' * 64);
    for (final input in [
      naddr,
      'nostr:$naddr',
      communityWebLink(naddr),
      "groups.example'g",
      'groups.example’g',
    ]) {
      expect(parseCommunityLink(input)?.groupId, group, reason: input);
    }
    expect(
      parseCommunityLink('${communityWebLink(naddr)}?invite=x7')?.inviteCode,
      'x7',
    );
    expect(parseCommunityLink('https://yakihonne.com/article/abc'), isNull);
    expect(parseCommunityLink('hello'), isNull);
  });
}
