// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:collection/collection.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the card of a MUQAM, kept on its Space: what kind it is, the MUQAM
/// it is built from, and the charter a person accepts to ask to join.
const muqamInfoEventType = 'community.wider.muqam.info';

/// MUQAM: the requests to join you have sent, kept in your account data so
/// they follow you to every device. The SDK does not keep knocked rooms.
const muqamRequestsEventType = 'community.wider.muqam.requests';

/// Added to the reason of a request to join, so owners see it was accepted.
const muqamCharterMark = '✓ Charter accepted';

class MuqamInfo {
  final String? kind;
  final String? parent;
  final String? charter;
  final String? charterAr;

  const MuqamInfo({this.kind, this.parent, this.charter, this.charterAr});

  static MuqamInfo fromJson(Map<String, Object?>? json) {
    String? text(String key) {
      final value = json?[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    return MuqamInfo(
      kind: text('kind'),
      parent: text('parent'),
      charter: text('charter'),
      charterAr: text('charter_ar'),
    );
  }

  String? localizedCharter(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar'
      ? charterAr ?? charter
      : charter;
}

/// The name of a kind of MUQAM, in the app's language.
String muqamKindName(BuildContext context, String kind) {
  final l10n = L10n.of(context);
  return switch (kind) {
    'community' => l10n.muqamKindCommunity,
    'leadership' => l10n.muqamKindLeadership,
    'product' => l10n.muqamKindProduct,
    'ventures' => l10n.muqamKindVentures,
    'talent' => l10n.muqamKindTalent,
    'commerce' => l10n.muqamKindCommerce,
    _ => kind[0].toUpperCase() + kind.substring(1),
  };
}

extension MuqamInfoRoom on Room {
  /// Owners: the people asking to join, asked from the server. The SDK
  /// counts only joined and invited members, so it never loads knocks by
  /// itself: after a reload they were missing until someone knocked again.
  Future<List<User>> muqamKnocks() async {
    final events =
        await client.getMembersByRoom(id, membership: Membership.knock) ??
        const <MatrixEvent>[];
    final ids = <String>{};
    for (final event in events) {
      final userId = event.stateKey;
      if (userId == null) continue;
      ids.add(userId);
      setState(Event.fromMatrixEvent(event, this));
    }
    return getParticipants([Membership.knock])
        .where((u) => ids.contains(u.id))
        .toList();
  }

  MuqamInfo get muqamInfo =>
      MuqamInfo.fromJson(getState(muqamInfoEventType)?.content);
}

/// How a person gets into a MUQAM.
enum MuqamDoor { open, byRequest, byInvitation }

MuqamDoor muqamDoorOf(String? joinRule) => switch (joinRule) {
  'public' => MuqamDoor.open,
  'knock' || 'knock_restricted' => MuqamDoor.byRequest,
  _ => MuqamDoor.byInvitation,
};

/// A MUQAM as the directory and its own state show it, before joining.
class MuqamListing {
  final String roomId;
  final String name;
  final String? topic;
  final Uri? avatar;
  final int people;
  final MuqamDoor door;
  final List<MuqamHat> hats;
  final MuqamInfo info;
  final List<String> rooms;

  const MuqamListing({
    required this.roomId,
    required this.name,
    required this.topic,
    required this.avatar,
    required this.people,
    required this.door,
    required this.hats,
    required this.info,
    required this.rooms,
  });

  /// The hat a newcomer wears: the lowest one.
}

/// Every MUQAM listed in the directory, each read before joining. A MUQAM
/// whose details cannot be read is still listed, with what the directory says.
Future<List<MuqamListing>> loadMuqamDirectory(Client client) async {
  final response = await client.queryPublicRooms(
    filter: PublicRoomQueryFilter(roomTypes: ['m.space']),
    limit: 200,
  );
  final spaces = response.chunk.where((c) => c.roomType == 'm.space');
  return Future.wait(spaces.map((chunk) => _listing(client, chunk)));
}

/// One MUQAM inside another, as the parent's room list shows it: read the
/// same way as a MUQAM from the directory, so its door can open.
Future<MuqamListing> loadMuqamChildListing(
  Client client,
  SpaceRoomsChunk$2 child,
) => _listing(
  client,
  PublishedRoomsChunk(
    avatarUrl: child.avatarUrl,
    canonicalAlias: child.canonicalAlias,
    guestCanJoin: child.guestCanJoin,
    joinRule: child.joinRule,
    name: child.name,
    numJoinedMembers: child.numJoinedMembers,
    roomId: child.roomId,
    roomType: child.roomType,
    topic: child.topic,
    worldReadable: child.worldReadable,
  ),
);

Future<MuqamListing> _listing(Client client, PublishedRoomsChunk chunk) async {
  var hats = const <MuqamHat>[];
  var info = const MuqamInfo();
  final rooms = <String>[];
  final joined = client.getRoomById(chunk.roomId);
  if (joined != null && joined.membership == Membership.join) {
    hats = joined.muqamHatList;
    info = joined.muqamInfo;
  } else if (chunk.worldReadable) {
    try {
      final state = await client.getRoomState(chunk.roomId);
      Map<String, Object?>? content(String type) =>
          state.firstWhereOrNull((e) => e.type == type)?.content;
      final list = content(muqamHatsEventType)?['hats'];
      if (list is List) {
        hats = list.map(MuqamHat.fromJson).nonNulls.toList();
      }
      info = MuqamInfo.fromJson(content(muqamInfoEventType));
    } catch (e) {
      Logs().v('MUQAM: could not read ${chunk.roomId} before joining', e);
    }
  }
  try {
    final hierarchy = await client.getSpaceHierarchy(
      chunk.roomId,
      maxDepth: 1,
      limit: 50,
    );
    rooms.addAll(
      hierarchy.rooms
          .where((r) => r.roomId != chunk.roomId && r.roomType != 'm.space')
          .map((r) => r.name ?? r.canonicalAlias ?? '')
          .where((n) => n.isNotEmpty),
    );
  } catch (_) {
    // The rooms stay hidden until the person joins.
  }
  return MuqamListing(
    roomId: chunk.roomId,
    name: chunk.name ?? chunk.canonicalAlias ?? chunk.roomId,
    topic: chunk.topic,
    avatar: chunk.avatarUrl,
    people: chunk.numJoinedMembers,
    door: muqamDoorOf(chunk.joinRule),
    hats: hats,
    info: info,
    rooms: rooms,
  );
}

/// A request to join that you sent.
class MuqamRequest {
  final String roomId;
  final String name;
  final DateTime sentAt;
  final String? message;
  final String? hat;

  const MuqamRequest({
    required this.roomId,
    required this.name,
    required this.sentAt,
    this.message,
    this.hat,
  });

  Map<String, Object> toJson() => {
    'name': name,
    'sent_at': sentAt.millisecondsSinceEpoch,
    'message': ?message,
    'hat': ?hat,
    'charter': true,
  };
}

enum MuqamRequestState { pending, accepted, declined, inside, unknown }

class MuqamRequestStatus {
  final MuqamRequestState state;
  final DateTime? decidedAt;
  final String? reason;

  const MuqamRequestStatus(this.state, {this.decidedAt, this.reason});
}

extension MuqamRequests on Client {
  /// Your requests to join, newest first.
  List<MuqamRequest> get muqamRequests {
    final map = accountData[muqamRequestsEventType]?.content['requests'];
    if (map is! Map) return const [];
    return map.entries
        .map((e) {
          final v = e.value;
          if (e.key is! String || v is! Map) return null;
          final sent = v['sent_at'];
          return MuqamRequest(
            roomId: e.key as String,
            name: v['name'] is String ? v['name'] as String : e.key as String,
            sentAt: DateTime.fromMillisecondsSinceEpoch(sent is int ? sent : 0),
            message: v['message'] is String ? v['message'] as String : null,
            hat: v['hat'] is String ? v['hat'] as String : null,
          );
        })
        .nonNulls
        .sortedBy((r) => r.sentAt)
        .reversed
        .toList();
  }

  MuqamRequest? muqamRequestFor(String roomId) =>
      muqamRequests.firstWhereOrNull((r) => r.roomId == roomId);

  Future<void> _saveMuqamRequests(List<MuqamRequest> requests) =>
      setAccountData(userID!, muqamRequestsEventType, {
        'requests': {for (final r in requests) r.roomId: r.toJson()},
      });

  /// Asks to join a MUQAM. The charter is accepted by sending this.
  Future<void> requestToJoinMuqam(MuqamListing muqam, String? message) async {
    final text = message?.trim();
    await knockRoom(
      muqam.roomId,
      reason: [
        if (text != null && text.isNotEmpty) text,
        muqamCharterMark,
      ].join('\n\n'),
    );
    await _saveMuqamRequests([
      for (final r in muqamRequests)
        if (r.roomId != muqam.roomId) r,
      MuqamRequest(
        roomId: muqam.roomId,
        name: muqam.name,
        sentAt: DateTime.now(),
        message: text == null || text.isEmpty ? null : text,
      ),
    ]);
  }

  /// Forgets a request: after it was decided, or to withdraw it.
  Future<void> forgetMuqamRequest(String roomId) => _saveMuqamRequests([
    for (final r in muqamRequests)
      if (r.roomId != roomId) r,
  ]);

  /// Withdraws a request that is still waiting.
  Future<void> withdrawMuqamRequest(String roomId) async {
    try {
      await leaveRoom(roomId);
    } on MatrixException catch (e) {
      Logs().w('MUQAM: could not withdraw the knock', e);
    }
    await forgetMuqamRequest(roomId);
  }

  /// Where a request stands, read from the MUQAM's own state.
  Future<MuqamRequestStatus> muqamRequestStatus(String roomId) async {
    final joined = getRoomById(roomId);
    if (joined?.membership == Membership.join) {
      return const MuqamRequestStatus(MuqamRequestState.inside);
    }
    if (joined?.membership == Membership.invite) {
      return const MuqamRequestStatus(MuqamRequestState.accepted);
    }
    try {
      final state = await getRoomState(roomId);
      final me = state.firstWhereOrNull(
        (e) => e.type == EventTypes.RoomMember && e.stateKey == userID,
      );
      final membership = me?.content['membership'];
      final reason = me?.content['reason'];
      return switch (membership) {
        'knock' => const MuqamRequestStatus(MuqamRequestState.pending),
        'invite' => MuqamRequestStatus(
          MuqamRequestState.accepted,
          decidedAt: me?.originServerTs,
        ),
        'join' => const MuqamRequestStatus(MuqamRequestState.inside),
        'leave' || 'ban' when me?.senderId != userID => MuqamRequestStatus(
          MuqamRequestState.declined,
          decidedAt: me?.originServerTs,
          reason: reason is String ? reason : null,
        ),
        _ => const MuqamRequestStatus(MuqamRequestState.unknown),
      };
    } catch (_) {
      return const MuqamRequestStatus(MuqamRequestState.unknown);
    }
  }
}
