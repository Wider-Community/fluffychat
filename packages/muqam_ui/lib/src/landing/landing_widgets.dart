// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

enum MuqamButtonKind { primary, white, outline, sky }

/// The buttons of the landing design.
class MuqamButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final MuqamButtonKind kind;
  final double height;
  final double padding;
  final bool expand;

  const MuqamButton({
    required this.label,
    required this.onPressed,
    this.kind = MuqamButtonKind.primary,
    this.height = 44,
    this.padding = 20,
    this.expand = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (kind) {
      MuqamButtonKind.primary => (
        MuqamColors.royal600,
        MuqamColors.white,
        null,
      ),
      MuqamButtonKind.white => (MuqamColors.white, MuqamColors.lapis900, null),
      MuqamButtonKind.outline => (
        const Color(0x00000000),
        MuqamColors.white,
        const Color(0x99FFFFFF),
      ),
      MuqamButtonKind.sky => (MuqamColors.lapis400, MuqamColors.lapis950, null),
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: border == null ? BorderSide.none : BorderSide(color: border),
    );
    return Semantics(
      button: true,
      child: Material(
        color: bg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            height: height,
            width: expand ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: MuqamType.style(14, weight: 500, color: fg, height: 1.2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An underlined text link.
class MuqamLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  final int weight;
  final bool underline;

  const MuqamLink({
    required this.label,
    required this.onTap,
    this.color = MuqamColors.white,
    this.size = 13,
    this.weight = 500,
    this.underline = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            style: MuqamType.style(
              size,
              weight: weight,
              color: color,
              decoration: underline ? TextDecoration.underline : null,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The small blue line above a section heading.
class MuqamKicker extends StatelessWidget {
  final String text;
  final TextAlign align;
  const MuqamKicker(this.text, {this.align = TextAlign.start, super.key});

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: MuqamType.style(14, color: MuqamColors.royal600),
  );
}

/// A section heading.
class MuqamHeading extends StatelessWidget {
  final String text;
  final TextAlign align;
  const MuqamHeading(this.text, {this.align = TextAlign.start, super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: align,
      style: MuqamType.style(18, weight: 600, height: 1.5),
    ),
  );
}

/// Keeps a section's content to the design width and centres it.
class MuqamContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const MuqamContent({
    required this.child,
    this.maxWidth = MuqamBreakpoints.maxContent,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
