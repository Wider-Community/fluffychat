// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/pages/sign_in/view_model/model/public_homeserver_data.dart';
import 'package:fluffychat/utils/sign_in_flows/check_homeserver.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muqam_ui/muqam_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// MUQAM: where the landing page's ways in lead.
abstract class MuqamLandingRoutes {
  static const _langKey = 'muqam.landing.lang';

  /// The landing language someone picked last, if any.
  static Future<MuqamLang?> storedLang() async {
    final code = (await SharedPreferences.getInstance()).getString(_langKey);
    return code == null ? null : MuqamLang.fromCode(code);
  }

  static Future<void> storeLang(MuqamLang lang) async =>
      (await SharedPreferences.getInstance()).setString(_langKey, lang.name);

  /// Sign in (or sign up) on the preset server, or pick a server first.
  /// With the preset server, sign up opens the in-app registration screen
  /// at /home/register.
  static void connect(BuildContext context, {required bool signUp}) {
    final presetHomeserver = AppSettings.presetHomeserver.value;
    if (presetHomeserver.isEmpty) {
      context.go('/home/${signUp ? 'sign_up' : 'sign_in'}');
      return;
    }
    connectToHomeserverFlow(
      PublicHomeserverData(name: presetHomeserver),
      context,
      (snapshot) {},
      signUp,
    );
  }
}

/// MUQAM: the landing home screen people see before they sign in, from the
/// shared muqam_ui blocks, in Arabic or English.
class MuqamLanding extends StatefulWidget {
  const MuqamLanding({super.key});

  @override
  State<MuqamLanding> createState() => _MuqamLandingState();
}

class _MuqamLandingState extends State<MuqamLanding> {
  MuqamLang? _lang;

  @override
  void initState() {
    super.initState();
    MuqamLandingRoutes.storedLang().then((lang) {
      if (lang != null && mounted) setState(() => _lang = lang);
    });
  }

  void _setLang(MuqamLang lang) {
    setState(() => _lang = lang);
    MuqamLandingRoutes.storeLang(lang);
  }

  /// Every way in opens the registration screen (/home/register).
  void _signUp() => MuqamLandingRoutes.connect(context, signUp: true);

  @override
  Widget build(BuildContext context) {
    final lang =
        _lang ??
        MuqamLang.fromCode(Localizations.localeOf(context).languageCode);
    void soon() => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(MuqamLandingStrings(lang).comingSoon)),
    );
    return Scaffold(
      body: MuqamLandingPage(
        lang: lang,
        onLangChanged: _setLang,
        actions: MuqamLandingActions(
          onStartWithSkill: _signUp,
          onCreateTeam: _signUp,
          onInviteCode: _signUp,
          onJoin: _signUp,
          onAboutWider: () => launchUrlString('https://wider.community'),
          onPrivacy: soon,
          onTerms: soon,
        ),
      ),
    );
  }
}
