import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ธีมกลางของแอป Pukgo
///
/// ทุกหน้าดึงสี ขนาดตัวอักษร ระยะห่าง และความโค้งจากไฟล์นี้
/// แก้ที่นี่ที่เดียว หน้าตาของทั้งแอปจะเปลี่ยนตามกันหมด

// =================================================================
// สี
// =================================================================
class AppColors {
  // สีหลัก (teal) จากดีไซน์ใน Figma
  static const teal = Color(0xFF0D7377);
  static const tealDark = Color(0xFF09585B);
  static const tealLight = Color(0xFF14A098);
  static const aqua = Color(0xFFA8DADC);
  static const aquaLight = Color(0xFFE4F4F3);

  // สีรอง (coral / sunset) ใช้เน้นจุดสำคัญ
  static const coral = Color(0xFFFF6B6B);
  static const coralLight = Color(0xFFFFE8E8);
  static const sunset = Color(0xFFF4A261);
  static const sand = Color(0xFFFFF3E2);
  static const gold = Color(0xFFE3A008);

  // สีสถานะ
  static const success = Color(0xFF2E9E6B);
  static const danger = Color(0xFFE5484D);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF3B82F6);

  // พื้นหลังและการ์ด
  static const bg = Color(0xFFF4F7F7);
  static const card = Colors.white;
  static const border = Color(0xFFE2EAEA);
  static const divider = Color(0xFFEDF2F2);

  // สีตัวอักษร เข้มขึ้นกว่าเดิม ให้อ่านง่ายบนพื้นขาว
  static const text = Color(0xFF15282A); // หัวข้อและเนื้อหาหลัก
  static const textLight = Color(0xFF3F5557); // เนื้อหารอง
  static const textMuted = Color(0xFF6A7D7F); // คำอธิบายเล็ก ๆ

  // ไล่เฉดสี
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B6A6E), Color(0xFF14A098)],
  );
  static const sunsetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF4A261), Color(0xFFFF6B6B)],
  );
}

// =================================================================
// ระยะห่าง และความโค้งของมุม
// =================================================================
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 32.0;
}

class AppRadius {
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 26.0;
  static const pill = 999.0;
}

// =================================================================
// ตัวอักษร
// =================================================================
/// ใช้ฟอนต์ Sarabun แบบมีหัว อ่านภาษาไทยได้ง่ายและคุ้นตา
/// ตัวอังกฤษสวยและเข้ากัน ขนาดตัวอักษรใหญ่ขึ้นและเว้นบรรทัดมากขึ้นกว่าเดิม
class AppText {
  static const _family = 'Sarabun';

  static TextStyle _style(double size, FontWeight weight,
          {double height = 1.5, Color color = AppColors.text}) =>
      GoogleFonts.getFont(
        _family,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color,
      );

  /// ตัวเลขใหญ่ เช่น คะแนนรีวิว ชื่อแอปหน้าโลโก้
  static TextStyle get display => _style(34, FontWeight.w700, height: 1.2);

  /// หัวข้อใหญ่ของหน้า
  static TextStyle get h1 => _style(24, FontWeight.w700, height: 1.3);

  /// หัวข้อรอง
  static TextStyle get h2 => _style(20, FontWeight.w700, height: 1.35);

  /// หัวข้อการ์ด และหัวข้อส่วน
  static TextStyle get h3 => _style(17, FontWeight.w600, height: 1.4);

  static TextStyle get title => h3;

  /// เนื้อหาตัวหนา เช่น ชื่อรายการ ปุ่ม
  static TextStyle get body => _style(15.5, FontWeight.w600);

  /// เนื้อหาปกติ ย่อหน้ายาว
  static TextStyle get bodyRegular =>
      _style(15.5, FontWeight.w400, color: AppColors.textLight, height: 1.6);

  /// คำอธิบายใต้หัวข้อ
  static TextStyle get caption =>
      _style(14, FontWeight.w400, color: AppColors.textLight);

  /// ตัวเล็กสุด เช่น ป้าย วันที่ (ไม่เล็กกว่า 12.5 เพื่อให้ยังอ่านง่าย)
  static TextStyle get hint =>
      _style(12.5, FontWeight.w500, color: AppColors.textMuted, height: 1.45);

  static TextStyle get label => _style(13, FontWeight.w600);
  static TextStyle get small => hint;
  static TextStyle get button =>
      _style(15.5, FontWeight.w600, color: Colors.white, height: 1.2);
}

// =================================================================
// ธีมของ Material ใช้กับปุ่ม ช่องกรอก การ์ด ป๊อปอัพ ทั้งแอป
// =================================================================
ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      secondary: AppColors.coral,
      surface: AppColors.card,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.bg,
    splashFactory: InkSparkle.splashFactory,
  );

  final textTheme = GoogleFonts.getTextTheme(AppText._family, base.textTheme)
      .apply(bodyColor: AppColors.text, displayColor: AppColors.text);

  final roundedField = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: const BorderSide(color: AppColors.border),
  );

  return base.copyWith(
    textTheme: textTheme,

    // แถบหัวหน้าจอ พื้นเรียบ ไม่มีเงา แบบแอปสมัยใหม่
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.h3,
    ),

    // ช่องกรอกข้อมูล พื้นขาว มุมโค้ง ขอบบาง ตอนกดขอบเป็นสีหลัก
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: AppText.caption.copyWith(color: AppColors.textMuted),
      labelStyle: AppText.caption,
      errorStyle: AppText.hint.copyWith(color: AppColors.danger),
      border: roundedField,
      enabledBorder: roundedField,
      focusedBorder: roundedField.copyWith(
          borderSide: const BorderSide(color: AppColors.teal, width: 1.6)),
      errorBorder: roundedField.copyWith(
          borderSide: const BorderSide(color: AppColors.danger)),
      focusedErrorBorder: roundedField.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6)),
    ),

    // ปุ่ม
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 50),
        textStyle: AppText.button,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.teal,
        minimumSize: const Size(0, 50),
        textStyle: AppText.body,
        side: const BorderSide(color: AppColors.aqua),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        textStyle: AppText.body,
      ),
    ),

    // การ์ด
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.divider),
      ),
    ),

    // ป๊อปอัพ และแผ่นเลื่อนจากด้านล่าง
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppText.h3,
      contentTextStyle: AppText.bodyRegular,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),

    // แถบแจ้งเตือนด้านล่าง ลอยขึ้นมาแบบมุมโค้ง
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      contentTextStyle: AppText.caption.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
    ),

    // ป้าย chip สวิตช์ และเส้นคั่น
    chipTheme: base.chipTheme.copyWith(
      labelStyle: AppText.label,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill)),
      side: const BorderSide(color: AppColors.border),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.teal : null),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: AppColors.teal),
  );
}
