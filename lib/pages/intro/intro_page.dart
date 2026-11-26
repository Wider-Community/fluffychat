// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/intro/flows/restore_backup_flow.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/muqam_mark.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// MUQAM: the start page. The MUQAM mark draws itself on Void (the bars
/// slide in, the point appears, the lines reach out to the bars), then the
/// wordmark and the promise rise in, then the buttons. On Void in every
/// theme, as in the brand guide.
class IntroPage extends StatefulWidget {
  final bool isLoading, hasPresetHomeserver;
  final String? loggingInToHomeserver, welcomeText;
  final VoidCallback login, signUp;

  const IntroPage({
    required this.isLoading,
    required this.loggingInToHomeserver,
    super.key,
    required this.hasPresetHomeserver,
    required this.welcomeText,
    required this.login,
    required this.signUp,
  });

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    // People who turned motion off see the finished page straight away.
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  /// Fades and lifts [child] in during [begin]..[end] of the opening.
  Widget _rise(double begin, double end, Widget child) {
    final curve = CurvedAnimation(
      parent: _intro,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.25),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final addMultiAccount = Matrix.of(
      context,
    ).widget.clients.any((client) => client.isLogged());
    final loggingInToHomeserver = widget.loggingInToHomeserver;
    final wide = MediaQuery.sizeOf(context).width > 700;

    return Theme(
      data: Theme.of(context).copyWith(
        brightness: Brightness.dark,
        colorScheme: Theme.of(context).colorScheme.copyWith(
          brightness: Brightness.dark,
          primary: MuqamBrand.lapis,
          onPrimary: MuqamBrand.voidColor,
          surface: MuqamBrand.voidColor,
          onSurface: Colors.white,
          onSurfaceVariant: MuqamBrand.mist,
        ),
      ),
      child: MuqamVoidBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            centerTitle: true,
            title: addMultiAccount ? Text(l10n.addAccount) : null,
            actions: [
              PopupMenuButton(
                iconColor: Colors.white,
                useRootNavigator: true,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    onTap: widget.isLoading
                        ? null
                        : () => restoreBackupFlow(context),
                    child: Row(
                      mainAxisSize: .min,
                      spacing: 12,
                      children: [
                        const Icon(Symbols.import_export_rounded),
                        Expanded(
                          child: Text(
                            L10n.of(context).hydrate,
                            maxLines: 1,
                            overflow: .ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    onTap: () =>
                        launchUrlString(AppSettings.privacyPolicy.value),
                    child: Row(
                      mainAxisSize: .min,
                      spacing: 12,
                      children: [
                        const Icon(Symbols.privacy_tip_rounded),
                        Text(L10n.of(context).privacy),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    onTap: () => PlatformInfos.showDialog(context),
                    child: Row(
                      mainAxisSize: .min,
                      spacing: 12,
                      children: [
                        const Icon(Symbols.info_rounded),
                        Text(L10n.of(context).about),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: widget.isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: .center,
                    spacing: 16,
                    children: [
                      const CircularProgressIndicator.adaptive(),
                      if (loggingInToHomeserver != null)
                        Text(
                          l10n.logInTo(loggingInToHomeserver),
                          style: const TextStyle(color: MuqamBrand.mist),
                        ),
                    ],
                  ),
                )
              : SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 460,
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                              ),
                              child: Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  const Spacer(flex: 3),
                                  Center(
                                    child: MuqamAnimatedMark(
                                      progress: _intro.drive(
                                        CurveTween(
                                          curve: const Interval(0, 0.62),
                                        ),
                                      ),
                                      height: wide ? 120 : 92,
                                    ),
                                  ),
                                  SizedBox(height: wide ? 40 : 32),
                                  _rise(
                                    0.56,
                                    0.74,
                                    Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: MuqamWordmark(
                                          size: wide ? 40 : 30,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: wide ? 28 : 22),
                                  _rise(0.66, 0.84, const _Promise()),
                                  const SizedBox(height: 18),
                                  _rise(
                                    0.74,
                                    0.92,
                                    Text(
                                      widget.welcomeText ??
                                          l10n.muqamPromiseSecond,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        height: 1.5,
                                        color: MuqamBrand.muted,
                                      ),
                                    ),
                                  ),
                                  const Spacer(flex: 4),
                                  _rise(
                                    0.8,
                                    1,
                                    Column(
                                      mainAxisSize: .min,
                                      crossAxisAlignment: .stretch,
                                      spacing: 12,
                                      children: [
                                        _BrandButton(
                                          label: l10n.createNewAccount,
                                          onPressed: widget.signUp,
                                          filled: true,
                                        ),
                                        _BrandButton(
                                          label: l10n.signIn,
                                          onPressed: widget.login,
                                          filled: false,
                                        ),
                                        if (!widget.hasPresetHomeserver)
                                          TextButton(
                                            onPressed: () async {
                                              final client = await Matrix.of(
                                                context,
                                              ).getLoginClient();
                                              if (!context.mounted) return;
                                              context.go(
                                                '${GoRouterState.of(context).uri.path}/login',
                                                extra: client,
                                              );
                                            },
                                            child: Text(
                                              l10n.loginWithMatrixId,
                                              style: const TextStyle(
                                                color: MuqamBrand.mist,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 36),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// MUQAM: the promise in both languages, as in the brand guide: English in
/// IBM Plex Serif Light Italic, Arabic in IBM Plex Sans Arabic SemiBold.
class _Promise extends StatelessWidget {
  const _Promise();

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 700;
    final size = wide ? 26.0 : 22.0;
    return Column(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        Text(
          'Take your place.',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'IBMPlexSerif',
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w300,
            fontSize: size,
            height: 1.25,
            color: MuqamBrand.mist,
          ),
        ),
        Text(
          'تبوّأ مُقامك.',
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
            fontSize: size,
            height: 1.4,
            color: MuqamBrand.mist,
          ),
        ),
      ],
    );
  }
}

/// MUQAM: the start page buttons: Lapis on Void, or a Lapis outline, with
/// the family's 12 radius.
class _BrandButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  const _BrandButton({
    required this.label,
    required this.onPressed,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const size = Size.fromHeight(54);
    final text = TextStyle(
      fontFamily: Theme.of(context).textTheme.labelLarge?.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );
    if (filled) {
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: MuqamBrand.lapis,
          foregroundColor: MuqamBrand.voidColor,
          minimumSize: size,
          shape: shape,
          textStyle: text,
        ),
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: size,
        shape: shape,
        textStyle: text,
        side: BorderSide(color: MuqamBrand.lapis.withValues(alpha: 0.55)),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
