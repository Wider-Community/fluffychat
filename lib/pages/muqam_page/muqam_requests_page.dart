// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/muqam_directory.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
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
                  if (knocks.isEmpty) {
                    return Center(child: Text(l10n.muqamNoRequests));
                  }
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final user in knocks)
                        _RequestCard(room: room, user: user),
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
                  charter ? Icons.check_circle : Icons.error_outline,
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
