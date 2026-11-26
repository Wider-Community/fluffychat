// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/muqam_hats/muqam_hat_picker.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// Opens the dialog to ask for hats in this MUQAM (owners wear them at once).
Future<void> askForMuqamHat(BuildContext context, Room muqam) async {
  final l10n = L10n.of(context);
  final owner = muqam.canGiveMuqamHats;
  final name = muqam.getLocalizedDisplayname(MatrixLocals(l10n));
  final pick = await showMuqamHatPicker(
    context,
    muqam: muqam,
    title: owner ? l10n.muqamWearHat : l10n.muqamAskForHat,
    help: owner ? l10n.muqamWearHatHelp(name) : l10n.muqamAskForHatHelp(name),
    confirm: owner ? l10n.save : l10n.muqamAskSend,
    initial: owner ? muqam.muqamMyHats.map((h) => h.name) : const [],
    withMessage: !owner,
  );
  if (pick == null || !context.mounted) return;
  if (owner) {
    await showFutureLoadingDialog(
      context: context,
      future: () => muqam.setMuqamHatsWorn(muqam.client.userID!, pick.hats),
    );
    return;
  }
  if (pick.hats.isEmpty) return;
  await showFutureLoadingDialog(
    context: context,
    future: () => muqam.askForMuqamHats(pick.hats, message: pick.message),
  );
}

/// MUQAM: the hats of one MUQAM, who wears each, and a way to ask for one.
/// Owners add, rename and remove hats here.
class MuqamHatsPage extends StatelessWidget {
  final String roomId;

