// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart' hide Visibility;
import 'package:matrix/matrix.dart';
// ignore: implementation_imports
import 'package:matrix/src/utils/markdown.dart';

/// MUQAM: a hat is a function a person plays in a MUQAM: Marketing in
/// Talqeen, Developer in Inscise. It is not a rank: who may invite, accept
/// requests and change settings stays with Matrix power levels.
///
/// Any member can make a hat or ask for one, and an owner approves it. A
/// person can wear several hats in one MUQAM.
///
/// Each hat also has a MUQAM of its own, for everyone who wears it anywhere:
/// Reem wears Marketing in Talqeen, so she is in the Marketing MUQAM with the
/// hat "Talqeen Marketing"; Ahmed wears Marketing in Inscise, so he is there
/// too as "Inscise Marketing".
///
/// State events on a MUQAM's Space:
///
/// - `community.wider.muqam.hats` (state key ""): the MUQAM's hats.
///   `{"hats": [{"id": "marketing", "name": "Marketing", "name_ar": "التسويق",
///   "about": "Campaigns and launches"}]}`
/// - `community.wider.muqam.worn` (state key `hat:<user id>`): the hats a
///   person wears, set by owners. `{"hats": ["marketing"], "decided_at": ms}`
/// - `community.wider.muqam.hat_ask` (state key `<user id>`): the hats a
///   person asks for, by name, new or not; set by that person.
///   `{"hats": ["Marketing"], "message": "…", "asked_at": ms}`
///
/// On a hat's own MUQAM (its card says `{"kind": "hat", "hat": "Marketing"}`):
///
/// - `community.wider.muqam.from` (state key `<user id>`): the MUQAM a person
///   wears the hat in, set by that person's app.
///   `{"muqam": [{"id": "!talqeen:server", "name": "Talqeen"}]}`
const muqamHatsEventType = 'community.wider.muqam.hats';
const muqamWornEventType = 'community.wider.muqam.worn';
const muqamHatAskEventType = 'community.wider.muqam.hat_ask';
const muqamFromEventType = 'community.wider.muqam.from';

/// On a MUQAM, keyed by a group's room id: the hats (by id) that open that
/// group. A group with hats is invite only; owners' apps invite whoever
/// wears one of its hats, and the wearer's app goes in.
const muqamHatGroupEventType = 'community.wider.muqam.hat_group';
const _muqamInfoEventType = 'community.wider.muqam.info';

/// Messages say which hat they were sent as, under this key.
const muqamMessageHatKey = 'community.wider.muqam.hat';

String _wornKey(String userId) => 'hat:$userId';

/// The id of a hat, from its name: "Data Science" → "data-science".
String muqamHatId(String name) {
  final id = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return id.isEmpty ? 'hat' : id;
}

/// The address of a hat's own MUQAM: #hat-marketing:server.
String muqamHatMuqamAlias(String hatName, String domain) {
  final id = muqamHatId(hatName);
  final ascii = RegExp(r'^[a-z0-9-]+$').hasMatch(id)
      ? id
      : id.codeUnits.map((c) => c.toRadixString(16)).join();
  return '#hat-$ascii:$domain';
}

bool _arabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

class MuqamHat {
  final String id;
  final String name;
  final String? nameAr;
  final String? about;
  final String? aboutAr;

  const MuqamHat({
    required this.id,
    required this.name,
    this.nameAr,
    this.about,
    this.aboutAr,
  });

  static MuqamHat? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    if (name is! String || name.trim().isEmpty) return null;
    // Hats from before hats were functions carried a power level.
    if (json.containsKey('level')) return null;
    String? text(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    return MuqamHat(
      id: text('id') ?? muqamHatId(name),
      name: name.trim(),
      nameAr: text('name_ar'),
      about: text('about'),
      aboutAr: text('about_ar'),
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'name_ar': ?nameAr,
    'about': ?about,
    'about_ar': ?aboutAr,
  };

  /// The hat's name in the app's language.
  String localizedName(BuildContext context) =>
      _arabic(context) ? nameAr ?? name : name;

  /// What the hat is for, in the app's language.
  String? localizedAbout(BuildContext context) =>
      _arabic(context) ? aboutAr ?? about : about;
}

/// The hat a message was sent as, as the message carries it.
class MuqamMessageHat {
  final String name;
  final String? nameAr;

