import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/consent_store.dart';
import '../widgets/common.dart';
import '../services/app_language.dart';

/// แบนเนอร์ขอความยินยอมคุกกี้ แสดงทับหน้าจอด้านล่างจนกว่าผู้ใช้จะตอบ
///
/// ตาม PDPA ต้องให้ผู้ใช้เลือกได้จริง ปุ่มปฏิเสธจึงต้องเด่นเท่าปุ่มยอมรับ
/// และคุกกี้ที่ไม่จำเป็นต้องไม่ทำงานจนกว่าจะได้รับความยินยอม
class CookieBanner extends StatefulWidget {
  final VoidCallback onDecided;
  const CookieBanner({super.key, required this.onDecided});

  @override
  State<CookieBanner> createState() => _CookieBannerState();
}

class _CookieBannerState extends State<CookieBanner> {
  bool _expanded = false;
  bool _analytics = true;

  Future<void> _save(bool analytics) async {
    await ConsentStore.save(analytics: analytics);
    widget.onDecided();
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 700;

    // แบนเนอร์นี้ลอยอยู่เหนือทุกหน้า นอก Scaffold
    // ต้องครอบด้วย Material ไม่งั้นตัวหนังสือจะมีเส้นเหลืองขีดใต้
    // ครอบด้วย AnimatedBuilder เพื่อให้เปลี่ยนภาษาได้ทันที
    return AnimatedBuilder(
      animation: lang,
      builder: (context, _) => Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
        margin: const EdgeInsets.all(AppSpacing.md),
        constraints: const BoxConstraints(maxWidth: 760),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.aqua),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🍪', style: TextStyle(fontSize: 20)),
                const SizedBox(width: AppSpacing.sm),
                Text(tr('cookie.title'), style: AppText.h3),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tr('cookie.body'),
              style: AppText.caption.copyWith(color: AppColors.textLight),
            ),

            if (_expanded) ...[
              const SizedBox(height: AppSpacing.md),
              _row(
                title: tr('cookie.necessary'),
                detail: tr('cookie.necessaryDetail'),
                value: true,
                onChanged: null,
              ),
              _row(
                title: tr('cookie.analytics'),
                detail: tr('cookie.analyticsDetail'),
                value: _analytics,
                onChanged: (v) => setState(() => _analytics = v),
              ),
            ],

            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? tr('cookie.hide') : tr('cookie.settings'),
                      style:
                          AppText.caption.copyWith(color: AppColors.teal)),
                ),
                TextButton(
                  onPressed: () => showPrivacyPolicy(context),
                  child: Text(tr('profile.privacy'),
                      style: AppText.caption
                          .copyWith(color: AppColors.textMuted)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // ปุ่มสองปุ่มน้ำหนักเท่ากัน ให้ผู้ใช้เลือกได้อย่างอิสระจริง
            narrow
                ? Column(
                    children: [
                      SecondaryButton(
                        label: tr('cookie.necessaryOnly'),
                        onPressed: () => _save(false),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PrimaryButton(
                        label: _expanded ? tr('cookie.save') : tr('cookie.acceptAll'),
                        onPressed: () => _save(_expanded ? _analytics : true),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: tr('cookie.necessaryOnly'),
                          onPressed: () => _save(false),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: PrimaryButton(
                          label: _expanded
                              ? tr('cookie.save')
                              : tr('cookie.acceptAll'),
                          onPressed: () =>
                              _save(_expanded ? _analytics : true),
                        ),
                      ),
                    ],
                  ),
          ],
        ),
      ),
      ),
      ),
    );
  }

  Widget _row({
    required String title,
    required String detail,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyRegular),
                Text(detail,
                    style:
                        AppText.hint.copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.teal,
          ),
        ],
      ),
    );
  }
}

/// เปิดนโยบายความเป็นส่วนตัวแบบเต็ม
void showPrivacyPolicy(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      maxChildSize: .95,
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('profile.privacy'), style: AppText.h2),
            Text(tr('privacy.law'),
                style: AppText.hint.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: AppSpacing.lg),
            for (final section in _policySections) ...[
              Text(section.$1, style: AppText.h3),
              const SizedBox(height: AppSpacing.xs),
              Text(section.$2,
                  style: AppText.bodyRegular
                      .copyWith(color: AppColors.textLight, height: 1.7)),
              const SizedBox(height: AppSpacing.lg),
            ],
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    ),
  );
}

/// เนื้อหานโยบายตามภาษาที่เลือก
List<(String, String)> get _policySections =>
    switch (lang.lang) {
      AppLang.th => _policyTh,
      AppLang.en => _policyEn,
      AppLang.zh => _policyZh,
    };

