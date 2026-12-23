import 'package:flutter/material.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';

/// โลโก้ Pukgo ขนาดเล็ก ใช้ซ้ำได้ทั้งแถบบนและหน้าอื่น
class PukgoLogo extends StatelessWidget {
  final double size;
  final bool onDark;

  const PukgoLogo({super.key, this.size = 28, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(size * .28),
          ),
          child: Text('🏝️', style: TextStyle(fontSize: size * .55)),
        ),
        SizedBox(width: size * .28),
        Text(
          'Pukgo',
          style: AppText.h3.copyWith(
            fontSize: size * .62,
            color: onDark ? Colors.white : AppColors.teal,
          ),
        ),
      ],
    );
  }
}

/// แถบบนสุดแบบเว็บ
///
/// ซ้ายบนบอกว่าตอนนี้อยู่หน้าไหน เป็นเส้นทางแบบ หน้าแรก > ชุมชนทั้งหมด
/// ขวาบนเป็นโลโก้ถาวร กดแล้วกลับหน้าแรกเสมอ
///
/// แสดงเฉพาะบนหน้าจอกว้าง เพราะบนมือถือมีแถบล่างอยู่แล้ว
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  /// เส้นทางของหน้าปัจจุบัน เช่น ['ชุมชนทั้งหมด'] หรือ ['ชุมชนทั้งหมด', 'ชุมชนบางโรง']
  final List<String> crumbs;

  /// กดชื่อหน้าแรกแล้วไปไหน ปกติคือกลับแท็บแรก
  final VoidCallback? onHome;

  const AppTopBar({super.key, this.crumbs = const [], this.onHome});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    void goHome() {
      if (onHome != null) {
        onHome!();
        return;
      }
      // ปิดหน้าที่ซ้อนอยู่ทั้งหมดแล้วกลับแท็บแรก
      Navigator.of(context).popUntil((route) => route.isFirst);
      appState.goToTab(0);
    }

    return Container(
      height: 56,
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(bottom: BorderSide(color: Color(0xFFE3EBEB))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Row(
        children: [
          // ---------- ซ้าย: บอกว่าอยู่หน้าไหน ----------
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _crumb(context, tr('common.home'), onTap: goHome, last: crumbs.isEmpty),
                  for (var i = 0; i < crumbs.length; i++) ...[
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      child: Icon(Icons.chevron_right,
                          size: 16, color: AppColors.textMuted),
                    ),
                    _crumb(context, crumbs[i],
                        last: i == crumbs.length - 1,
                        onTap: i == crumbs.length - 1
                            ? null
                            : () => Navigator.of(context).pop()),
                  ],
                ],
              ),
            ),
          ),

          // ---------- ขวา: โลโก้ถาวร กดกลับหน้าแรก ----------
          Tooltip(
            message: tr('nav.backHome'),
            child: InkWell(
              onTap: goHome,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: const Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: 4),
                child: PukgoLogo(size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _crumb(BuildContext context, String label,
      {VoidCallback? onTap, required bool last}) {
    final style = AppText.caption.copyWith(
      color: last ? AppColors.text : AppColors.textLight,
      fontWeight: last ? FontWeight.w700 : FontWeight.w400,
    );

    if (onTap == null) return Text(label, style: style);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text(label, style: style),
      ),
    );
  }
}