  const MuqamMessageHat({required this.name, this.nameAr});

  static MuqamMessageHat? of(Event event) {
    final json = event.content[muqamMessageHatKey];
    if (json is! Map) return null;
    final name = json['name'], nameAr = json['name_ar'];
    if (name is! String || name.isEmpty) return null;
    return MuqamMessageHat(
      name: name,
      nameAr: nameAr is String && nameAr.isNotEmpty ? nameAr : null,
    );
  }

  static Map<String, Object> contentFor(MuqamHat hat) => {
    'id': hat.id,
    'name': hat.name,
    'name_ar': ?hat.nameAr,
  };

  String localizedName(BuildContext context) =>
      _arabic(context) ? nameAr ?? name : name;
}

/// Hats someone asked for, by name, and when.
class MuqamHatAsk {
  final String userId;
  final List<String> hats;
  final String? message;
  final DateTime askedAt;

  const MuqamHatAsk({
    required this.userId,
    required this.hats,
    required this.askedAt,
    this.message,
  });
}

extension MuqamHatsRoom on Room {
  Map<String, Object?>? get _info => getState(_muqamInfoEventType)?.content;

  /// For a hat's own MUQAM: the hat's name ("Marketing").
  String? get muqamHatMuqamName {
    final info = _info;
    final hat = info?['hat'];
    return info?['kind'] == 'hat' && hat is String && hat.isNotEmpty
        ? hat
        : null;
  }

  /// The hats of this MUQAM (this room must be the MUQAM's Space).
  List<MuqamHat> get muqamHatList {
    final list = getState(muqamHatsEventType)?.content['hats'];
    if (list is! List) return const [];
    final hats = <MuqamHat>[];
    for (final hat in list.map(MuqamHat.fromJson).nonNulls) {
      if (hats.any((h) => h.id == hat.id)) continue;
      hats.add(hat);
    }
    return hats;
  }

  /// The MUQAM this room belongs to: itself if it is a Space, otherwise a
  /// joined Space that holds it.
  Room? get muqam {
    if (isSpace) return this;
    if (isDirectChat) return null;
    final parentIds = {
      ...spaceParents.map((p) => p.roomId).nonNulls,
      ...client.rooms
          .where((r) => r.isSpace && r.spaceChildren.any((c) => c.roomId == id))
          .map((r) => r.id),
    };
    final parents = parentIds
        .map(client.getRoomById)
        .nonNulls
        .where((r) => r.isSpace && r.membership == Membership.join)
        .toList();
    return parents.firstWhereOrNull(
          (r) => r.muqamHatList.isNotEmpty || r.muqamHatMuqamName != null,
        ) ??
        parents.firstOrNull;
  }

  /// The hats this person wears in the MUQAM of this room. In a hat's own
  /// MUQAM, these are "Talqeen Marketing": one for each MUQAM they come from.
  List<MuqamHat> muqamHatsOf(String userId) {
    final muqam = this.muqam;
    if (muqam == null) return const [];
    final hatName = muqam.muqamHatMuqamName;
    if (hatName != null) {
      final from = muqam.getState(muqamFromEventType, userId)?.content['muqam'];
      if (from is! List) return const [];
      return [
        for (final m in from.whereType<Map>())
          if (m['name'] is String)
            MuqamHat(
              id: 'from:${m['id']}',
              name: '${m['name']} $hatName',
              nameAr: '$hatName ${m['name']}',
            ),
      ];
    }
    final ids = muqam._wornIds(userId);
    return muqam.muqamHatList.where((h) => ids.contains(h.id)).toList();
  }

