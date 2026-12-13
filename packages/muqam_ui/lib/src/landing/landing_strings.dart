// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/widgets.dart';

/// The two languages of the landing design.
enum MuqamLang {
  ar,
  en;

  TextDirection get direction =>
      this == MuqamLang.ar ? TextDirection.rtl : TextDirection.ltr;

  Locale get locale => Locale(name);

  MuqamLang get other => this == MuqamLang.ar ? MuqamLang.en : MuqamLang.ar;

  static MuqamLang fromCode(String? code) =>
      code == 'ar' ? MuqamLang.ar : MuqamLang.en;
}

/// One step of "How it works".
class MuqamStepText {
  final String title, body;
  const MuqamStepText(this.title, this.body);
}

/// Every word on the landing page, in Arabic and English, exactly as in
/// the design.
class MuqamLandingStrings {
  final MuqamLang lang;
  const MuqamLandingStrings(this.lang);

  bool get _ar => lang == MuqamLang.ar;
  String _t(String ar, String en) => _ar ? ar : en;

  String get brand => _t('مُقام', 'MUQAM');
  String get navAbout => _t('من نحن', 'About us');
  String get navHow => _t('كيف يعمل', 'How it works');
  String get join => _t('شارك', 'Join');
  String get startWithSkill => _t('ابدأ بمهارتك', 'Start with your skill');
  String get createTeam =>
      _t('أنشئ فريقًا لمشروعك', 'Create a team for your project');
  String get inviteCode => _t('لديك رمز دعوة؟', 'Have an invite code?');

  String get pill => _t('مجتمع مُقام · من وايدر', 'MUQAM Community · by Wider');
  String get headline1 => _t('مهارتك', 'Your skill');
  String get headline2 => _t('تكمّل فريقًا', 'completes a team');
  String get headline3 => _t('وتكبر معه.', 'and grows with it.');
  String get lead => _t(
    'مُقام من وايدر يجمع أصحاب المهارات بأصحاب المشاريع. انضم بمهارتك، أو أكمل فريق مشروعك.',
    "MUQAM by Wider connects skill owners with project owners. Join with your skill, or complete your project's team.",
  );
  String get seatWelcome =>
      _t('أهلًا بك، هذا مكانك.', 'Welcome, this seat is yours.');
  String get seatSaved => _t('محجوز لك', 'Saved for you');
  String get seatIn => _t('أنت هنا', "You're in");
  String get seatCaption =>
      _t('مكان شاغر… يكتمل بك.', 'An open seat… completed by you.');

  String get aboutKicker => _t('من نحن', 'About us');
  String get aboutCommunity =>
      _t('مجتمع مُقام من وايدر', 'MUQAM Community, by Wider');
  String get aboutPromise =>
      _t('بالتكامل نصنع الإمكان', 'Together, we make it possible');

  String get howKicker => _t('كيف يعمل', 'How it works');
  String get howHeading =>
      _t('أربع خطوات إلى فريقك', 'Four steps to your team');
  List<MuqamStepText> get steps => _ar
      ? const [
          MuqamStepText(
            'افتح حسابك',
            'اكتب اسمك وبريدك ومهارتك، ثم أكّد بريدك.',
          ),
          MuqamStepText(
            'اطلب مكانًا، أو أنشئ فريقًا لمشروعك',
            'اطلب مكانًا في مشروع يحتاج مهارتك، أو أنشئ فريقًا لمشروعك.',
          ),
          MuqamStepText(
            'يكتمل الفريق',
            'بعد موافقة الإدارة، يكتمل الفريق بالطلبات والدعوات والترشيحات.',
          ),
          MuqamStepText(
            'اعملوا معًا',
            'في غرفة عامة وغرف للفرق، تتحدثون وتتبادلون الملفات.',
          ),
        ]
      : const [
          MuqamStepText(
            'Open your account',
            'Add your name, email and skill, then verify your email.',
          ),
          MuqamStepText(
            'Request a seat or create a muqam',
            'Request a seat in a muqam that needs your skill, or Create a team for your project.',
          ),
          MuqamStepText(
            'The team completes',
            'Once the admins approve, the team fills up through requests, invites and recommendations.',
          ),
          MuqamStepText(
            'Work together',
            'In a general room and team rooms, you talk and share files.',
          ),
        ];

