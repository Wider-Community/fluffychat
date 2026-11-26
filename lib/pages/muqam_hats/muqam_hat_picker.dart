// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// What the picker returns: the hats picked, by name, and a message.
typedef MuqamHatPick = ({List<String> hats, String? message});

/// MUQAM: pick hats in a MUQAM: hats it has, or new ones typed in.
/// Used to ask for hats, to change someone's hats, and to approve an ask.
Future<MuqamHatPick?> showMuqamHatPicker(
  BuildContext context, {
  required Room muqam,
  required String title,
  required String help,
  required String confirm,
  Iterable<String> initial = const [],
  bool withMessage = false,
}) => showDialog<MuqamHatPick>(
  context: context,
  builder: (_) => _MuqamHatPicker(
    muqam: muqam,
    title: title,
    help: help,
    confirm: confirm,
    initial: initial,
    withMessage: withMessage,
  ),
);

class _MuqamHatPicker extends StatefulWidget {
  final Room muqam;
  final String title, help, confirm;
  final Iterable<String> initial;
  final bool withMessage;

  const _MuqamHatPicker({
    required this.muqam,
    required this.title,
    required this.help,
    required this.confirm,
    required this.initial,
    required this.withMessage,
  });

  @override
  State<_MuqamHatPicker> createState() => _MuqamHatPickerState();
}

class _MuqamHatPickerState extends State<_MuqamHatPicker> {
  /// Picked hats, by id, with the name to send.
  late final Map<String, String> picked = {
    for (final name in widget.initial) muqamHatId(name): name,
  };
  final newHat = TextEditingController();
  final message = TextEditingController();

  @override
  void dispose() {
    newHat.dispose();
    message.dispose();
    super.dispose();
  }

  void _addNew() {
    final name = newHat.text.trim();
    if (name.isEmpty) return;
    final existing = widget.muqam.muqamHatNamed(name);
    setState(() {
      picked[existing?.id ?? muqamHatId(name)] = existing?.name ?? name;
      newHat.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final hats = widget.muqam.muqamHatList;
    final known = hats.map((h) => h.id).toSet();
    final fresh = picked.entries.where((e) => !known.contains(e.key)).toList();
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(widget.help, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              for (final hat in hats)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: picked.containsKey(hat.id),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      picked[hat.id] = hat.name;
                    } else {
                      picked.remove(hat.id);
                    }
                  }),
                  title: Text(hat.localizedName(context)),
                  subtitle: hat.localizedAbout(context) == null
                      ? null
                      : Text(hat.localizedAbout(context)!),
                ),
              for (final e in fresh)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: true,
                  onChanged: (_) => setState(() => picked.remove(e.key)),
                  title: Text(e.value),
                  subtitle: Text(l10n.muqamNewHatMark),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: newHat,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addNew(),
                decoration: InputDecoration(
                  labelText: l10n.muqamNewHat,
                  suffixIcon: IconButton(
                    icon: const Icon(Symbols.add_rounded),
                    tooltip: l10n.muqamAddHat,
                    onPressed: _addNew,
                  ),
                ),
              ),
              if (widget.withMessage) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: message,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.muqamMessageToOwners,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () {
            if (newHat.text.trim().isNotEmpty) _addNew();
            Navigator.of(context).pop((
              hats: picked.values.toList(),
              message: message.text.trim().isEmpty ? null : message.text.trim(),
            ));
          },
          child: Text(widget.confirm),
        ),
      ],
    );
  }
}
