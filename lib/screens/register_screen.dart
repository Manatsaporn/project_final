import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../services/supabase_service.dart';
import '../services/app_language.dart';
import '../widgets/common.dart';
import 'consent_screens.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _role = 0; // 0 = นักท่องเที่ยว, 1 = คนในชุมชน
  String _language = 'ไทย';
  String _nationality = 'ไทย';

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _communityError;
  String? _phoneError;
  String? _passError;
  String? _confirmError;

  /// อำเภอทั้งหมดของจังหวัดภูเก็ต

  /// สัญชาติที่พบบ่อยของนักท่องเที่ยวในภูเก็ต
  static const _nationalities = [
    'ไทย',
    'จีน',
    'รัสเซีย',
    'อินเดีย',
    'มาเลเซีย',
    'เกาหลีใต้',
    'ออสเตรเลีย',
    'สหราชอาณาจักร',
    'เยอรมนี',
    'สหรัฐอเมริกา',
    'อื่นๆ',
  ];

  @override
  void initState() {
    super.initState();
    _loadCommunities();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  bool _busy = false;

  /// ความยินยอมตาม PDPA ต้องติ๊กเองเท่านั้น ห้ามติ๊กไว้ล่วงหน้า
  bool _pdpaAccepted = false;
  String? _pdpaError;

  /// ชุมชนที่ยังไม่มีผู้ดูแล โหลดจากฐานข้อมูลตอนเปิดหน้า
  List<(String, String)> _availableCommunities = [];
  String? _selectedCommunityId;
  bool _loadingCommunities = true;

  Future<void> _loadCommunities() async {
    try {
      final rows = await SupabaseService.fetchUnclaimedCommunities();
      if (!mounted) return;
      setState(() {
        _availableCommunities = rows;
        _loadingCommunities = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingCommunities = false);
    }
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final pass = _passCtrl.text;

    // ฝั่งผู้ดูแลชุมชนใช้เบอร์โทรแทนอีเมล
    // ระบบสร้างอีเมลภายในจากเบอร์ให้เอง เพราะ Supabase ต้องใช้อีเมลยืนยันตัวตน
    final loginEmail = _role == 1 ? '$phone@pukgo.local' : email;

    setState(() {
      _nameError = name.isEmpty ? tr('reg.errName') : null;
      _emailError = _role == 1
          ? null
          : (email.isEmpty
              ? tr('reg.errEmail')
              : (!email.contains('@') ? tr('reg.errEmailFormat') : null));
      _phoneError = _role == 0
          ? null
          : (phone.length < 9 ? tr('reg.errPhone') : null);
      _communityError = (_role == 1 && _selectedCommunityId == null)
          ? tr('reg.errCommunity')
          : null;
      _passError = pass.length < 6 ? tr('reg.errPassword') : null;
      _confirmError = _confirmCtrl.text != pass ? tr('reg.errConfirm') : null;
      _pdpaError =
          _pdpaAccepted ? null : tr('pdpa.errRequired');
    });

    if (_nameError != null ||
        _emailError != null ||
        _phoneError != null ||
        _communityError != null ||
        _passError != null ||
        _confirmError != null ||
        _pdpaError != null) {
      return;
    }

    setState(() => _busy = true);
    final error = await appState.signUp(
      email: loginEmail,
      password: pass,
      fullName: name,
      role: _role == 0 ? 'นักท่องเที่ยว' : 'ผู้นำชุมชน',
      nationality: _role == 0 ? _nationality : null,
      phone: _role == 1 ? phone : null,
      communityId: _role == 1 ? _selectedCommunityId : null,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      setState(() {
        if (_role == 1) {
          _phoneError = error;
        } else {
          _emailError = error;
        }
      });
      // เคยสมัครไว้แล้ว ไม่ต้องสมัครซ้ำ ชวนกลับไปเข้าสู่ระบบเลย
      if (error == tr('reg.errTaken')) {
        _showAlreadyRegistered(_role == 1 ? phone : email);
      }
      return;
    }

    // ส่งข้อมูลกลับไปหน้าเข้าสู่ระบบ เพื่อเติมให้อัตโนมัติ
    // ผู้ดูแลชุมชนส่งเบอร์โทรกลับไป จะได้กรอกเบอร์เดิมเข้าสู่ระบบได้เลย
    Navigator.of(context).pop(_role == 1 ? phone : email);
  }

  /// ดรอปดาวน์เลือกชุมชนที่ยังไม่มีผู้ดูแล
  /// หนึ่งชุมชนมีผู้ดูแลได้คนเดียว ชุมชนที่ถูกจับจองแล้วจะไม่ขึ้นในรายการ
  Widget _communityPicker() {
    if (_loadingCommunities) {
      return Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: const Color(0xFFE3EBEB), width: 1.5),
        ),
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_availableCommunities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.aquaLight,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, size: 18, color: AppColors.teal),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                tr('reg.communityFull'),
                style: AppText.hint.copyWith(color: AppColors.teal),
              ),
            ),
          ],
        ),
      );
    }

    return DropdownButtonFormField<String>(
      value: _selectedCommunityId,
      isExpanded: true,
      borderRadius: BorderRadius.circular(AppRadius.md),
      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.teal),
      decoration: InputDecoration(
        hintText: tr('reg.community'),
        errorText: _communityError,
        prefixIcon: const Icon(Icons.holiday_village_outlined,
            size: 18, color: AppColors.textMuted),
      ),
      style: AppText.bodyRegular.copyWith(color: AppColors.text),
      items: [
        for (final c in _availableCommunities)
          DropdownMenuItem(value: c.$1, child: Text(c.$2)),
      ],
      onChanged: (v) => setState(() => _selectedCommunityId = v),
    );
  }

  /// กล่องขอความยินยอมตาม PDPA
  /// ต้องบอกชัดว่าเก็บอะไรและเอาไปทำอะไร ก่อนที่ผู้ใช้จะกดยินยอม
  Widget _pdpaConsent() {
    final isLeader = _role == 1;
    final identifier = isLeader ? tr('reg.idPhone') : tr('reg.idEmail');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: _pdpaError == null
              ? const Color(0xFFE3EBEB)
              : AppColors.danger,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: Checkbox(
                  value: _pdpaAccepted,
                  activeColor: AppColors.teal,
                  onChanged: (v) => setState(() {
                    _pdpaAccepted = v ?? false;
                    if (_pdpaAccepted) _pdpaError = null;
                  }),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  tr('reg.pdpaText').replaceAll('{id}', identifier),
                  style: AppText.hint
                      .copyWith(color: AppColors.textLight, height: 1.6),
                ),
              ),
            ],
          ),
          if (_pdpaError != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs, left: 36),
              child: Text(_pdpaError!,
                  style: AppText.hint.copyWith(color: AppColors.danger)),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => showPrivacyPolicy(context),
              child: Text(tr('pdpa.readFull'),
                  style: AppText.hint.copyWith(
                      color: AppColors.teal,
                      decoration: TextDecoration.underline)),
            ),
          ),
        ],
      ),
    );
  }

  /// ป๊อปอัพบอกว่าบัญชีนี้มีอยู่แล้ว พร้อมทางลัดกลับไปเข้าสู่ระบบ
  void _showAlreadyRegistered(String identifier) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Row(
          children: [
            const Icon(Icons.how_to_reg_outlined, color: AppColors.teal),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(tr('reg.takenTitle'), style: AppText.h3)),
          ],
        ),
        content: Text(
          tr('reg.alreadyBody').replaceAll('{id}', identifier),
          style: AppText.bodyRegular.copyWith(color: AppColors.textLight),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('reg.takenRetry'),
                style: AppText.caption.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              // ส่งค่ากลับไปหน้าเข้าสู่ระบบ แล้วเติมให้ในช่องอัตโนมัติ
              Navigator.of(context).pop(identifier);
            },
            child: Text(tr('reg.takenGoLogin'),
                style: AppText.caption.copyWith(
                    color: AppColors.teal, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// ช่องกรอกที่มี controller และแสดงข้อความเตือนได้
  @override
  Widget build(BuildContext context) {
    // วาดใหม่เมื่อเปลี่ยนภาษา ภาษาที่เลือกจากหน้าเข้าสู่ระบบจึงติดมาด้วย
    return AnimatedBuilder(
      animation: lang,
      builder: (context, _) => Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl, AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Spacer(),
                    // สลับภาษาได้จากหน้านี้เช่นกัน
                    _languageSwitch(),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(tr('reg.title'),
                    style: AppText.h1.copyWith(color: Colors.white)),
                Text(tr('reg.subtitle'),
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
                  Text(tr('reg.roleLabel'),
                      style: AppText.caption.copyWith(color: AppColors.textLight)),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(child: _roleCard(0, '👤', tr('reg.roleTourist'))),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _roleCard(1, '🏘️', tr('reg.roleHost'))),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // ---------- ฝั่งนักท่องเที่ยว ----------
                  if (_role == 0) ...[
                    _field(
                        hint: tr('reg.fullName'),
                        icon: Icons.person_outline,
                        controller: _nameCtrl,
                        error: _nameError),
                    const SizedBox(height: AppSpacing.md),
                    _field(
                        hint: tr('reg.email'),
                        icon: Icons.mail_outline,
                        controller: _emailCtrl,
                        error: _emailError,
                        keyboard: TextInputType.emailAddress),
                    const SizedBox(height: AppSpacing.md),
                    _dropdown(
                      value: _nationality,
                      items: _nationalities,
                      icon: Icons.public,
                      onChanged: (v) => setState(() => _nationality = v),
                    ),
                  ]

                  // ---------- ฝั่งคนในชุมชน ----------
                  else ...[
                    _field(
                        hint: tr('reg.hostName'),
                        icon: Icons.person_outline,
                        controller: _nameCtrl,
                        error: _nameError),
                    const SizedBox(height: AppSpacing.md),
                    _communityPicker(),
                    const SizedBox(height: AppSpacing.md),
                    _field(
                        hint: tr('reg.phone'),
                        icon: Icons.phone_outlined,
                        controller: _phoneCtrl,
                        error: _phoneError,
                        keyboard: TextInputType.phone),
                  ],

                  const SizedBox(height: AppSpacing.md),
                  ..._passwordFields(),
                  const SizedBox(height: AppSpacing.lg),

                  Text(tr('reg.langLabel'),
                      style: AppText.caption.copyWith(color: AppColors.textLight)),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (final option in const [
                        ('ไทย', AppLang.th),
                        ('English', AppLang.en),
                        ('中文', AppLang.zh),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: AppChip(
                            label: option.$1,
                            selected: lang.lang == option.$2,
                            onTap: () {
                              // เปลี่ยนภาษาทั้งแอปทันที ไม่ใช่แค่จำค่าไว้
                              lang.set(option.$2);
                              setState(() => _language = option.$1);
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _pdpaConsent(),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: _busy ? tr('reg.busy') : tr('reg.submit'),
                    onPressed: _busy ? null : _submit,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: RichText(
                        text: TextSpan(
                          style: AppText.caption.copyWith(color: AppColors.textLight),
                          children: [
                            TextSpan(text: tr('reg.hasAccount')),
                            TextSpan(
                              text: tr('reg.signIn'),
                              style: AppText.caption.copyWith(
                                  color: AppColors.teal, fontWeight: FontWeight.w700),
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

  Widget _field({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    String? error,
    TextInputType? keyboard,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      style: AppText.bodyRegular,
      decoration: InputDecoration(
        hintText: hint,
        errorText: error,
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
      ),
    );
  }

  /// ดรอปดาวน์หน้าตาเดียวกับช่องกรอกอื่น
  Widget _dropdown({
    required String value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      borderRadius: BorderRadius.circular(AppRadius.md),
      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.teal),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
      ),
      style: AppText.bodyRegular.copyWith(color: AppColors.text),
      items: [
        for (final i in items)
          DropdownMenuItem(value: i, child: Text(trData(i))),
      ],
      onChanged: (v) => onChanged(v!),
    );
  }

  /// ช่องสร้างรหัสผ่าน + ยืนยันรหัสผ่าน
  List<Widget> _passwordFields() => [
        TextField(
          controller: _passCtrl,
          obscureText: true,
          style: AppText.bodyRegular,
          decoration: InputDecoration(
            hintText: tr('reg.password'),
            errorText: _passError,
            prefixIcon: const Icon(Icons.lock_outline,
                size: 18, color: AppColors.textMuted),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _confirmCtrl,
          obscureText: true,
          style: AppText.bodyRegular,
          decoration: InputDecoration(
            hintText: tr('reg.confirmPassword'),
            errorText: _confirmError,
            prefixIcon: const Icon(Icons.lock_reset,
                size: 18, color: AppColors.textMuted),
          ),
        ),
      ];

  Widget _roleCard(int value, String emoji, String label) {
    final selected = _role == value;
    return GestureDetector(
      onTap: () => setState(() => _role = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.heroGradient : null,
          color: selected ? null : AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
              color: selected ? AppColors.teal : const Color(0xFFE3EBEB), width: 1.5),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: AppSpacing.xs),
            Text(label,
                style: AppText.caption.copyWith(
                  color: selected ? Colors.white : AppColors.textLight,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      ),
    );
  }

  /// ปุ่มสลับภาษาแบบเดียวกับหน้าเข้าสู่ระบบ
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
          _langChip('中文', AppLang.zh),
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
            const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 5),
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