// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// MUQAM: the hats of one MUQAM. Everyone sees them; owners (whoever may
/// change the hats state event) add, rename and remove them.
class MuqamHatsPage extends StatelessWidget {
  final String roomId;

  const MuqamHatsPage({required this.roomId, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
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
        final hats = room.muqamOwnHats;
        final canEdit = room.canChangeStateEvent(muqamHatsEventType);
        final members = room
            .getParticipants([Membership.join])
            .map((u) => u.id)
            .toList();

        int countFor(MuqamHat hat) => members
            .where((id) => room.muqamHatOf(id)?.level == hat.level)
            .length;

        return Scaffold(
          appBar: AppBar(
            leading: const Center(child: BackButton()),
            title: Text(l10n.muqamHats),
          ),
          floatingActionButton: canEdit && hats.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: () => _edit(context, room, hats, null),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.muqamAddHat),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  hats.isEmpty ? l10n.muqamNoHats : l10n.muqamHatsLevelHelp,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (hats.isEmpty && canEdit)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.workspace_premium_outlined),
                    label: Text(l10n.muqamStartWithDefaultHats),
                    onPressed: () => showFutureLoadingDialog(
                      context: context,
                      future: () => room.setMuqamHats(muqamDefaultHats),
                    ),
                  ),
                ),
              for (final hat in hats)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primaryContainer,
                    foregroundColor: Theme.of(
                      context,
                    ).colorScheme.onPrimaryContainer,
                    child: Text(
                      '${hat.level}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    hat.localizedName(context),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      ?hat.localizedSees(context),
                      l10n.muqamPeopleWithHat(countFor(hat)),
                    ].join('\n'),
                  ),
                  isThreeLine: hat.localizedSees(context) != null,
                  trailing: canEdit ? const Icon(Icons.edit_outlined) : null,
                  onTap: canEdit ? () => _edit(context, room, hats, hat) : null,
                ),
            ],
          ),
        );
      },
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
        takenLevels: {
          for (final h in hats)
            if (h.level != hat?.level) h.level,
        },
      ),
    );
    if (result == null || !context.mounted) return;
    final next = [
      for (final h in hats)
        if (h.level != hat?.level) h,
      ?result.hat,
    ];
    await showFutureLoadingDialog(
      context: context,
      future: () => room.setMuqamHats(next),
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
  final Set<int> takenLevels;

  const _HatDialog({required this.hat, required this.takenLevels});

  @override
  State<_HatDialog> createState() => _HatDialogState();
}

class _HatDialogState extends State<_HatDialog> {
  late final name = TextEditingController(text: widget.hat?.name);
  late final nameAr = TextEditingController(text: widget.hat?.nameAr);
  late final sees = TextEditingController(text: widget.hat?.sees);
  late final seesAr = TextEditingController(text: widget.hat?.seesAr);
  late final level = TextEditingController(text: '${widget.hat?.level ?? ''}');
  String? nameError, levelError;

  @override
  void dispose() {
    for (final c in [name, nameAr, sees, seesAr, level]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final l10n = L10n.of(context);
    final parsed = int.tryParse(level.text.trim());
    setState(() {
      nameError = name.text.trim().isEmpty ? l10n.pleaseFillOut : null;
      levelError = parsed == null || parsed < 0 || parsed > 100
          ? l10n.pleaseEnterANumber
          : widget.takenLevels.contains(parsed)
          ? l10n.muqamHatLevelTaken
          : null;
    });
    if (nameError != null || levelError != null) return;
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    Navigator.of(context).pop(
      _HatEdit(
        MuqamHat(
          level: parsed!,
          name: name.text.trim(),
          nameAr: text(nameAr),
          sees: text(sees),
          seesAr: text(seesAr),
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
      TextInputType? keyboard,
      int maxLines = 1,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        textDirection: direction,
        keyboardType: keyboard,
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
              field(
                level,
                l10n.muqamHatLevel,
                error: levelError,
                keyboard: TextInputType.number,
              ),
              field(sees, l10n.muqamHatSees, maxLines: 3),
              field(
                seesAr,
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
