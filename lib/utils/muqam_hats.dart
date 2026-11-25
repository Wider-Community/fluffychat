// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the hats of a MUQAM (a Matrix Space) are kept in one state event on
/// the Space. A hat is a name on a power level, and says what it lets the
/// person see. A person's hat in a MUQAM is the highest hat whose level is at
/// or below their power level in that MUQAM.
///
/// ```json
/// {"hats": [
///   {"level": 100, "name": "Owner", "name_ar": "مالك", "sees": "Everything"},
///   {"level": 50, "name": "Teacher", "name_ar": "معلّم"},
///   {"level": 0, "name": "Student", "name_ar": "طالب"}
/// ]}
/// ```
const muqamHatsEventType = 'community.wider.muqam.hats';

class MuqamHat {
  final int level;
  final String name;
  final String? nameAr;
  final String? sees;
  final String? seesAr;

  const MuqamHat({
    required this.level,
    required this.name,
    this.nameAr,
    this.sees,
    this.seesAr,
  });

  static MuqamHat? fromJson(Object? json) {
    if (json is! Map) return null;
    final level = json['level'];
    final name = json['name'];
    if (level is! int || name is! String || name.trim().isEmpty) return null;
    String? text(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value : null;
    }

    return MuqamHat(
      level: level,
      name: name,
      nameAr: text('name_ar'),
      sees: text('sees'),
      seesAr: text('sees_ar'),
    );
  }

  Map<String, Object> toJson() => {
    'level': level,
    'name': name,
    'name_ar': ?nameAr,
    'sees': ?sees,
    'sees_ar': ?seesAr,
  };

  bool _arabic(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  /// The hat's name in the app's language.
  String localizedName(BuildContext context) =>
      _arabic(context) ? nameAr ?? name : name;

  /// What the hat lets the person see, in the app's language.
  String? localizedSees(BuildContext context) =>
      _arabic(context) ? seesAr ?? sees : sees;
}

/// The hats a new MUQAM starts with. Owners rename them on the Hats page.
const muqamDefaultHats = [
  MuqamHat(level: 100, name: 'Owner', nameAr: 'مالك'),
  MuqamHat(level: 50, name: 'Moderator', nameAr: 'مشرف'),
  MuqamHat(level: 0, name: 'Member', nameAr: 'عضو'),
];

extension MuqamHatsRoom on Room {
  /// The hats set on this room itself, highest level first.
  List<MuqamHat> get muqamOwnHats {
    final list = getState(muqamHatsEventType)?.content['hats'];
    if (list is! List) return const [];
    return list.map(MuqamHat.fromJson).nonNulls.toList()
      ..sort((a, b) => b.level.compareTo(a.level));
  }

  /// The MUQAM whose hats apply here: this room if it is a Space with hats,
  /// otherwise a joined Space with hats that holds this room.
  Room? get muqam {
    if (isSpace && muqamOwnHats.isNotEmpty) return this;
    if (isDirectChat) return null;
    final parentIds = {
      ...spaceParents.map((p) => p.roomId).nonNulls,
      ...client.rooms
          .where((r) => r.isSpace && r.spaceChildren.any((c) => c.roomId == id))
          .map((r) => r.id),
    };
    return parentIds
        .map(client.getRoomById)
        .nonNulls
        .firstWhereOrNull(
          (r) =>
              r.isSpace &&
              r.membership == Membership.join &&
              r.muqamOwnHats.isNotEmpty,
        );
  }

  /// The hat this person wears in the MUQAM of this room, if it has hats.
  MuqamHat? muqamHatOf(String userId) {
    final muqam = this.muqam;
    if (muqam == null) return null;
    final level = muqam.getPowerLevelByUserId(userId).level;
    return muqam.muqamOwnHats.firstWhereOrNull((h) => level >= h.level);
  }

  /// The hat you wear in the MUQAM of this room.
  MuqamHat? get muqamOwnHat {
    final userId = client.userID;
    return userId == null ? null : muqamHatOf(userId);
  }

  /// Saves the hats on this MUQAM.
  Future<void> setMuqamHats(List<MuqamHat> hats) => client.setRoomStateWithKey(
    id,
    muqamHatsEventType,
    '',
    {'hats': hats.map((h) => h.toJson()).toList()},
  );
}