  /// The hats you wear in the MUQAM of this room.
  List<MuqamHat> get muqamMyHats {
    final userId = client.userID;
    return userId == null ? const [] : muqamHatsOf(userId);
  }

  Set<String> _wornIds(String userId) {
    final list = getState(
      muqamWornEventType,
      _wornKey(userId),
    )?.content['hats'];
    return list is List ? list.whereType<String>().toSet() : const {};
  }

  DateTime? _decidedAt(String userId) {
    final at = getState(
      muqamWornEventType,
      _wornKey(userId),
    )?.content['decided_at'];
    return at is int ? DateTime.fromMillisecondsSinceEpoch(at) : null;
  }

  /// What this person asked for in this MUQAM, while no owner has decided.
  MuqamHatAsk? muqamHatAskOf(String userId) {
    final content = getState(muqamHatAskEventType, userId)?.content;
    final hats = content?['hats'];
    final at = content?['asked_at'];
    if (hats is! List || at is! int) return null;
    final asked = hats
        .whereType<String>()
        .map((h) => h.trim())
        .where((h) => h.isNotEmpty)
        .toList();
    if (asked.isEmpty) return null;
    final askedAt = DateTime.fromMillisecondsSinceEpoch(at);
    final decidedAt = _decidedAt(userId);
    if (decidedAt != null && !decidedAt.isBefore(askedAt)) return null;
    final message = content?['message'];
    return MuqamHatAsk(
      userId: userId,
      hats: asked,
      askedAt: askedAt,
      message: message is String && message.trim().isNotEmpty ? message : null,
    );
  }

  /// Every ask in this MUQAM that waits for an owner, from people inside.
  List<MuqamHatAsk> get muqamHatAsks {
    final inside = getParticipants([Membership.join]).map((u) => u.id).toSet();
    return [
      for (final userId in states[muqamHatAskEventType]?.keys ?? <String>[])
        if (inside.contains(userId)) ?muqamHatAskOf(userId),
    ];
  }

  /// The hat in this MUQAM with this name, if there is one.
  MuqamHat? muqamHatNamed(String name) {
    final id = muqamHatId(name);
    return muqamHatList.firstWhereOrNull(
      (h) => h.id == id || muqamHatId(h.name) == id,
    );
  }

  /// Whether you may approve hats in this MUQAM.
  bool get canGiveMuqamHats =>
      canChangeStateEvent(muqamWornEventType) &&
      canChangeStateEvent(muqamHatsEventType);

  /// Owners need members to be able to ask for hats: the ask is a state
  /// event the member sends. Sets the power levels for that once.
  Future<void> ensureMuqamHatPowers() async {
    final content = Map<String, Object?>.from(
      getState(EventTypes.RoomPowerLevels)?.content ?? {},
    );
    final events = Map<String, Object?>.from((content['events'] as Map?) ?? {});
    final wanted = {
      muqamHatAskEventType: 0,
      muqamWornEventType: 50,
      muqamHatsEventType: 50,
    };
    if (wanted.entries.every((e) => events[e.key] == e.value)) return;
    if (!canChangeStateEvent(EventTypes.RoomPowerLevels)) return;
    events.addAll(wanted);
    content['events'] = events;
    await client.setRoomStateWithKey(
      id,
      EventTypes.RoomPowerLevels,
      '',
      content,
    );
  }

  /// Saves the hats of this MUQAM.
  Future<void> setMuqamHatList(List<MuqamHat> hats) async {
    await ensureMuqamHatPowers();
    await client.setRoomStateWithKey(id, muqamHatsEventType, '', {
      'hats': hats.map((h) => h.toJson()).toList(),
    });
  }

  /// Gives this person exactly these hats, and answers any ask they made.
  /// Hats named here that the MUQAM does not have yet are added to it. Each
  /// hat's own MUQAM is made if it does not exist; the person's app takes
  /// them into it.
  /// The hats (by id) that open a group in this MUQAM. Empty: the group is
  /// for everyone in the MUQAM.
  List<String> muqamHatsForGroup(String groupId) =>
      (getState(muqamHatGroupEventType, groupId)?.content['hats'] as List?)
          ?.whereType<String>()
          .toList() ??
      const [];

