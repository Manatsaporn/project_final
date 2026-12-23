import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../services/app_language.dart';
import '../widgets/common.dart';
import 'main_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _hidePassword = true;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? _emailError;
  String? _passError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  bool _busy = false;

  /// ผู้ดูแลชุมชนล็อกอินด้วยเบอร์โทร ระบบแปลงเป็นอีเมลภายในให้อัตโนมัติ
  /// ถ้าพิมพ์เป็นตัวเลขล้วนถือว่าเป็นเบอร์โทร
  String _toLoginEmail(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 9 && !input.contains('@')) {
      return '$digits@pukgo.local';
    }
    return input;
  }

  Future<void> _login() async {
    final input = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final email = _toLoginEmail(input);

    setState(() {
      _emailError = input.isEmpty
          ? tr('login.errEmail')
          : (!email.contains('@') ? tr('login.errEmailFormat') : null);
      _passError = pass.isEmpty ? tr('login.errPassword') : null;
    });
    if (_emailError != null || _passError != null) return;

    setState(() => _busy = true);
    final error = await appState.signIn(email: email, password: pass);
    if (!mounted) return;
    setState(() => _busy = false);

    if (error == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
      return;
    }

    // ยังไม่เคยสมัคร → ชวนไปหน้าสมัครสมาชิก
    if (error == AppState.noAccount) {
      setState(() => _emailError = tr('login.errNoAccount'));
      _showRegisterPrompt(input);
      return;
    }

    // มีบัญชีแต่กรอกผิด → เตือนที่ช่องกรอกตรง ๆ ไม่ต้องเด้งป๊อปอัพ
    if (error == AppState.wrongPassword) {
      setState(() {
        _emailError = null;
        _passError = tr('login.errWrong');
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(tr('login.errWrongLong'))),
            ],
          ),
        ),
      );
      return;
    }

    setState(() => _passError = error);
  }

  /// ป๊อปอัพแจ้งว่ายังไม่มีบัญชี พร้อมทางลัดไปหน้าสมัครสมาชิก
  void _showRegisterPrompt(String email) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: Row(
          children: [
            const Icon(Icons.person_off_outlined, color: AppColors.coral),
            const SizedBox(width: AppSpacing.sm),
            Text(tr('login.promptTitle'), style: AppText.h3),
          ],
        ),
        content: Text(
          tr('login.notFoundBody').replaceAll('{email}', email),
          style: AppText.bodyRegular.copyWith(color: AppColors.textLight),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('common.cancel'),
                style: AppText.caption.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _openRegister();
            },
            child: Text(tr('login.register'),
                style: AppText.caption.copyWith(
                    color: AppColors.teal, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// เปิดหน้าสมัครสมาชิก สมัครเสร็จจะได้อีเมลกลับมาเติมให้อัตโนมัติ
  Future<void> _openRegister() async {
    final registered = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    if (!mounted || registered == null) return;
    setState(() {
      _emailCtrl.text = registered;
      _passCtrl.clear();
      _emailError = null;
      _passError = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('login.registered'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    // วาดใหม่เมื่อเปลี่ยนภาษา
    return AnimatedBuilder(
      animation: lang,
      builder: (context, _) => Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(
              children: [
                // ตัวเลือกภาษาอยู่มุมขวาบน เลือกได้ก่อนเข้าสู่ระบบ
                Align(
                  alignment: Alignment.centerRight,
                  child: _languageSwitch(),
                ),
                const SizedBox(height: AppSpacing.md),
                const Text('🌴', style: TextStyle(fontSize: 44)),
                const SizedBox(height: AppSpacing.md),
                Text('Pukgo', style: AppText.display.copyWith(color: Colors.white)),
                Text('${lang.isThai ? 'ภูโก · ' : ''}${tr('app.tagline')}',
                    style: AppText.caption.copyWith(color: AppColors.aqua)),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('login.submit'), style: AppText.h1),
                  const SizedBox(height: AppSpacing.xs),
                  Text(tr('login.subtitle'),
                      style: AppText.caption.copyWith(color: AppColors.textLight)),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    style: AppText.bodyRegular,
                    decoration: InputDecoration(
                      hintText: tr('login.email'),
                      errorText: _emailError,
                      prefixIcon: const Icon(Icons.mail_outline,
                          size: 18, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _hidePassword,
                    style: AppText.bodyRegular,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      hintText: tr('login.password'),
                      errorText: _passError,
                      prefixIcon: const Icon(Icons.lock_outline,
                          size: 18, color: AppColors.textMuted),
                      suffixIcon: IconButton(
                        icon: Icon(
                            _hidePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            size: 18,
                            color: AppColors.textMuted),
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: _busy ? tr('login.busy') : tr('login.submit'),
                    onPressed: _busy ? null : _login,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: GestureDetector(
                      onTap: _openRegister,
                      child: RichText(
                        text: TextSpan(
                          style: AppText.caption
                              .copyWith(color: AppColors.textLight),
                          children: [
                            TextSpan(text: tr('login.noAccount')),
                            TextSpan(
                              text: tr('login.register'),
                              style: AppText.caption.copyWith(
                                  color: AppColors.teal,
                                  fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// ปุ่มสลับภาษา วางบนหัวเรื่องให้เลือกได้ตั้งแต่ยังไม่เข้าสู่ระบบ
  Widget _languageSwitch() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _langChip('ไทย', AppLang.th),
          _langChip('EN', AppLang.en),
        ],
      ),
    );
  }

  Widget _langChip(String label, AppLang value) {
    final selected = lang.lang == value;
    return GestureDetector(
      onTap: () => lang.set(value),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(label,
            style: AppText.hint.copyWith(
              color: selected ? AppColors.teal : Colors.white,
              fontWeight: FontWeight.w700,
            )),
      ),
    );
  }

}