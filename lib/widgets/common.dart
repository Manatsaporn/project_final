import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Button/Primary
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const PrimaryButton({super.key, required this.label, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
              Text(label, style: AppText.body.copyWith(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Button/Secondary
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const SecondaryButton({super.key, required this.label, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.teal,
          side: const BorderSide(color: AppColors.aqua),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
            Text(label, style: AppText.body.copyWith(color: AppColors.teal)),
          ],
        ),
      ),
    );
  }
}

/// Button/Danger
class DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const DangerButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: AppColors.coralLight,
          foregroundColor: AppColors.danger,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
        ),
        child: Text(label, style: AppText.body.copyWith(color: AppColors.danger)),
      ),
    );
  }
}

/// Input/Field
class AppTextField extends StatelessWidget {
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextEditingController? controller;
  final Widget? suffix;
  const AppTextField({
    super.key,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.controller,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: AppText.bodyRegular,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
        suffixIcon: suffix,
      ),
    );
  }
}

/// Chip — เลือกอยู่ / ไม่เลือก
class AppChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const AppChip({super.key, required this.label, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.heroGradient : null,
          color: selected ? null : AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: selected ? Colors.transparent : const Color(0xFFE3EBEB)),
        ),
        child: Text(
          label,
          style: AppText.caption.copyWith(
            color: selected ? Colors.white : AppColors.textLight,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// ListItem/Menu
class MenuListItem extends StatelessWidget {
  final String label;
  final String emoji;
  final String? trailingText;
  final VoidCallback? onTap;
  const MenuListItem({
    super.key,
    required this.label,
    required this.emoji,
    this.trailingText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 16)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(label, style: AppText.body)),
                if (trailingText != null)
                  Text(trailingText!,
                      style: AppText.caption.copyWith(color: AppColors.textMuted)),
                const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stat/Item — ตัวเลขสถิติหน้าแรก
class StatItem extends StatelessWidget {
  final String value, label;
  const StatItem({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppText.h2.copyWith(color: AppColors.teal)),
        const SizedBox(height: 2),
        Text(label, style: AppText.hint.copyWith(color: AppColors.textMuted)),
      ],
    );
  }
}

/// แถวดาว + คะแนน
class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  const RatingStars({super.key, required this.rating, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : (rating >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
            size: size,
            color: AppColors.gold,
          ),
        const SizedBox(width: 4),
        Text(rating.toStringAsFixed(1),
            style: AppText.hint.copyWith(color: AppColors.textLight)),
      ],
    );
  }
}

/// การ์ดสีพื้นหลังไล่เฉด ใช้แทนรูปภาพชุมชน
/// รูปย่อของกิจกรรม
///
/// ลำดับการแสดงผลคือ รูปของกิจกรรมเอง ถ้าไม่มีใช้รูปปกชุมชนแบบจาง ๆ
/// ถ้าไม่มีอีกจึงใช้อีโมจิบนพื้นไล่เฉดสี ทำให้ไม่มีจุดไหนดูว่างเปล่า
class ActivityThumb extends StatelessWidget {
  final String icon;
  final String imageUrl;

  /// รูปปกของชุมชน ใช้เป็นตัวสำรองเมื่อกิจกรรมยังไม่มีรูปของตัวเอง
  final String fallbackUrl;

  final double size;

  const ActivityThumb({
    super.key,
    required this.icon,
    this.imageUrl = '',
    this.fallbackUrl = '',
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl.isNotEmpty ? imageUrl : fallbackUrl;
    final isFallback = imageUrl.isEmpty && fallbackUrl.isNotEmpty;

    if (url.isEmpty) return _emojiTile();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(url, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _emojiTile()),

            // เป็นรูปชุมชนไม่ใช่รูปกิจกรรม จึงหรี่ลงแล้ววางอีโมจิทับ
            // ให้ยังอ่านออกว่าเป็นกิจกรรมประเภทไหน
            if (isFallback) ...[
              Container(color: Colors.black.withOpacity(.35)),
              Center(
                child: Text(icon,
                    style: TextStyle(fontSize: size * .45)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emojiTile() {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.aquaLight, Color(0xFFD9EEEC)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(icon, style: TextStyle(fontSize: size * .5)),
    );
  }
}

/// รูปโปรไฟล์แบบวงกลม แสดงอักษรแรกของชื่อบนพื้นไล่เฉดสี
/// ใช้แทนไอคอนคนสีเทาซึ่งดูเหมือนยังไม่มีข้อมูล
class InitialAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Gradient? gradient;

  const InitialAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final letter = trimmed.isEmpty ? '?' : trimmed.characters.first;

    // เลือกสีจากชื่อ คนเดิมจะได้สีเดิมเสมอ
    final palette = [
      AppColors.heroGradient,
      const LinearGradient(colors: [AppColors.tealLight, AppColors.aqua]),
      AppColors.sunsetGradient,
      const LinearGradient(colors: [AppColors.gold, AppColors.sunset]),
    ];
    final picked =
        gradient ?? palette[trimmed.hashCode.abs() % palette.length];

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: picked, shape: BoxShape.circle),
      child: Text(
        letter.toUpperCase(),
        style: TextStyle(
          fontSize: size * .42,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class GradientCover extends StatelessWidget {
  final Gradient gradient;
  final double width, height, radius;
  final Widget? child;

  /// ถ้ามีรูปจะแสดงรูป ถ้าไม่มีหรือโหลดไม่สำเร็จจะใช้พื้นไล่เฉดสีแทน
  /// ทำให้แอปไม่มีวันโชว์ช่องว่างหรือไอคอนรูปเสีย
  final String? imageUrl;

  const GradientCover({
    super.key,
    required this.gradient,
    this.width = double.infinity,
    this.height = 120,
    this.radius = AppRadius.md,
    this.child,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final hasImage = url != null && url.isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ชั้นล่างสุดเป็นสีไล่เฉด ใช้เป็นตัวสำรองเสมอ
            DecoratedBox(decoration: BoxDecoration(gradient: gradient)),

            if (hasImage)
              Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white70),
                    ),
                  );
                },
                // โหลดรูปไม่ได้ก็ปล่อยให้เห็นพื้นไล่เฉดด้านล่างแทน
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),

            // ไล่เฉดดำบาง ๆ ทับรูป ให้ตัวหนังสือด้านบนอ่านออก
            if (hasImage)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(.05),
                      Colors.black.withOpacity(.35),
                    ],
                  ),
                ),
              ),

            if (child != null) child!,
          ],
        ),
      ),
    );
  }
}

/// การ์ดพื้นขาวมาตรฐาน
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// หัวข้อพร้อมอีโมจิ + ลิงก์ด้านขวา
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.h3)),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Row(
                children: [
                  Text(actionLabel!,
                      style: AppText.caption.copyWith(color: AppColors.teal)),
                  const Icon(Icons.chevron_right, size: 16, color: AppColors.teal),
                ],
              ),
            ),
        ],
      ),
    );
  }
}