  String get play => _t('شغّل الشرح', 'Play');
  String get pause => _t('أوقف الشرح', 'Pause');
  String get sceneLabel =>
      _t('شرح متحرك لخطوات مُقام', 'Animated walkthrough of MUQAM steps');
  String get chipDesign => _t('تصميم المنتج', 'Product design');
  String get chipResearch => _t('بحث المستخدمين', 'User research');
  String get emailVerified => _t('✓ أكّدنا بريدك', '✓ Email verified');
  String get openSeat => _t('مكان شاغر', 'Open seat');
  String get teamName => _t('فريق حراك', 'Hirak team');
  String seatsOf(int n) => _t('$n من 5 أماكن', '$n of 5 seats');
  String get wayRequest => _t('طلب', 'Request');
  String get wayRequestBody => _t(
    'مقيم يطلب مكانًا، ويوافق المالك',
    'A member asks for a seat, the owner approves',
  );
  String get wayInvite => _t('دعوة', 'Invite');
  String get wayInviteBody => _t(
    'المالك يدعو مقيمًا، فيقبل',
    'The owner invites a member, who accepts',
  );
  String get wayRecommend => _t('ترشيح', 'Recommendation');
  String get wayRecommendBody => _t(
    'الإدارة ترشّح عضوًا يناسب المكان',
    'Admins recommend a member who fits',
  );
  String get teamCompleted => _t('✓ اكتمل الفريق', '✓ Team completed');
  String get generalRoom => _t('الغرفة العامة', 'General room');
  String get chatAttached => _t('أرفقت النسخة الثانية', 'I attached version 2');
  String get chatFile => _t('📎 الشاشة-2.pdf', '📎 screen-2.pdf');
  String get chatReply =>
      _t('ممتاز، نراجعها اليوم', 'Great, we review it today');

  String get tracksKicker => _t('مساران', 'Two tracks');
  String get tracksHeading => _t(
    'وتستطيع أن تشارك معنا بالمسارين',
    'and you can take part with us on both tracks',
  );
  String get trackSkillTitle => _t('مجتمع مهارتك', 'Your skill community');
  String get trackSkillBody => _t(
    'تتعلم من أصحاب مهارتك وتتطوّر معهم كل أسبوع.',
    'You learn from people with your skill and grow with them every week.',
  );
  String get trackProjectTitle => _t('فرق المشاريع', 'Project teams');
  String get trackProjectBody => _t(
    'تأخذ مكانك في فريق، ويبقى المشروع في سجلك.',
    'You take your seat in a team, and the project stays on your record.',
  );

  String get ctaHeading => _t(
    'عندك مشروع ينقصه أفراد في فريقك؟',
    'Have a project missing people on your team?',
  );
  String get ctaBody => _t(
    'أنشئ فريقًا لمشروعك، وتقترح عليك الإدارة أشخاصًا يناسبونه.',
    'Create a team for your project, and the admins suggest people who fit it.',
  );
  String get ctaOrSkill => _t('أو ابدأ بمهارتك', 'or start with your skill');

  String get aboutWider => _t('عن وايدر', 'About Wider');
  String get privacy => _t('الخصوصية', 'Privacy');
  String get terms => _t('الشروط', 'Terms');
  String get otherLanguage => _t('English', 'العربية');
  String get copyright => _t('وايدر 2026 ©', 'Wider 2026 ©');

  // The registration placeholder, until the real screen is built.
  String get joinTitle =>
      _t('أنشئ حسابك في مُقام', 'Create your MUQAM account');
  String get joinSoon => _t(
    'شاشة التسجيل قادمة في الخطوة التالية. هنا ستكتب اسمك وبريدك ومهارتك، ثم تؤكّد بريدك.',
    'The registration screen comes in the next step. Here you will add your name, email and skill, then verify your email.',
  );
  String get joinBack => _t('العودة إلى الرئيسية', 'Back to home');
  String get joinHaveAccount =>
      _t('لديك حساب؟ سجّل الدخول', 'Have an account? Sign in');
  String get comingSoon => _t('قريبًا', 'Coming soon');
}
