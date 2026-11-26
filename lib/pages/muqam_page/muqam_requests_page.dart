// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/muqam_hats/muqam_hat_picker.dart';
import 'package:fluffychat/utils/muqam_directory.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the owners' side of requests to join. Each request shows the
/// person, their message and whether they accepted the charter. Accepting
/// lets them in (they enter with the newcomer hat); declining tells them.
class MuqamRequestsPage extends StatelessWidget {
  final String roomId;

  const MuqamRequestsPage({required this.roomId, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final client = Matrix.of(context).client;
    final room = client.getRoomById(roomId);
    return Scaffold(
      appBar: AppBar(
        leading: const Center(child: BackButton()),
        title: Text(l10n.muqamRequestToJoin),
      ),
      body: room == null
          ? Center(child: Text(l10n.oopsSomethingWentWrong))
          : StreamBuilder(
              stream: client.onSync.stream
                  .where((s) => s.rooms?.join?.containsKey(roomId) ?? false)
                  .rateLimit(const Duration(seconds: 1)),
              builder: (context, _) => FutureBuilder<List<User>>(
                future: room.requestParticipants([Membership.knock]),
                builder: (context, snapshot) {
                  final knocks = snapshot.data;
                  if (knocks == null) {
                    return const Center(
                      child: CircularProgressIndicator.adaptive(),
                    );
                  }
                  final asks = room.canGiveMuqamHats
                      ? room.muqamHatAsks
                      : <MuqamHatAsk>[];
                  if (knocks.isEmpty && asks.isEmpty) {
                    return Center(child: Text(l10n.muqamNoRequests));
                  }
                  final title = Theme.of(context).textTheme.titleSmall;
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (knocks.isNotEmpty) ...[
                        Text(l10n.muqamRequestToJoin, style: title),
                        const SizedBox(height: 8),
                        for (final user in knocks)
                          _RequestCard(room: room, user: user),
                      ],
                      if (asks.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(l10n.muqamHatAsksTitle, style: title),
                        const SizedBox(height: 8),
                        for (final ask in asks)
                          _HatAskCard(room: room, ask: ask),
                      ],
                    ],
                  );
                },
              ),
            ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Room room;
  final User user;

  const _RequestCard({required this.room, required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final reason = user.content['reason'];
    var message = reason is String ? reason.trim() : '';
    final charter = message.endsWith(muqamCharterMark);
    if (charter) {
      message = message
          .substring(0, message.length - muqamCharterMark.length)
          .trim();
    }
    final name = user.calcDisplayname();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            Row(
              spacing: 12,
              children: [
                Avatar(mxContent: user.avatarUrl, name: name),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(user.id, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            if (message.isNotEmpty) Text('“$message”'),
            Row(
              spacing: 6,
              children: [
                Icon(
                  charter
                      ? Symbols.check_circle_rounded
                      : Symbols.error_rounded,
                  size: 18,
                  color: charter
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                Text(
                  charter
                      ? l10n.muqamCharterAccepted
                      : l10n.muqamCharterNotAccepted,
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => showFutureLoadingDialog(
                    context: context,
                    future: () => room.client.kick(
                      room.id,
                      user.id,
                      reason: l10n.muqamDeclinedByOwners,
                    ),
                  ),
                  child: Text(l10n.muqamDecline),
                ),
                ElevatedButton(
                  onPressed: () => showFutureLoadingDialog(
                    context: context,
                    future: () => room.invite(user.id),
                  ),
                  child: Text(l10n.muqamAccept),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Someone asks for hats: ones the MUQAM has, or new ones. Approving can
/// change the pick first.
class _HatAskCard extends StatelessWidget {
  final Room room;
  final MuqamHatAsk ask;

  const _HatAskCard({required this.room, required this.ask});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final user = room.unsafeGetUserFromMemoryOrFallback(ask.userId);
    final name = user.calcDisplayname();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            Row(
              spacing: 12,
              children: [
                Avatar(mxContent: user.avatarUrl, name: name),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final hat in ask.hats)
                  Chip(
                    avatar: const Icon(Symbols.workspace_premium_rounded),
                    label: Text(
                      room.muqamHatNamed(hat) == null
                          ? '$hat · ${l10n.muqamNewHatMark}'
                          : room.muqamHatNamed(hat)!.localizedName(context),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (ask.message != null)
              Text('“${ask.message}”', style: theme.textTheme.bodyMedium),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => showFutureLoadingDialog(
                    context: context,
                    future: () => room.declineMuqamHatAsk(ask.userId),
                  ),
                  child: Text(l10n.muqamDecline),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final pick = await showMuqamHatPicker(
                      context,
                      muqam: room,
                      title: l10n.muqamHatsFor(name),
                      help: l10n.muqamWearHatHelp(
                        room.getLocalizedDisplayname(),
                      ),
                      confirm: l10n.muqamAccept,
                      initial: {
                        ...room.muqamHatsOf(ask.userId).map((h) => h.name),
                        ...ask.hats,
                      },
                    );
                    if (pick == null || !context.mounted) return;
                    await showFutureLoadingDialog(
                      context: context,
                      future: () =>
                          room.setMuqamHatsWorn(ask.userId, pick.hats),
                    );
                  },
                  child: Text(l10n.muqamAccept),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
