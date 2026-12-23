import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme/app_theme.dart';
import 'services/supabase_service.dart';
import 'screens/auth_gate.dart';
import 'screens/consent_screens.dart';
import 'services/consent_store.dart';
import 'services/app_language.dart';

Future<void> main() async {
  // ต้องเรียกก่อน เพราะ Supabase ต้องใช้ช่องทางคุยกับฝั่งเครื่อง
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await SupabaseService.init();
  } catch (e) {
    // ต่อเซิร์ฟเวอร์ไม่ได้ก็ยังเปิดแอปได้ จะใช้ข้อมูลตัวอย่างแทน
    debugPrint('เชื่อมต่อ Supabase ไม่สำเร็จ: $e');
  }

  // โหลดภาษาที่ผู้ใช้เคยเลือกไว้ ก่อนวาดหน้าจอแรก
  await lang.load();

  // แอปมือถือใช้แนวตั้งอย่างเดียว เหมือนแอปทั่วไป
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp]);
  }

  runApp(const PukgoApp());
}

class PukgoApp extends StatelessWidget {
  const PukgoApp({super.key});

  @override
  Widget build(BuildContext context) {
    // วาดใหม่ทั้งแอปเมื่อเปลี่ยนภาษา
    return AnimatedBuilder(
      animation: lang,
      builder: (context, _) => MaterialApp(
      title: 'Pukgo',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: lang.locale,
      supportedLocales: const [Locale('th'), Locale('en'), Locale('zh')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),

      // ทุกหน้าแสดงในกรอบขนาดมือถือ และมีแบนเนอร์คุกกี้เฉพาะตอนเปิดบนเว็บ
      builder: (context, child) => _PhoneFrame(
        child: kIsWeb ? _ConsentLayer(child: child) : child,
      ),
      ),
    );
  }
}

/// จัดหน้าจอให้เป็นแบบแอปมือถือเสมอ
///
/// บนมือถือจริงจะไม่มีผลอะไร แต่ถ้าเปิดบนเบราว์เซอร์หรือจอคอมที่กว้าง
/// จะแสดงแอปไว้ตรงกลางในกรอบกว้างเท่ามือถือ แทนการยืดเต็มจอแบบเว็บไซต์
class _PhoneFrame extends StatelessWidget {
  final Widget? child;
  const _PhoneFrame({this.child});

  static const _maxWidth = 430.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final content = child ?? const SizedBox.shrink();
    if (media.size.width <= _maxWidth + 40) return content;

    return ColoredBox(
      color: const Color(0xFFDDE7E7),
      child: Center(
        child: Container(
          width: _maxWidth,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.bg,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .15),
                blurRadius: 30,
              ),
            ],
          ),
          // บอกทุกหน้าว่าจอกว้างเท่ามือถือ เลย์เอาต์จะเป็นแบบมือถือทั้งหมด
          child: MediaQuery(
            data: media.copyWith(size: Size(_maxWidth, media.size.height)),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// แสดงแบนเนอร์คุกกี้ทับหน้าจอจนกว่าผู้ใช้จะเลือก
class _ConsentLayer extends StatefulWidget {
  final Widget? child;
  const _ConsentLayer({this.child});

  @override
  State<_ConsentLayer> createState() => _ConsentLayerState();
}

class _ConsentLayerState extends State<_ConsentLayer> {
  bool _needsConsent = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final decided = await ConsentStore.hasDecided();
    if (!mounted) return;
    setState(() {
      _needsConsent = !decided;
      _checked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child ?? const SizedBox.shrink(),
        if (_checked && _needsConsent)
          CookieBanner(onDecided: () => setState(() => _needsConsent = false)),
      ],
    );
  }
}