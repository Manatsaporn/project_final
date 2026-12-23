import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/responsive.dart';
import '../services/app_language.dart';
import 'booking_screen.dart';
import 'reviews_screen.dart';
import 'chat_room_screen.dart';
import 'map_screen.dart';
import '../widgets/community_map.dart';

class CommunityDetailScreen extends StatefulWidget {
  final Community community;
  const CommunityDetailScreen({super.key, required this.community});

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  String _tab = kTabs.first;

  @override
  Widget build(BuildContext context) {
    final c = widget.community;

    return AnimatedBuilder(
      animation: Listenable.merge([appState, lang]),
      builder: (context, _) {
        final items = c.byCategory(_tab);
        final reviewCount = appState.reviewsOf(c.id).length;
        final avg = appState.averageRating(c.id);

        final showTopBar =
            MediaQuery.of(context).size.width >= Breakpoints.compact;

        return Scaffold(
          appBar: showTopBar
              ? AppTopBar(crumbs: [tr('communities.title'), c.displayName])
              : null,
          body: Column(
            children: [
              // ---------- ภาพหน้าปก ----------
              Stack(
                children: [
                  GradientCover(
                      gradient: c.cover,
                      imageUrl: c.imageUrl,
                      height: 220,
                      radius: 0),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(.25),
                            Colors.black.withOpacity(.6)
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    left: AppSpacing.sm,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  Positioned(
                    left: AppSpacing.xl,
                    right: AppSpacing.xl,
                    bottom: AppSpacing.lg,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text('📍 ${c.displayDistrict}',
                              style:
                                  AppText.hint.copyWith(color: Colors.white)),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(c.displayName,
                            style: AppText.h1.copyWith(color: Colors.white)),
                        Text(
                            '${c.subName} · ${reviewCount == 0 ? tr('common.noReviews') : '⭐ ${avg.toStringAsFixed(1)} ($reviewCount)'}',
                            style:
                                AppText.hint.copyWith(color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: [
                    Text(c.displayDescription,
                        style: AppText.bodyRegular
                            .copyWith(color: AppColors.textLight)),
                    const SizedBox(height: AppSpacing.lg),
                    // ---------- แผนที่ชุมชน ----------
                    CommunityMapCard(
                      community: c,
                      onExpand: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => MapScreen(focus: c)),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final t in kTabs)
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.sm),
                              child: AppChip(
                                label: '${trData(t)} (${c.byCategory(t).length})',
                                selected: _tab == t,
                                onTap: () => setState(() => _tab = t),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xl),
                        child: Center(
                          child: Text(tr('detail.emptyCategory'),
                              style: AppText.caption
                                  .copyWith(color: AppColors.textMuted)),
                        ),
                      ),
                    for (final a in items) _activityRow(c, a),
                    const SizedBox(height: AppSpacing.lg),
                    SecondaryButton(
                      label: '⭐ ${tr('detail.reviews')} ($reviewCount)',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => ReviewsScreen(community: c)),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
              // ---------- แถบปุ่มด้านล่าง ----------
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: const BoxDecoration(
                  color: AppColors.card,
                  border: Border(top: BorderSide(color: Color(0xFFE3EBEB))),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: tr('community.chat'),
                          icon: Icons.chat_bubble_outline,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => ChatRoomScreen(community: c)),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: PrimaryButton(
                          label: tr('community.book'),
                          icon: Icons.add,
                          onPressed: () => _openBookingPicker(c),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// ให้เลือกก่อนว่าจะจองรายการไหน แล้วค่อยไปหน้าจอง
  void _openBookingPicker(Community c) {
    final bookable = c.activities.where((a) => a.price > 0).toList();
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
              Text(tr('detail.pickActivity'), style: AppText.h3),
              const SizedBox(height: AppSpacing.md),
              for (final a in bookable)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            BookingScreen(community: c, activity: a),
                      ));
                    },
                    child: Row(
                      children: [
                        ActivityThumb(
                            icon: a.icon,
                            imageUrl: a.imageUrl,
                            fallbackUrl: c.imageUrl,
                            size: 40),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: Text(a.displayName, style: AppText.body)),
                        Text('฿${a.price}',
                            style:
                                AppText.body.copyWith(color: AppColors.teal)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activityRow(Community c, Activity a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: a.price == 0
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) =>
                          BookingScreen(community: c, activity: a)),
                ),
        child: Row(
          children: [
            ActivityThumb(
                icon: a.icon,
                imageUrl: a.imageUrl,
                fallbackUrl: c.imageUrl,
                size: 48),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.displayName, style: AppText.body),
                  Text(a.displayNote,
                      style: AppText.hint.copyWith(color: AppColors.textMuted)),
                ],
              ),
            ),
            Text(
              a.price == 0 ? tr('community.free') : '฿${a.price}',
              style: AppText.body.copyWith(
                  color: a.price == 0 ? AppColors.success : AppColors.teal),
            ),
          ],
        ),
      ),
    );
  }
}