  /// Groups in this MUQAM that hats open: group id → hat ids.
  Map<String, List<String>> get muqamHatGroups => {
    for (final groupId
        in (states[muqamHatGroupEventType]?.keys ?? const <String>[]))
      if (muqamHatsForGroup(groupId).isNotEmpty)
        groupId: muqamHatsForGroup(groupId),
  };

  /// Whether one of this person's hats opens the group.
  bool muqamHatOpensGroup(String userId, String groupId) {
    final hats = muqamHatsForGroup(groupId);
    return hats.isNotEmpty &&
        muqamHatsOf(userId).any((h) => hats.contains(h.id));
  }

  /// Owners: which hats open a group. With hats, the group becomes invite
  /// only and everyone wearing one of them is invited. With none, it is open
  /// to everyone in the MUQAM again.
  Future<void> setMuqamGroupHats(String groupId, List<String> hatIds) async {
    await client.setRoomStateWithKey(id, muqamHatGroupEventType, groupId, {
      'hats': hatIds,
    });
    final group = client.getRoomById(groupId);
    if (group == null || group.membership != Membership.join) return;
    if (hatIds.isEmpty) {
      await client.setRoomStateWithKey(groupId, EventTypes.RoomJoinRules, '', {
        'join_rule': 'restricted',
        'allow': [
          {'type': 'm.room_membership', 'room_id': id},
        ],
      });
      return;
    }
    await client.setRoomStateWithKey(groupId, EventTypes.RoomJoinRules, '', {
      'join_rule': 'invite',
    });
    final groups = {groupId: hatIds};
    for (final key in states[muqamWornEventType]?.keys ?? const <String>[]) {
      if (!key.startsWith('hat:')) continue;
      final userId = key.substring(4);
      await _openMuqamHatGroups(
        userId,
        muqamHatsOf(userId).map((h) => h.id).toSet(),
        groups,
      );
    }
  }

  /// Invites a person to this group and to the MUQAM it sits in (and the
  /// MUQAM that one sits in), so a group invite never leaves someone in a
  /// group without its MUQAM. Their app goes into the MUQAM by itself.
  Future<void> inviteIntoMuqam(String userId) async {
    await invite(userId);
    var parents = spaceParents.map((p) => p.roomId).nonNulls.toList();
    final seen = <String>{id};
    for (var depth = 0; depth < 3 && parents.isNotEmpty; depth++) {
      final next = <String>[];
      for (final parentId in parents) {
        if (!seen.add(parentId)) continue;
        final space = client.getRoomById(parentId);
        if (space == null ||
            !space.isSpace ||
            space.membership != Membership.join) {
          continue;
        }
        final membership = space
            .getState(EventTypes.RoomMember, userId)
            ?.content
            .tryGet<String>('membership');
        if (membership == 'join') continue;
        if (membership != 'invite' && space.canInvite) {
          try {
            await space.invite(userId);
          } catch (e) {
            Logs().w('MUQAM: could not invite $userId to $parentId', e);
          }
        }
        next.addAll(space.spaceParents.map((p) => p.roomId).nonNulls);
      }
      parents = next;
    }
  }

  /// Owners: invites a person to the groups their hats open, and takes them
  /// out of the ones their hats no longer open.
  Future<void> _openMuqamHatGroups(
    String userId,
    Set<String> worn,
    Map<String, List<String>> groups,
  ) async {
    for (final MapEntry(key: groupId, value: hats) in groups.entries) {
      final group = client.getRoomById(groupId);
      if (group == null || group.membership != Membership.join) continue;
      final opens = hats.any(worn.contains);
      final membership = group
          .getState(EventTypes.RoomMember, userId)
          ?.content
          .tryGet<String>('membership');
      final inside = membership == 'join' || membership == 'invite';
      try {
        if (opens && !inside) {
          await group.invite(userId);
        } else if (!opens &&
            inside &&
            group.getPowerLevelByUserId(userId).level < 50) {
          await group.kick(userId);
        }
      } catch (e) {
        Logs().w('MUQAM: could not open $groupId for $userId', e);
      }
    }
  }