const _policyEn = <(String, String)>[
  (
    '1. Information we collect',
    'Email for travellers and phone number for community hosts, used to verify your identity and sign in\n'
        'Full name, shown on your profile, reviews and when contacting communities\n'
        'Nationality and preferred language, used to tailor the app to you\n'
        'Booking details such as activity, date, time and group size, shared with the community so they can prepare\n'
        'Chat messages with communities, used for communication and to review complaints\n'
        'Reviews and ratings, shown publicly to help others decide'
  ),
  (
    '2. Why we collect and use your data',
    'We use your email as your username to sign in, verify your identity, '
        'notify you about bookings and confirmations from communities, '
        'and contact you if there is a problem with your account.\n\n'
        'We do not use your email for advertising, and we do not sell or disclose your data '
        'to third parties for marketing purposes.'
  ),
  (
    '3. Sharing your data',
    'When you book an activity, your name and phone number are sent to '
        'the host of that community, only to contact you and prepare for your visit.\n'
        'System administrators can access data to investigate complaints '
        'or to keep the system secure.'
  ),
  (
    '4. How long we keep it',
    'We keep your data for as long as your account is active. '
        'When you delete your account, your personal data, trip plans, reviews and messages '
        'are removed from the system.'
  ),
  (
    '5. Your rights',
    'You can request access, correction, deletion or withdraw your consent at any time. '
        'You can edit your details on the profile page, '
        'or permanently delete your account from the delete account menu on the profile page.\n'
        'Withdrawing consent does not affect data processed before the withdrawal.'
  ),
  (
    '6. Cookies',
    'Essential cookies remember your sign-in and cannot be turned off, because the system would not work without them.\n'
        'Analytics cookies count visits anonymously. '
        'You can decline them without affecting how the app works.'
  ),
  (
    '7. Security',
    'Passwords are encrypted and we cannot read them. '
        'All data is sent over encrypted connections, '
        'and access rights are enforced at the database level, '
        'so each user can only see data related to them.'
  ),
  (
    '8. Contact us',
    'If you have questions or want to exercise your legal rights, '
        'contact the system administrator through the help menu in the app.'
  ),
];

const _policyZh = <(String, String)>[
  (
    '1. 我们收集的信息',
    '游客的邮箱和社区负责人的电话号码，用于验证身份和登录\n'
        '姓名，显示在个人资料、评价以及与社区的联系中\n'
        '国籍和偏好语言，用于为您调整显示内容\n'
        '预订信息，包括活动、日期时间和同行人数，会转交给社区以便做好接待准备\n'
        '与社区的聊天消息，用于沟通及处理投诉时核查\n'
        '评价和评分，公开显示以供他人参考'
  ),
  (
    '2. 收集和使用数据的目的',
    '我们使用您的邮箱作为登录用户名，用于验证身份、'
        '通知预订结果和社区的确认信息，'
        '以及在使用出现问题时与您联系。\n\n'
        '我们不会用您的邮箱发送广告，也不会出售或向第三方披露您的数据用于营销。'
  ),
  (
    '3. 数据的披露',
    '当您预订活动时，您的姓名和电话号码会发送给'
        '您所预订社区的负责人，仅用于联系您和准备接待。\n'
        '系统管理员可在处理投诉或维护系统安全时访问数据。'
  ),
  (
    '4. 保存期限',
    '在您的账号有效期间，我们会保存您的数据。'
        '删除账号后，您的个人数据、行程计划、评价和聊天消息将从系统中删除。'
  ),
  (
    '5. 数据主体的权利',
    '您可随时要求查阅、更正、删除数据或撤回同意。'
        '您可以在个人资料页面自行修改信息，'
        '或在个人资料页面的删除账号菜单中永久删除账号。\n'
        '撤回同意不影响撤回前已进行的数据处理。'
  ),
  (
    '6. Cookie',
    '必要 Cookie 用于记住登录状态，无法关闭，否则系统将无法使用。\n'
        '分析 Cookie 用于匿名统计访问量，您可以拒绝，不会影响使用。'
  ),
  (
    '7. 安全',
    '密码经过加密，我们无法读取。'
        '所有数据均通过加密连接传输，'
        '并在数据库层面设置访问权限，'
        '每位用户只能看到与自己相关的数据。'
  ),
  (
    '8. 联系我们',
    '如有疑问或希望行使法定权利，'
        '请通过应用内的帮助菜单联系系统管理员。'
  ),
];