  const MuqamHatsPage({required this.roomId, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final client = Matrix.of(context).client;
    return StreamBuilder(
      stream: client.onSync.stream
          .where((s) => s.rooms?.join?.containsKey(roomId) ?? false)
          .rateLimit(const Duration(seconds: 1)),
      builder: (context, _) {
        final room = client.getRoomById(roomId);
        if (room == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.muqamHats)),
            body: Center(child: Text(l10n.oopsSomethingWentWrong)),
          );
        }
        final members = room.getParticipants([Membership.join]);
        final hatMuqam = room.muqamHatMuqamName;
        if (hatMuqam != null) return _hatMuqamPage(context, room, members);

        final hats = room.muqamHatList;
        final canEdit = room.canGiveMuqamHats;
        final myAsk = room.muqamHatAskOf(client.userID!);

        return Scaffold(
          appBar: AppBar(
            leading: const Center(child: BackButton()),
            title: Text(l10n.muqamHats),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: canEdit
                ? () => _edit(context, room, hats, null)
                : () => askForMuqamHat(context, room),
            icon: const Icon(Symbols.add_rounded),
            label: Text(canEdit ? l10n.muqamAddHat : l10n.muqamAskForHat),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  hats.isEmpty ? l10n.muqamNoHats : l10n.muqamHatsLevelHelp,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              if (myAsk != null)
                ListTile(
                  leading: const Icon(Symbols.hourglass_top_rounded),
                  title: Text(l10n.muqamHatAskWaiting(myAsk.hats.join(', '))),
                  trailing: TextButton(
                    onPressed: () => showFutureLoadingDialog(
                      context: context,
                      future: room.withdrawMuqamHatAsk,
                    ),
                    child: Text(l10n.muqamWithdrawAsk),
                  ),
                ),
              for (final hat in hats)
                Builder(
                  builder: (context) {
                    final wearers = members
                        .where(
                          (u) =>
                              room.muqamHatsOf(u.id).any((h) => h.id == hat.id),
                        )
                        .map((u) => u.calcDisplayname())
                        .toList();
                    final about = hat.localizedAbout(context);
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onPrimaryContainer,
                        child: const Icon(Symbols.workspace_premium_rounded),
                      ),
                      title: Text(
                        hat.localizedName(context),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        [
                          ?about,
                          wearers.isEmpty
                              ? l10n.muqamPeopleWithHat(0)
                              : wearers.join(', '),
                        ].join('\n'),
                      ),
                      isThreeLine: about != null,
                      trailing: canEdit
                          ? const Icon(Symbols.edit_rounded)
                          : null,
                      onTap: canEdit
                          ? () => _edit(context, room, hats, hat)
                          : null,
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  /// A hat's own MUQAM: everyone wearing the hat, with the MUQAM they wear
  /// it in.
  Widget _hatMuqamPage(BuildContext context, Room room, List<User> members) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const Center(child: BackButton()),
        title: Text(l10n.muqamHats),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.muqamHatMuqamHelp(room.muqamHatMuqamName!)),
          ),
          for (final u in members)
            ListTile(
              title: Text(u.calcDisplayname()),
              subtitle: Text(
                room
                    .muqamHatsOf(u.id)
                    .map((h) => h.localizedName(context))
                    .join(' · '),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    Room room,
    List<MuqamHat> hats,
    MuqamHat? hat,
  ) async {
    final result = await showDialog<_HatEdit>(
      context: context,
      builder: (context) => _HatDialog(
        hat: hat,
        takenIds: {
          for (final h in hats)
            if (h.id != hat?.id) h.id,
        },
      ),
    );
    if (result == null || !context.mounted) return;
    final next = [
      for (final h in hats)
        if (h.id != hat?.id) h else ?result.hat,
      if (hat == null) ?result.hat,
    ];
    await showFutureLoadingDialog(
      context: context,
      future: () => room.setMuqamHatList(next),
    );
  }
}

/// What the dialog decided: a new or changed hat, or null to remove it.
class _HatEdit {
  final MuqamHat? hat;
  const _HatEdit(this.hat);
}

class _HatDialog extends StatefulWidget {
  final MuqamHat? hat;
  final Set<String> takenIds;

  const _HatDialog({required this.hat, required this.takenIds});

  @override
  State<_HatDialog> createState() => _HatDialogState();
}

class _HatDialogState extends State<_HatDialog> {
  late final name = TextEditingController(text: widget.hat?.name);
  late final nameAr = TextEditingController(text: widget.hat?.nameAr);
  late final about = TextEditingController(text: widget.hat?.about);
  late final aboutAr = TextEditingController(text: widget.hat?.aboutAr);
  String? nameError;

  @override
  void dispose() {
    for (final c in [name, nameAr, about, aboutAr]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final l10n = L10n.of(context);
    final trimmed = name.text.trim();
    // A hat keeps its id when renamed, so the people wearing it keep it.
    final id = widget.hat?.id ?? muqamHatId(trimmed);
    setState(() {
      nameError = trimmed.isEmpty
          ? l10n.pleaseFillOut
          : widget.takenIds.contains(muqamHatId(trimmed)) ||
                widget.takenIds.contains(id)
          ? l10n.muqamHatNameTaken
          : null;
    });
    if (nameError != null) return;
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    Navigator.of(context).pop(
      _HatEdit(
        MuqamHat(
          id: id,
          name: trimmed,
          nameAr: text(nameAr),
          about: text(about),
          aboutAr: text(aboutAr),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    Widget field(
      TextEditingController c,
      String label, {
      String? error,
      TextDirection? direction,
      int maxLines = 1,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        textDirection: direction,
        minLines: 1,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label, errorText: error),
      ),
    );

    return AlertDialog(
      title: Text(widget.hat == null ? l10n.muqamAddHat : l10n.muqamEditHat),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            children: [
              field(name, l10n.muqamHatName, error: nameError),
              field(nameAr, l10n.muqamHatNameAr, direction: TextDirection.rtl),
              field(about, l10n.muqamHatSees, maxLines: 3),
              field(
                aboutAr,
                l10n.muqamHatSeesAr,
                direction: TextDirection.rtl,
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.hat != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(const _HatEdit(null)),
            child: Text(
              l10n.muqamRemoveHat,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
