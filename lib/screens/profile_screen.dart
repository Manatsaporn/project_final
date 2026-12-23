import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'login_screen.dart';
import 'consent_screens.dart';
import '../services/consent_store.dart';
import '../services/app_language.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([appState, lang]),
      builder: (context, _) => Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl, AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: InitialAvatar(name: appState.userName, size: 68),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(appState.userName,
                    style: AppText.h1.copyWith(color: Colors.white)),
                Text(appState.userEmail,
                    style: AppText.caption.copyWith(color: AppColors.aqua)),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                      '${appState.userRole == 'ผู้นำชุมชน' ? '🏘️' : '👤'} '
                      '${trData(appState.userRole)}',
                      style: AppText.hint.copyWith(color: Colors.white)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                Text(tr('profile.accountSection'),
                    style: AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                MenuListItem(
                  emoji: '👤',
                  label: tr('profile.personal'),
                  onTap: () => _editProfile(context),
                ),
                MenuListItem(
                  emoji: '🔔',
                  label: tr('profile.notifications'),
                  trailingText: appState.notificationsOn
                      ? tr('profile.on')
                      : tr('profile.off'),
                  onTap: () => _notificationSheet(context),
                ),
                MenuListItem(
                  emoji: '🌐',
                  label: tr('common.language'),
                  trailingText: appState.language,
                  onTap: () => _languageSheet(context),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(tr('profile.otherSection'),
                    style: AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                MenuListItem(
                  emoji: '🛡️',
                  label: tr('profile.privacy'),
                  onTap: () => showPrivacyPolicy(context),
                ),
                MenuListItem(
                  emoji: '🍪',
                  label: tr('profile.cookies'),
                  trailingText: tr('profile.changeable'),
                  onTap: () => _resetConsent(context),
                ),
                MenuListItem(
                  emoji: '📄',
                  label: tr('profile.terms'),
                  onTap: () => _infoSheet(
                      context, tr('profile.terms'), tr('profile.termsBody')),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _logout(context),
                    style: OutlinedButton.styleFrom(
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md)),
                    ),
                    child: Text('⏻ ${tr('profile.logout')}',
                        style: AppText.body.copyWith(color: AppColors.danger)),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(tr('profile.dangerSection'),
                    style: AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                DangerButton(
                  label: '🗑️ ${tr('profile.deleteAccount')}',
                  onPressed: () => _deleteAccount(context),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(tr('profile.deleteHint'),
                    textAlign: TextAlign.center,
                    style: AppText.hint.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- แก้ไขข้อมูลส่วนตัว ----------
  void _editProfile(BuildContext context) {
    final nameCtrl = TextEditingController(text: appState.userName);
    final emailCtrl = TextEditingController(text: appState.userEmail);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          top: AppSpacing.xl,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('profile.personal'), style: AppText.h3),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
                hint: tr('profile.fullName'),
                icon: Icons.person_outline,
                controller: nameCtrl),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
                hint: tr('profile.email'), icon: Icons.mail_outline, controller: emailCtrl),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: tr('common.save'),
              onPressed: () {
                appState.updateProfile(
                    name: nameCtrl.text, email: emailCtrl.text);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr('profile.saved'))),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------- การแจ้งเตือน ----------
  void _notificationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: StatefulBuilder(
          builder: (ctx, setSheet) => Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('profile.notifications'), style: AppText.h3),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.teal,
                  value: appState.notificationsOn,
                  title: Text(tr('profile.notifyTitle'), style: AppText.body),
                  subtitle: Text(tr('profile.notifySub'),
                      style:
                          AppText.hint.copyWith(color: AppColors.textMuted)),
                  onChanged: (v) {
                    appState.toggleNotifications(v);
                    setSheet(() {});
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- ภาษา ----------
  void _languageSheet(BuildContext context) {
    const options = [('TH', 'ไทย'), ('EN', 'English'), ('CN', '中文')];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('profile.chooseLang'), style: AppText.h3),
              const SizedBox(height: AppSpacing.md),
              for (final o in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(o.$2, style: AppText.body),
                  trailing: appState.language == o.$1
                      ? const Icon(Icons.check, color: AppColors.teal)
                      : null,
                  onTap: () {
                    appState.setLanguage(o.$1);
                    // เปลี่ยนภาษาของทั้งแอปด้วย ไม่ใช่แค่บันทึกในโปรไฟล์
                    lang.set(LanguageStore.fromCode(o.$1));
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- ข้อความยาว ----------
  /// ถอนความยินยอมคุกกี้ ระบบจะถามใหม่ตอนเปิดแอปครั้งถัดไป
  void _resetConsent(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text(tr('profile.cookieResetTitle'), style: AppText.h3),
        content: Text(
          tr('profile.cookieResetBody'),
          style: AppText.bodyRegular.copyWith(color: AppColors.textLight),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('common.cancel'),
                style: AppText.caption.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              await ConsentStore.reset();
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(tr('profile.cookieResetDone'))),
              );
            },
            child: Text(tr('profile.cookieResetBtn'),
                style: AppText.caption.copyWith(
                    color: AppColors.teal, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _infoSheet(BuildContext context, String title, String body) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.h3),
              const SizedBox(height: AppSpacing.md),
              Text(body,
                  style: AppText.bodyRegular
                      .copyWith(color: AppColors.textLight)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- ออกจากระบบ ----------
  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text(tr('profile.logoutTitle'), style: AppText.h3),
        content: Text(tr('profile.logoutBody'),
            style: AppText.bodyRegular),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr('common.cancel'),
                style: AppText.body.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              appState.logout();
              Navigator.of(ctx).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: Text(tr('profile.logout'),
                style: AppText.body.copyWith(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  // ---------- ลบบัญชี ----------
  void _deleteAccount(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text(tr('profile.deleteTitle'), style: AppText.h3),
        content: Text(
          tr('profile.deleteBody'),
          style: AppText.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr('common.cancel'),
                style: AppText.body.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();

              // ลบข้อมูลในฐานข้อมูลจริง ไม่ใช่แค่ออกจากระบบ
              final ok = await appState.deleteAccount();
              if (!context.mounted) return;

              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.danger,
                    content: Text(tr('profile.deleteFail')),
                  ),
                );
                return;
              }

              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(tr('profile.deleteDone'))),
              );
            },
            child: Text(tr('profile.deleteBtn'),
                style: AppText.body.copyWith(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}