  Future<void> setMuqamHatsWorn(String userId, Iterable<String> names) async {
    await ensureMuqamHatPowers();
    final hats = [...muqamHatList];
    final ids = <String>{};
    for (final name in names) {
      final hat =
          muqamHatNamed(name) ??
          hats.firstWhereOrNull((h) => h.id == muqamHatId(name));
      if (hat != null) {
        ids.add(hat.id);
        continue;
      }
      final added = MuqamHat(id: muqamHatId(name), name: name.trim());
      hats.add(added);
      ids.add(added.id);
    }
    if (hats.length != muqamHatList.length) {
      await client.setRoomStateWithKey(id, muqamHatsEventType, '', {
        'hats': hats.map((h) => h.toJson()).toList(),
      });
    }
    await client.setRoomStateWithKey(id, muqamWornEventType, _wornKey(userId), {
      'hats': ids.toList(),
      'decided_at': DateTime.now().millisecondsSinceEpoch,
    });
    await _openMuqamHatGroups(userId, ids, muqamHatGroups);
    for (final hat in hats.where((h) => ids.contains(h.id))) {
      try {
        await client.ensureMuqamHatMuqam(hat.name, from: this);
      } catch (e) {
        Logs().w('MUQAM: could not make the ${hat.name} MUQAM', e);
      }
    }
  }

  /// Answers an ask without changing the hats.
  Future<void> declineMuqamHatAsk(String userId) =>
      setMuqamHatsWorn(userId, muqamHatsOf(userId).map((h) => h.name));

