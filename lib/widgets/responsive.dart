import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import 'common.dart';
import '../services/app_language.dart';

/// จุดตัดขนาดหน้าจอ ใช้ตัดสินใจเรื่องเลย์เอาต์ทั้งแอป
/// อิงความกว้างของหน้าต่าง ไม่ใช่ชนิดอุปกรณ์ ย่อหน้าต่างบนคอมก็เปลี่ยนตาม
class Breakpoints {
  static const compact = 600.0; // มือถือ หรือหน้าต่างแคบ
  static const medium = 900.0; // แท็บเล็ต หรือหน้าต่างครึ่งจอ
  static const wide = 1280.0; // จอคอมเต็มความกว้าง

  /// จำนวนคอลัมน์ของการ์ดชุมชนตามความกว้างที่มี
  /// แคบสุดเรียงลงมาทีละใบ กว้างขึ้นเป็นสองคอลัมน์ (2x2) แล้วค่อยเพิ่มเป็นสามและสี่
  static int columnsFor(double width) {
    if (width < compact) return 1;
    if (width < medium) return 2;
    if (width < wide) return 3;
    return 4;
  }

  static bool isCompact(BuildContext context) =>
      MediaQuery.of(context).size.width < compact;

  /// จำกัดความกว้างเนื้อหาบนจอกว้าง ไม่ให้ข้อความยืดจนอ่านยาก
  static double contentWidth(double width) => width > 1400 ? 1320 : width;
}

/// จัดเนื้อหาให้อยู่กลางจอและไม่กว้างเกินไปบนหน้าจอคอมพิวเตอร์
class CenteredContent extends StatelessWidget {
  final Widget child;
  const CenteredContent({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Center(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: Breakpoints.contentWidth(width)),
        child: child,
      ),
    );
  }
}

/// การ์ดชุมชนแบบมีรูปด้านบนและแถบข้อมูลด้านล่าง
///
/// แถบล่างเป็นพื้นทึบแยกจากรูป ทำให้ชื่อและตัวเลขอ่านง่ายเสมอ
/// ไม่ต้องพึ่งเงาทับรูปซึ่งอ่านยากเมื่อรูปสว่าง
class CommunityCard extends StatelessWidget {
  final Community community;
  final VoidCallback onTap;

  /// ความสูงของรูป ปรับได้ตามพื้นที่ที่มี
  final double imageHeight;

  const CommunityCard({
    super.key,
    required this.community,
    required this.onTap,
    this.imageHeight = 150,
  });

  @override
  Widget build(BuildContext context) {
    final c = community;
    final reviews = appState.reviewCountOf(c.id);
    final rating = appState.averageRating(c.id);

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ---------- รูปปก ----------
            Stack(
              children: [
                GradientCover(
                  gradient: c.cover,
                  imageUrl: c.imageUrl,
                  height: imageHeight,
                  radius: 0,
                ),
                Positioned(
                  left: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(c.displayDistrict,
                        style: AppText.hint.copyWith(color: Colors.white)),
                  ),
                ),
              ],
            ),

            // ---------- แถบข้อมูลใต้รูป ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md,
                  AppSpacing.md, AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(c.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.h3),
                  const SizedBox(height: 2),
                  Text(
                    c.displayDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppText.hint.copyWith(color: AppColors.textLight),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, thickness: 0.6),

            // ---------- แถบสถิติล่างสุด ----------
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  _stat('📍', '${c.placeCount}'),
                  const SizedBox(width: AppSpacing.md),
                  _stat('🎯', '${c.activityCount}'),
                  const Spacer(),
                  if (reviews == 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.aquaLight,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(tr('common.new'),
                          style: AppText.hint.copyWith(
                              color: AppColors.teal,
                              fontWeight: FontWeight.w700)),
                    )
                  else
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 16, color: AppColors.gold),
                        const SizedBox(width: 2),
                        Text('${rating.toStringAsFixed(1)} ($reviews)',
                            style: AppText.hint.copyWith(
                                color: AppColors.text,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String emoji, String value) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 3),
        Text(value,
            style: AppText.hint.copyWith(color: AppColors.textLight)),
      ],
    );
  }
}