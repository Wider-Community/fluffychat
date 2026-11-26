// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/muqam_directory.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the door of one MUQAM. Before joining it shows the hat you will
/// wear and the rooms you will get, then lets you join (open MUQAM), ask to
/// join with the charter (by request), or follow and withdraw your request.
Future<void> showMuqamDoor(BuildContext context, MuqamListing muqam) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => MuqamDoorSheet(muqam: muqam),
    );

class MuqamDoorSheet extends StatefulWidget {
  final MuqamListing muqam;

  const MuqamDoorSheet({required this.muqam, super.key});

  @override
  State<MuqamDoorSheet> createState() => _MuqamDoorSheetState();
}

class _MuqamDoorSheetState extends State<MuqamDoorSheet> {
  final message = TextEditingController();
  bool charterAccepted = false;
  String? charterError;
  Future<MuqamRequestStatus>? status;

  MuqamListing get muqam => widget.muqam;

  @override
  void initState() {
    super.initState();
    final client = Matrix.of(context).client;
    if (client.muqamRequestFor(muqam.roomId) != null) {
      status = client.muqamRequestStatus(muqam.roomId);
    }
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  void _enter() {
    Navigator.of(context, rootNavigator: true).pop();
    context.go('/rooms?spaceId=${muqam.roomId}');
  }

  Future<void> _join() async {
    final client = Matrix.of(context).client;
    final result = await showFutureLoadingDialog(
      context: context,
      future: () async {
        await client.joinRoom(muqam.roomId);
        if (client.getRoomById(muqam.roomId) == null) {
          await client.waitForRoomInSync(muqam.roomId);
        }
        // Take the rooms the MUQAM suggests to every member.
        final hierarchy = await client.getSpaceHierarchy(
          muqam.roomId,
          maxDepth: 1,
          suggestedOnly: true,
        );
        for (final room in hierarchy.rooms) {
          if (room.roomId == muqam.roomId || room.roomType == 'm.space') {
            continue;
          }
          if (client.getRoomById(room.roomId)?.membership == Membership.join) {
            continue;
          }
          try {
            await client.joinRoom(room.roomId);
          } catch (e) {
            Logs().v('MUQAM: could not join ${room.roomId}', e);
          }
        }
      },
    );
    if (result.error != null || !mounted) return;
    _enter();
  }

  Future<void> _sendRequest() async {
    final l10n = L10n.of(context);
    if (!charterAccepted) {
      setState(() => charterError = l10n.muqamPleaseAcceptCharter);
      return;
    }
    final client = Matrix.of(context).client;
    final result = await showFutureLoadingDialog(
      context: context,
      future: () => client.requestToJoinMuqam(muqam, message.text),
    );
    if (result.error != null || !mounted) return;
    setState(() => status = client.muqamRequestStatus(muqam.roomId));
  }

  Future<void> _withdraw() async {
    final client = Matrix.of(context).client;
    final result = await showFutureLoadingDialog(
      context: context,
      future: () => client.withdrawMuqamRequest(muqam.roomId),
    );
    if (result.error != null || !mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final client = Matrix.of(context).client;
    final joined = client.getRoomById(muqam.roomId);
    final isInside = joined?.membership == Membership.join;
    final mine = isInside ? joined!.muqamMyHats : const <MuqamHat>[];
    final request = client.muqamRequestFor(muqam.roomId);

    final children = <Widget>[
      Row(
        spacing: 16,
        children: [
          Avatar(mxContent: muqam.avatar, name: muqam.name, size: 56),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Text(
                  muqam.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                MuqamCardFacts(muqam: muqam),
              ],
            ),
          ),
        ],
      ),
      if (muqam.topic?.isNotEmpty == true) ...[
        const SizedBox(height: 12),
        Text(muqam.topic!, style: theme.textTheme.bodyLarge),
      ],
      const SizedBox(height: 20),
      _HatPanel(hats: muqam.hats, mine: mine),
    ];

    if (isInside) {
      children.addAll([
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _enter, child: Text(l10n.muqamEnter)),
      ]);
    } else if (status != null) {
      children.addAll([
        const SizedBox(height: 20),
        _RequestProgress(
          status: status!,
          request: request,
          muqam: muqam,
          onWithdraw: _withdraw,
          onEnter: () async {
            await showFutureLoadingDialog(
              context: context,
              future: () async {
                await client.joinRoom(muqam.roomId);
                await client.forgetMuqamRequest(muqam.roomId);
              },
            );
            if (mounted) _enter();
          },
        ),
      ]);
    } else {
      switch (muqam.door) {
        case MuqamDoor.open:
          children.addAll([
            const SizedBox(height: 16),
            _RoomsPanel(rooms: muqam.rooms),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _join,
              child: Text(l10n.muqamJoinAndEnter),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.muqamLeaveAnyTime,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ]);
        case MuqamDoor.byRequest:
          final charter =
              muqam.info.localizedCharter(context) ?? l10n.muqamNoCharter;
          children.addAll([
            const SizedBox(height: 16),
            TextField(
              controller: message,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: l10n.muqamMessageToOwners),
            ),
            const SizedBox(height: 16),
            Text(l10n.muqamCharter, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(charter, style: theme.textTheme.bodyMedium),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: charterAccepted,
              onChanged: (v) => setState(() {
                charterAccepted = v ?? false;
                charterError = null;
              }),
              title: Text(l10n.muqamAcceptCharter(muqam.name)),
              subtitle: charterError == null
                  ? null
                  : Text(
                      charterError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _sendRequest,
              child: Text(l10n.muqamSendRequest),
            ),
            const SizedBox(height: 16),
            _NextSteps(),
          ]);
        case MuqamDoor.byInvitation:
          children.addAll([
            const SizedBox(height: 16),
            Text(l10n.muqamAskAnOwner, style: theme.textTheme.bodyLarge),
          ]);
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

/// The door, kind, parent and people of a MUQAM, in one line of chips.
class MuqamCardFacts extends StatelessWidget {
  final MuqamListing muqam;

  const MuqamCardFacts({required this.muqam, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final client = Matrix.of(context).client;
    final pending = client.muqamRequestFor(muqam.roomId) != null;
    final inside =
        client.getRoomById(muqam.roomId)?.membership == Membership.join;
    final door = pending && !inside
        ? l10n.muqamDoorPending
        : switch (muqam.door) {
            MuqamDoor.open => l10n.muqamDoorOpen,
            MuqamDoor.byRequest => l10n.muqamDoorByRequest,
            MuqamDoor.byInvitation => l10n.muqamDoorByInvitation,
          };
    final kind = muqam.info.kind;
    final parent = muqam.info.parent;
    final small = theme.textTheme.labelMedium;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Chip(
          text: door,
          icon: pending && !inside
              ? Symbols.hourglass_top_rounded
              : switch (muqam.door) {
                  MuqamDoor.open => Symbols.lock_open_rounded,
                  MuqamDoor.byRequest => Symbols.how_to_reg_rounded,
                  MuqamDoor.byInvitation => Symbols.lock_rounded,
                },
          strong: pending && !inside,
        ),
        if (kind != null) _Chip(text: muqamKindName(context, kind)),
        if (parent != null) Text(l10n.muqamFromParent(parent), style: small),
        Text(l10n.muqamPeopleLiveHere(muqam.people), style: small),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool strong;

  const _Chip({required this.text, this.icon, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = strong ? scheme.onPrimary : scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: strong ? scheme.primary : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: .min,
        spacing: 4,
        children: [
          if (icon != null) Icon(icon, size: 14, color: fg),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// The hats people wear in this MUQAM, and yours once you are in.
class _HatPanel extends StatelessWidget {
  final List<MuqamHat> hats;
  final List<MuqamHat> mine;

  const _HatPanel({required this.hats, required this.mine});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 12,
        children: [
          Icon(Symbols.workspace_premium_rounded, color: fg),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 6,
              children: [
                Text(
                  mine.isNotEmpty
                      ? l10n.muqamYourHat(
                          mine.map((h) => h.localizedName(context)).join(' · '),
                        )
                      : l10n.muqamHatsInThis,
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
                Text(
                  hats.isEmpty
                      ? l10n.muqamNoHatsHere
                      : hats.map((h) => h.localizedName(context)).join(' · '),
                  style: TextStyle(color: fg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomsPanel extends StatelessWidget {
  final List<String> rooms;

  const _RoomsPanel({required this.rooms});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        Text(l10n.muqamRoomsYouGet, style: theme.textTheme.titleSmall),
        if (rooms.isEmpty)
          Text(l10n.muqamRoomsHidden, style: theme.textTheme.bodyMedium)
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final room in rooms)
                Chip(
                  avatar: const Icon(Symbols.tag_rounded, size: 16),
                  label: Text(room),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
      ],
    );
  }
}

class _NextSteps extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      spacing: 4,
      children: [
        Text(l10n.muqamWhatHappensNext, style: theme.textTheme.titleSmall),
        Text(l10n.muqamNextSteps, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// Sent, then the owners review it, then their decision. With the request
/// summed up and a way to withdraw it while it waits.
class _RequestProgress extends StatelessWidget {
  final Future<MuqamRequestStatus> status;
  final MuqamRequest? request;
  final MuqamListing muqam;
  final VoidCallback onWithdraw;
  final VoidCallback onEnter;

  const _RequestProgress({
    required this.status,
    required this.request,
    required this.muqam,
    required this.onWithdraw,
    required this.onEnter,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<MuqamRequestStatus>(
      future: status,
      builder: (context, snapshot) {
        final s = snapshot.data;
        if (s == null) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        final decided =
            s.state == MuqamRequestState.accepted ||
            s.state == MuqamRequestState.declined ||
            s.state == MuqamRequestState.inside;
        final request = this.request;
        Widget step(
          bool done,
          String title,
          String? when, {
          bool bad = false,
        }) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            done
                ? (bad ? Symbols.cancel_rounded : Symbols.check_circle_rounded)
                : Symbols.radio_button_unchecked_rounded,
            color: done
                ? (bad ? theme.colorScheme.error : theme.colorScheme.primary)
                : theme.colorScheme.outline,
          ),
          title: Text(title),
          subtitle: when == null ? null : Text(when),
        );
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            step(
              true,
              l10n.muqamRequestSent,
              request?.sentAt.localizedTime(context),
            ),
            step(decided, l10n.muqamOwnersReview, null),
            step(
              decided,
              switch (s.state) {
                MuqamRequestState.accepted ||
                MuqamRequestState.inside => l10n.muqamAccepted,
                MuqamRequestState.declined => l10n.muqamDeclined,
                _ => l10n.muqamDecision,
              },
              [
                s.decidedAt?.localizedTime(context),
                if (s.state == MuqamRequestState.declined)
                  s.reason ?? l10n.muqamDeclinedByOwners,
              ].nonNulls.join(' · ').ifEmpty,
              bad: s.state == MuqamRequestState.declined,
            ),
            if (request != null) ...[
              const SizedBox(height: 8),
              Text(l10n.muqamYourRequest, style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: .start,
                  spacing: 4,
                  children: [
                    if (request.hat != null)
                      Text(l10n.muqamHatAskedFor(request.hat!)),
                    Text(l10n.muqamCharterAccepted),
                    if (request.message != null) Text('“${request.message}”'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (s.state == MuqamRequestState.accepted ||
                s.state == MuqamRequestState.inside)
              ElevatedButton(onPressed: onEnter, child: Text(l10n.muqamEnter))
            else if (s.state == MuqamRequestState.declined)
              OutlinedButton(onPressed: onWithdraw, child: Text(l10n.close))
            else ...[
              _NextSteps(),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onWithdraw,
                child: Text(l10n.muqamWithdrawRequest),
              ),
            ],
          ],
        );
      },
    );
  }
}

extension on String {
  String? get ifEmpty => isEmpty ? null : this;
}
