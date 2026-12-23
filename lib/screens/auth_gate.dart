import 'package:flutter/material.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// หน้าเปิดแอป (Splash) โชว์โลโก้ก่อนเข้าแอป
///
/// ระหว่างที่โชว์โลโก้ ระบบจะตรวจไปพร้อมกันว่าเคยเข้าสู่ระบบไว้หรือยัง
/// - ยังไม่เคย หรือ session หมดอายุ → ไปหน้าเข้าสู่ระบบ
/// - เคยเข้าสู่ระบบไว้แล้ว → โหลดข้อมูลแล้วเข้าแอปเลย
/// หน้าโลโก้จะแสดงอย่างน้อย [_minDuration] เสมอ ถึงจะโหลดเสร็จเร็วกว่านั้นก็ตาม
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate>
    with SingleTickerProviderStateMixin {
  /// เวลาขั้นต่ำที่โชว์โลโก้ ปรับได้ระหว่าง 3–5 วินาที
  static const _minDuration = Duration(seconds: 3);

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  /// โลโก้ค่อย ๆ ขยายจากเล็กเป็นขนาดจริงแบบเด้งนิด ๆ
  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0, .6, curve: Curves.easeOutBack),
  );

  /// ชื่อแอปและคำโปรยค่อย ๆ ปรากฏหลังโลโก้
  late final Animation<double> _textFade = CurvedAnimation(
    parent: _anim,
    curve: const Interval(.4, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    // ตรวจสถานะการเข้าสู่ระบบ และรอเวลาขั้นต่ำไปพร้อมกัน
    // จะไปหน้าถัดไปเมื่อทั้งสองอย่างเสร็จ
    final results = await Future.wait([
      _decideNextScreen(),
      Future<Widget?>.delayed(_minDuration, () => null),
    ]);
    if (!mounted) return;
    _goTo(results.first!);
  }

  /// เลือกว่าหลังหน้าโลโก้จะไปหน้าไหน
  Future<Widget> _decideNextScreen() async {
    if (!SupabaseService.isLoggedIn) return const LoginScreen();

    try {
      await appState.loadEverything();
      return const MainShell();
    } catch (e) {
      // session เสียหรือต่อเซิร์ฟเวอร์ไม่ได้ ให้กลับไปเข้าสู่ระบบใหม่
      return const LoginScreen();
    }
  }

  void _goTo(Widget screen) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),

              // ---------- โลโก้ ----------
              ScaleTransition(
                scale: _logoScale,
                child: Container(
                  width: 120,
                  height: 120,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .18),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  // ถ้ามีไฟล์โลโก้เป็นรูป เปลี่ยนบรรทัดนี้เป็น
                  // Image.asset('assets/logo.png', width: 80)
                  child: const Text('🏝️', style: TextStyle(fontSize: 64)),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // ---------- ชื่อแอปและคำโปรย ----------
              FadeTransition(
                opacity: _textFade,
                child: Column(
                  children: [
                    Text('Pukgo',
                        style: AppText.display.copyWith(
                            color: Colors.white,
                            fontSize: 40,
                            letterSpacing: 1)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(tr('app.tagline'),
                        style: AppText.body.copyWith(color: AppColors.aqua)),
                  ],
                ),
              ),

              const Spacer(flex: 3),

              // ---------- ตัวโหลดด้านล่าง ----------
              FadeTransition(
                opacity: _textFade,
                child: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white70),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }
}