  /// Asks the owners of this MUQAM for these hats, by name: hats it has, or
  /// new ones. An owner asking gets them straight away.
  Future<void> askForMuqamHats(
    Iterable<String> names, {
    String? message,
  }) async {
    final userId = client.userID!;
    if (canGiveMuqamHats) {
      await setMuqamHatsWorn(userId, {
        ...muqamHatsOf(userId).map((h) => h.name),
        ...names,
      });
      return;
    }
    await client.setRoomStateWithKey(id, muqamHatAskEventType, userId, {
      'hats': names.toList(),
      if (message != null && message.trim().isNotEmpty)
        'message': message.trim(),
      'asked_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Takes back your ask.
  Future<void> withdrawMuqamHatAsk() =>
      client.setRoomStateWithKey(id, muqamHatAskEventType, client.userID!, {});
}

extension MuqamHatMuqams on Client {
  String? get _domain => userID?.domain;

  /// Makes the MUQAM of a hat if it does not exist yet: open to join, not
  /// listed, with one group, inside the MUQAM that [from] sits in.
  Future<String> ensureMuqamHatMuqam(String hatName, {Room? from}) async {
    final alias = muqamHatMuqamAlias(hatName, _domain!);
    try {
      final found = await getRoomIdByAlias(alias);
      if (found.roomId != null) return found.roomId!;
    } on MatrixException catch (e) {
      if (e.error != MatrixError.M_NOT_FOUND) rethrow;
    }
    final name = hatName.trim();
    final spaceId = await createRoom(
      name: name,
      topic: 'Everyone who wears the $name hat, from every MUQAM',
      roomAliasName: alias.substring(1).split(':').first,
      creationContent: {'type': RoomCreationTypes.mSpace},
      preset: CreateRoomPreset.publicChat,
      visibility: Visibility.private,
      powerLevelContentOverride: {
        'events': {muqamFromEventType: 0, _muqamInfoEventType: 100},
      },
      initialState: [
        StateEvent(
          type: _muqamInfoEventType,
          stateKey: '',
          content: {'kind': 'hat', 'hat': name},
        ),
      ],
    );
    final groupId = await createRoom(
      name: '$name Chat',
      preset: CreateRoomPreset.privateChat,
      initialState: [
        StateEvent(
          type: EventTypes.RoomJoinRules,
          stateKey: '',
          content: {
            'join_rule': 'restricted',
            'allow': [
              {'type': 'm.room_membership', 'room_id': spaceId},
            ],
          },
        ),
        StateEvent(
          type: EventTypes.SpaceParent,
          stateKey: spaceId,
          content: {
            'via': [_domain],
            'canonical': true,
          },
        ),
      ],
    );
    await setRoomStateWithKey(spaceId, EventTypes.SpaceChild, groupId, {
      'via': [_domain],
      'suggested': true,
    });
    // Inside the MUQAM that holds the MUQAM the hat was given in (Wider).
    final parent = from?.spaceParents
        .map((p) => p.roomId)
        .nonNulls
        .map(getRoomById)
        .nonNulls
        .firstOrNull;
    if (parent != null && parent.canChangeStateEvent(EventTypes.SpaceChild)) {
      try {
        await setRoomStateWithKey(parent.id, EventTypes.SpaceChild, spaceId, {
          'via': [_domain],
        });
        await setRoomStateWithKey(spaceId, EventTypes.SpaceParent, parent.id, {
          'via': [_domain],
          'canonical': true,
        });
      } catch (e) {
        Logs().w('MUQAM: could not put the $name MUQAM inside ${parent.id}', e);
      }
    }
    return spaceId;
  }

  /// Takes you into the MUQAM of every hat you wear, with a label for each
  /// MUQAM you wear it in, and out of the hat MUQAM whose hat you no longer
  /// wear anywhere. Safe to call often: it only acts on what changed.
  Future<void> syncMuqamHatMuqams() async {
    final me = userID;
    final domain = _domain;
    if (me == null || domain == null) return;

    // Groups your hats open: an owner invited you, so go in.
    for (final invite in rooms.where(
      (r) => r.membership == Membership.invite,
    )) {
      final opens = rooms.any(
        (s) =>
            s.isSpace &&
            s.membership == Membership.join &&
            s.muqamHatOpensGroup(me, invite.id),
      );
      if (!opens) continue;
      try {
        await invite.join();
      } catch (e) {
        Logs().w('MUQAM: could not go into ${invite.id}', e);
      }
    }

    // A MUQAM whose group you are already in: an owner invited you along
    // with the group, so go in.
    for (final invite in rooms.where(
      (r) => r.membership == Membership.invite,
    )) {
      if (invite.membership != Membership.invite) continue;
      final inGroup = rooms.any(
        (g) =>
            g.membership == Membership.join &&
            g.spaceParents.any((p) => p.roomId == invite.id),
      );
      Logs().i('MUQAM: invite ${invite.id}, in one of its groups: $inGroup');
      if (!inGroup) continue;
      try {
        await invite.join();
      } catch (e) {
        Logs().w('MUQAM: could not go into ${invite.id}', e);
      }
    }

    // Hat name (by id) → the MUQAM you wear it in.
    final wanted = <String, ({String name, List<Map<String, String>> from})>{};
    for (final space in rooms.where(
      (r) =>
          r.isSpace &&
          r.membership == Membership.join &&
          r.muqamHatMuqamName == null,
    )) {
      for (final hat in space.muqamHatsOf(me)) {
        final entry = wanted.putIfAbsent(
          muqamHatId(hat.name),
          () => (name: hat.name, from: []),
        );
        entry.from.add({
          'id': space.id,
          'name': space.getLocalizedDisplayname(),
        });
      }
    }

    // Hat MUQAM you are in.
    final inside = {
      for (final r in rooms.where(
        (r) =>
            r.isSpace &&
            r.membership == Membership.join &&
            r.muqamHatMuqamName != null,
      ))
        muqamHatId(r.muqamHatMuqamName!): r,
    };

    for (final MapEntry(key: id, value: hat) in wanted.entries) {
      var room = inside[id];
      if (room == null) {
        String? roomId;
        try {
          roomId = (await getRoomIdByAlias(
            muqamHatMuqamAlias(hat.name, domain),
          )).roomId;
        } catch (_) {}
        if (roomId == null) continue;
        await joinRoom(roomId);
        await waitForRoomInSync(roomId, join: true);
        room = getRoomById(roomId);
        if (room == null) continue;
        await _joinSuggested(room);
      }
      final current = room.getState(muqamFromEventType, me)?.content['muqam'];
      if (!const DeepCollectionEquality().equals(current, hat.from)) {
        await setRoomStateWithKey(room.id, muqamFromEventType, me, {
          'muqam': hat.from,
        });
      }
    }

    for (final MapEntry(key: id, value: room) in inside.entries) {
      if (wanted.containsKey(id)) continue;
      // Whoever runs the hat MUQAM (its maker, its moderators) stays, so it
      // never ends up empty.
      if (room.ownPowerLevel.level >= 50) continue;
      // You no longer wear this hat anywhere.
      try {
        await setRoomStateWithKey(room.id, muqamFromEventType, me, {});
        for (final child in room.spaceChildren) {
          final group = child.roomId == null
              ? null
              : getRoomById(child.roomId!);
          if (group != null && group.membership == Membership.join) {
            await group.leave();
          }
        }
        await room.leave();
      } catch (e) {
        Logs().w('MUQAM: could not leave the hat MUQAM ${room.id}', e);
      }
    }
  }

  Future<void> _joinSuggested(Room space) async {
    try {
      final hierarchy = await getSpaceHierarchy(
        space.id,
        maxDepth: 1,
        suggestedOnly: true,
      );
      for (final r in hierarchy.rooms) {
        if (r.roomId == space.id || r.roomType == 'm.space') continue;
        if (getRoomById(r.roomId)?.membership == Membership.join) continue;
        await joinRoom(r.roomId);
      }
    } catch (e) {
      Logs().v('MUQAM: could not join the groups of ${space.id}', e);
    }
  }
}

extension MuqamHatMessages on Room {
  /// Sends a text message that says which hat it was sent as. Does what
  /// [Room.sendTextEvent] does for a plain message (mentions, markdown), and
  /// adds the hat.
  Future<String?> sendMuqamTextEvent(
    String message, {
    required MuqamHat hat,
    Event? inReplyTo,
    String? editEventId,
    String? threadRootEventId,
  }) {
    final event = <String, dynamic>{
      'msgtype': MessageTypes.Text,
      'body': message,
      muqamMessageHatKey: MuqamMessageHat.contentFor(hat),
    };
    var mentions =
        message
            .split('@')
            .map(
              (text) => text.startsWith('[')
                  ? '@${text.split(']').first}]'
                  : '@${text.split(RegExp(r'\s+')).first}',
            )
            .toList()
          ..removeAt(0);
    final roomMention = mentions.remove('@room');
    mentions =
        mentions
            .map(
              (m) => m.isValidMatrixIdStrict(strictDomainCheck: true)
                  ? m
                  : getMention(m),
            )
            .nonNulls
            .toSet()
            .toList()
          ..remove(client.userID);
    if (inReplyTo != null) mentions.add(inReplyTo.senderId);
    if (roomMention || mentions.isNotEmpty) {
      event['m.mentions'] = {
        if (roomMention) 'room': true,
        if (mentions.isNotEmpty) 'user_ids': mentions,
      };
    }
    final html = markdown(
      message,
      getEmotePacks: () => getImagePacksFlat(ImagePackUsage.emoticon),
      getMention: getMention,
      convertLinebreaks: client.convertLinebreaksInFormatting,
      enableLatex: client.enableLatexMarkdown,
    );
    final plain = html
        .replaceAll(RegExp(r'<br />\n?'), '\n')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    if (plain != message) {
      event['format'] = 'org.matrix.custom.html';
      event['formatted_body'] = html;
    }
    return sendEvent(
      event,
      inReplyTo: inReplyTo,
      editEventId: editEventId,
      threadRootEventId: threadRootEventId,
    );
  }
}
