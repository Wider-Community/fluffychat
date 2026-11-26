// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/muqam_page/muqam_door_sheet.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/muqam_directory.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the switcher (Ctrl+Shift+T, or the MUQAM name in the header).
/// Joined MUQAM with your hat in each and the current one ticked, Open ones,
/// your requests that are waiting, and a way to find more.
Future<void> showMuqamSwitcher(
  BuildContext context, {
  required String? activeSpaceId,
  required void Function(String spaceId) onPick,
}) => showDialog(
  context: context,
  useRootNavigator: true,
  builder: (_) => _MuqamSwitcher(
    host: context,
    activeSpaceId: activeSpaceId,
    onPick: onPick,
  ),
);

class _MuqamSwitcher extends StatefulWidget {
  /// The page under the dialog: it opens the next page after the dialog
  /// closes.
  final BuildContext host;
  final String? activeSpaceId;
  final void Function(String spaceId) onPick;

  const _MuqamSwitcher({
    required this.host,
    required this.activeSpaceId,
    required this.onPick,
  });

  @override
  State<_MuqamSwitcher> createState() => _MuqamSwitcherState();
}

class _MuqamSwitcherState extends State<_MuqamSwitcher> {
  final search = TextEditingController();
  late final Future<List<MuqamListing>> directory = loadMuqamDirectory(
    Matrix.of(context).client,
  );

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  bool _matches(String name) =>
      name.toLowerCase().contains(search.text.trim().toLowerCase());

  void _pick(String spaceId) {
    Navigator.of(context).pop();
    widget.onPick(spaceId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final client = Matrix.of(context).client;
    final joined = client.rooms
        .where((r) => r.isSpace && r.membership == Membership.join)
        .toList();
    final joinedIds = joined.map((r) => r.id).toSet();
    final requests = client.muqamRequests
        .where((r) => !joinedIds.contains(r.roomId))
        .toList();

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 620),
        child: FutureBuilder<List<MuqamListing>>(
          future: directory,
          builder: (context, snapshot) {
            final open = (snapshot.data ?? const <MuqamListing>[])
                .where((m) => !joinedIds.contains(m.roomId))
                .toList();
            return DefaultTabController(
              length: 2,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: TextField(
                      controller: search,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l10n.muqamSwitch,
                        prefixIcon: const Icon(Symbols.search_rounded),
                      ),
                    ),
                  ),
                  TabBar(
                    tabs: [
                      Tab(text: l10n.muqamJoinedTab(joined.length)),
                      Tab(text: l10n.muqamOpenTab(open.length)),
                    ],
                  ),
                  Flexible(
                    child: TabBarView(
                      children: [
                        ListView(
                          shrinkWrap: true,
                          children: [
                            for (final room in joined.where(
                              (r) => _matches(
                                r.getLocalizedDisplayname(MatrixLocals(l10n)),
                              ),
                            ))
                              ListTile(
                                leading: Avatar(
                                  mxContent: room.avatar,
                                  name: room.getLocalizedDisplayname(
                                    MatrixLocals(l10n),
                                  ),
                                ),
                                title: Text(
                                  room.getLocalizedDisplayname(
                                    MatrixLocals(l10n),
                                  ),
                                ),
                                subtitle: room.muqamMyHats.isEmpty
                                    ? null
                                    : Text(
                                        room.muqamMyHats
                                            .map(
                                              (h) => h.localizedName(context),
                                            )
                                            .join(' · '),
                                      ),
                                trailing: room.id == widget.activeSpaceId
                                    ? Icon(
                                        Symbols.check_rounded,
                                        color: theme.colorScheme.primary,
                                      )
                                    : null,
                                onTap: () => _pick(room.id),
                              ),
                            if (requests.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  4,
                                ),
                                child: Text(
                                  l10n.muqamWaitingForYou,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              for (final r in requests.where(
                                (r) => _matches(r.name),
                              ))
                                ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(Symbols.hourglass_top_rounded),
                                  ),
                                  title: Text(r.name),
                                  subtitle: Text(l10n.muqamDoorPending),
                                  onTap: () {
                                    final listing = open
                                        .where((m) => m.roomId == r.roomId)
                                        .firstOrNull;
                                    if (listing == null) return;
                                    Navigator.of(context).pop();
                                    showMuqamDoor(widget.host, listing);
                                  },
                                ),
                            ],
                          ],
                        ),
                        snapshot.hasData
                            ? ListView(
                                shrinkWrap: true,
                                children: [
                                  for (final m in open.where(
                                    (m) => _matches(m.name),
                                  ))
                                    ListTile(
                                      leading: Avatar(
                                        mxContent: m.avatar,
                                        name: m.name,
                                      ),
                                      title: Text(m.name),
                                      subtitle: MuqamCardFacts(muqam: m),
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        showMuqamDoor(widget.host, m);
                                      },
                                    ),
                                ],
                              )
                            : const Center(
                                child: CircularProgressIndicator.adaptive(),
                              ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                    icon: const Icon(Symbols.travel_explore_rounded),
                    label: Text(l10n.muqamFindMore),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.host.go('/rooms/muqam');
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
