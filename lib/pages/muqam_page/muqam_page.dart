// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:collection/collection.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/muqam_page/muqam_door_sheet.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/muqam_directory.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the MUQAM page. Open lists every MUQAM you can find, with its
/// door; Joined lists the MUQAM you live in, with your hat in each.
class MuqamPage extends StatefulWidget {
  final bool joinedFirst;

  const MuqamPage({this.joinedFirst = false, super.key});

  @override
  State<MuqamPage> createState() => _MuqamPageState();
}

class _MuqamPageState extends State<MuqamPage> {
  late Future<List<MuqamListing>> directory;
  final search = TextEditingController();
  String? kind;

  @override
  void initState() {
    super.initState();
    directory = loadMuqamDirectory(Matrix.of(context).client);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      directory = loadMuqamDirectory(Matrix.of(context).client);
    });
    await directory;
  }

  bool _matches(String name) =>
      name.toLowerCase().contains(search.text.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final client = Matrix.of(context).client;
    return StreamBuilder(
      stream: client.onSync.stream
          .where((s) => s.hasRoomUpdate || s.accountData != null)
          .rateLimit(const Duration(seconds: 1)),
      builder: (context, _) => FutureBuilder<List<MuqamListing>>(
        future: directory,
        builder: (context, snapshot) {
          final joined = client.rooms
              .where((r) => r.isSpace && r.membership == Membership.join)
              .toList();
          final joinedIds = joined.map((r) => r.id).toSet();
          final listings = snapshot.data ?? const <MuqamListing>[];
          final open = listings
              .where((m) => !joinedIds.contains(m.roomId))
              .toList();
          final kinds = listings.map((m) => m.info.kind).nonNulls.toSet()
            ..addAll(joined.map((r) => r.muqamInfo.kind).nonNulls);

          return DefaultTabController(
            length: 2,
            initialIndex: widget.joinedFirst ? 1 : 0,
            child: Scaffold(
              appBar: AppBar(
                leading: const Center(child: BackButton()),
                title: Text(l10n.muqamPageTitle),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(150),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: TextField(
                          controller: search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: l10n.muqamSearchMuqam,
                            prefixIcon: const Icon(Symbols.search_rounded),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            for (final k in [null, ...kinds.sorted()])
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 6,
                                ),
                                child: ChoiceChip(
                                  label: Text(
                                    k == null
                                        ? l10n.muqamAllKinds
                                        : muqamKindName(context, k),
                                  ),
                                  selected: kind == k,
                                  onSelected: (_) => setState(() => kind = k),
                                ),
                              ),
                          ],
                        ),
                      ),
                      TabBar(
                        tabs: [
                          Tab(text: l10n.muqamOpenTab(open.length)),
                          Tab(text: l10n.muqamJoinedTab(joined.length)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              body: TabBarView(
                children: [
                  _openTab(context, snapshot, open),
                  _joinedTab(context, joined),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _openTab(
    BuildContext context,
    AsyncSnapshot<List<MuqamListing>> snapshot,
    List<MuqamListing> open,
  ) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    if (snapshot.hasError) {
      return Center(child: Text(snapshot.error.toString()));
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }
    final client = Matrix.of(context).client;
    final pendingIds = client.muqamRequests.map((r) => r.roomId).toSet();
    final shown = open
        .where((m) => _matches(m.name) && (kind == null || m.info.kind == kind))
        .sortedBy<num>((m) => pendingIds.contains(m.roomId) ? 0 : 1)
        .toList();
    final waiting = shown.where((m) => pendingIds.contains(m.roomId)).toList();
    final others = shown.where((m) => !pendingIds.contains(m.roomId)).toList();
    return RefreshIndicator.adaptive(
      onRefresh: _reload,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (waiting.isNotEmpty) ...[
            Text(l10n.muqamWaitingForYou, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final m in waiting) _ListingCard(muqam: m),
            const SizedBox(height: 16),
          ],
          if (others.isEmpty && waiting.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(l10n.muqamNoneFound)),
            ),
          for (final m in others) _ListingCard(muqam: m),
        ],
      ),
    );
  }

  Widget _joinedTab(BuildContext context, List<Room> joined) {
    final l10n = L10n.of(context);
    final shown = joined
        .where(
          (r) =>
              _matches(r.getLocalizedDisplayname(MatrixLocals(l10n))) &&
              (kind == null || r.muqamInfo.kind == kind),
        )
        .sortedBy<num>((r) => -_lastActivity(r).millisecondsSinceEpoch)
        .toList();
    if (shown.isEmpty) {
      return Center(
        child: Text(
          joined.isEmpty ? l10n.muqamNoMuqamYet : l10n.muqamNoneFound,
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [for (final room in shown) _JoinedCard(room: room)],
    );
  }
}

/// The newest message in a MUQAM: in the Space itself or any of its rooms.
DateTime _lastActivity(Room space) {
  final client = space.client;
  final times = [
    space.latestEventReceivedTime,
    for (final child in space.spaceChildren)
      if (child.roomId != null)
        client.getRoomById(child.roomId!)?.latestEventReceivedTime,
  ].nonNulls;
  return times.isEmpty ? DateTime.fromMillisecondsSinceEpoch(0) : times.max;
}

int _unread(Room space) {
  final client = space.client;
  return space.spaceChildren
      .map((c) => c.roomId == null ? null : client.getRoomById(c.roomId!))
      .nonNulls
      .where((r) => r.membership == Membership.join)
      .fold(0, (sum, r) => sum + r.notificationCount);
}

class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  const _Card({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Color.alphaBlend(scheme.primary.withAlpha(6), scheme.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.primary.withAlpha(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final MuqamListing muqam;

  const _ListingCard({required this.muqam});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Card(
      onTap: () => showMuqamDoor(context, muqam),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 14,
        children: [
          Avatar(mxContent: muqam.avatar, name: muqam.name, size: 48),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 6,
              children: [
                Text(
                  muqam.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (muqam.topic?.isNotEmpty == true)
                  Text(
                    muqam.topic!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                MuqamCardFacts(muqam: muqam),
              ],
            ),
          ),
          const Icon(Symbols.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _JoinedCard extends StatelessWidget {
  final Room room;

  const _JoinedCard({required this.room});

  Future<void> _leave(BuildContext context) async {
    final l10n = L10n.of(context);
    final ok = await showOkCancelAlertDialog(
      context: context,
      title: l10n.areYouSure,
      message: l10n.archiveRoomDescription,
      okLabel: l10n.leave,
      isDestructive: true,
    );
    if (ok != OkCancelResult.ok || !context.mounted) return;
    await showFutureLoadingDialog(context: context, future: room.leave);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final name = room.getLocalizedDisplayname(MatrixLocals(l10n));
    final hats = room.muqamMyHats;
    final kind = room.muqamInfo.kind;
    final last = _lastActivity(room);
    final unread = _unread(room);
    return _Card(
      onTap: () => context.go('/rooms?spaceId=${room.id}'),
      child: Row(
        spacing: 14,
        children: [
          Avatar(mxContent: room.avatar, name: name, size: 48),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (unread > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$unread',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  [
                    if (hats.isNotEmpty)
                      l10n.muqamYourHat(
                        hats.map((h) => h.localizedName(context)).join(', '),
                      ),
                    if (kind != null) muqamKindName(context, kind),
                    if (last.millisecondsSinceEpoch > 0)
                      last.localizedTimeShort(context),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (_) => _leave(context),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'leave', child: Text(l10n.leave)),
            ],
          ),
        ],
      ),
    );
  }
}
