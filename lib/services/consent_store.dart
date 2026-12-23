import 'package:shared_preferences/shared_preferences.dart';

/// เก็บการยินยอมคุกกี้และ PDPA ไว้ในเครื่องผู้ใช้
///
/// เลือกเก็บในเครื่องเพราะแบนเนอร์ต้องแสดงตั้งแต่ก่อนเข้าสู่ระบบ
/// ตอนนั้นยังไม่รู้ว่าเป็นใคร จึงผูกกับฐานข้อมูลไม่ได้
/// ส่วนการยินยอมตอนสมัครสมาชิกจะบันทึกลงฐานข้อมูลแยกอีกชั้น
class ConsentStore {
  static const _keyDecided = 'cookie_consent_decided';
  static const _keyAnalytics = 'cookie_consent_analytics';
  static const _keyDate = 'cookie_consent_date';

  /// เวอร์ชันของนโยบาย ถ้าแก้นโยบายให้เพิ่มเลขนี้
  /// ระบบจะถามผู้ใช้ใหม่อีกครั้งโดยอัตโนมัติ
  static const policyVersion = 1;
  static const _keyVersion = 'cookie_consent_version';

  /// ผู้ใช้เคยตอบแบนเนอร์คุกกี้แล้วหรือยัง
  static Future<bool> hasDecided() async {
    final prefs = await SharedPreferences.getInstance();
    final decided = prefs.getBool(_keyDecided) ?? false;
    final version = prefs.getInt(_keyVersion) ?? 0;
    return decided && version >= policyVersion;
  }

  /// ยอมรับคุกกี้วิเคราะห์การใช้งานหรือไม่
  /// คุกกี้จำเป็นเก็บได้เสมอ เพราะไม่มีก็ใช้งานระบบไม่ได้
  static Future<bool> analyticsAllowed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyAnalytics) ?? false;
  }

  static Future<void> save({required bool analytics}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDecided, true);
    await prefs.setBool(_keyAnalytics, analytics);
    await prefs.setInt(_keyVersion, policyVersion);
    await prefs.setString(_keyDate, DateTime.now().toIso8601String());
  }

  /// วันที่ให้ความยินยอม ใช้แสดงในหน้าตั้งค่าความเป็นส่วนตัว
  static Future<DateTime?> decidedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyDate);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// ล้างการยินยอม ใช้เมื่อผู้ใช้ขอถอนความยินยอม
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDecided);
    await prefs.remove(_keyAnalytics);
    await prefs.remove(_keyVersion);
    await prefs.remove(_keyDate);
  }
}