const _policyTh = <(String, String)>[
  (
    '1. ข้อมูลที่เราเก็บ',
    'อีเมล สำหรับนักท่องเที่ยว และหมายเลขโทรศัพท์ สำหรับผู้ดูแลชุมชน '
        'ใช้เพื่อยืนยันตัวตนและเข้าสู่ระบบ\n'
        'ชื่อ-นามสกุล ใช้แสดงในโปรไฟล์ รีวิว และการติดต่อกับชุมชน\n'
        'สัญชาติและภาษาที่ต้องการ ใช้ปรับการแสดงผลให้เหมาะกับผู้ใช้\n'
        'ข้อมูลการจอง ได้แก่ กิจกรรม วันเวลา จำนวนผู้ร่วมเดินทาง '
        'ใช้ส่งต่อให้ชุมชนเตรียมการรองรับ\n'
        'ข้อความสนทนากับชุมชน ใช้สื่อสารและตรวจสอบเมื่อมีข้อร้องเรียน\n'
        'รีวิวและคะแนน ใช้แสดงต่อสาธารณะเพื่อประกอบการตัดสินใจของผู้อื่น'
  ),
  (
    '2. วัตถุประสงค์ในการเก็บและใช้ข้อมูล',
    'เราเก็บอีเมลของคุณเพื่อใช้เป็นชื่อผู้ใช้ในการเข้าสู่ระบบ '
        'ยืนยันตัวตนเมื่อเข้าใช้งาน แจ้งผลการจองและการยืนยันจากชุมชน '
        'และติดต่อกลับกรณีมีปัญหาเกี่ยวกับการใช้งาน\n\n'
        'เราไม่ใช้อีเมลของคุณเพื่อส่งโฆษณา และไม่ขายหรือเปิดเผยข้อมูลของคุณ '
        'ให้บุคคลภายนอกเพื่อวัตถุประสงค์ทางการตลาด'
  ),
  (
    '3. การเปิดเผยข้อมูล',
    'เมื่อคุณจองกิจกรรม ชื่อและหมายเลขโทรศัพท์ของคุณจะถูกส่งให้ '
        'ผู้ดูแลชุมชนที่คุณจอง เพื่อใช้ติดต่อและเตรียมการรองรับเท่านั้น\n'
        'ผู้ดูแลระบบเข้าถึงข้อมูลได้เพื่อตรวจสอบเมื่อมีการร้องเรียน '
        'หรือเพื่อดูแลความปลอดภัยของระบบ'
  ),
  (
    '4. ระยะเวลาจัดเก็บ',
    'เราเก็บข้อมูลของคุณตลอดระยะเวลาที่บัญชียังใช้งานอยู่ '
        'เมื่อคุณลบบัญชี ข้อมูลส่วนบุคคล แผนทริป รีวิว และข้อความสนทนา '
        'จะถูกลบออกจากระบบ'
  ),
  (
    '5. สิทธิของเจ้าของข้อมูล',
    'คุณมีสิทธิขอเข้าถึง ขอแก้ไข ขอลบ และขอถอนความยินยอมได้ทุกเมื่อ '
        'โดยแก้ไขข้อมูลได้เองที่หน้าโปรไฟล์ '
        'หรือลบบัญชีถาวรได้ที่เมนูลบบัญชีในหน้าโปรไฟล์\n'
        'การถอนความยินยอมไม่กระทบการใช้ข้อมูลที่ดำเนินการไปแล้วก่อนหน้านั้น'
  ),
  (
    '6. คุกกี้',
    'คุกกี้ที่จำเป็นใช้จดจำสถานะการเข้าสู่ระบบ ปิดไม่ได้เพราะระบบจะใช้งานไม่ได้\n'
        'คุกกี้เพื่อการวิเคราะห์ใช้นับจำนวนการเข้าชมแบบไม่ระบุตัวตน '
        'คุณเลือกปฏิเสธได้โดยไม่กระทบการใช้งาน'
  ),
  (
    '7. ความปลอดภัย',
    'รหัสผ่านถูกเข้ารหัสและเราไม่สามารถอ่านได้ '
        'ข้อมูลทั้งหมดส่งผ่านการเชื่อมต่อที่เข้ารหัส '
        'และระบบกำหนดสิทธิ์การเข้าถึงในระดับฐานข้อมูล '
        'ผู้ใช้แต่ละคนจึงเห็นได้เฉพาะข้อมูลที่เกี่ยวข้องกับตนเท่านั้น'
  ),
  (
    '8. ติดต่อเรา',
    'หากมีข้อสงสัยหรือต้องการใช้สิทธิตามกฎหมาย '
        'ติดต่อผู้ดูแลระบบผ่านเมนูช่วยเหลือในแอป'
  ),
];