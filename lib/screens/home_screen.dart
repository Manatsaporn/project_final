import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import '../services/app_language.dart';
import 'community_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openCommunity(BuildContext context, Community c) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CommunityDetailScreen(community: c)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalPlaces =
        appState.communities.fold<int>(0, (s, c) => s + c.placeCount);
    final totalActivities =
        appState.communities.fold<int>(0, (s, c) => s + c.activityCount);

    return SafeArea(
      child: AnimatedBuilder(
        animation: Listenable.merge([appState, lang]),
        builder: (context, _) => ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xxl),
              decoration: const BoxDecoration(gradient: AppColors.heroGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${tr('home.hello')}, ${appState.userName.split(' ').first} 👋',
                                style: AppText.caption
                                    .copyWith(color: AppColors.aqua)),
                            const SizedBox(height: AppSpacing.xs),
                            Text(tr('home.explore'),
                                style: AppText.h1.copyWith(color: Colors.white)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => appState.goToTab(4),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white24,
                            shape: BoxShape.circle,
                          ),
                          child: InitialAvatar(
                              name: appState.userName, size: 36),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                      tr('home.exploreSub'),
                      style: AppText.caption.copyWith(color: AppColors.aqua)),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -22),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  onTap: () => appState.goToTab(1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      StatItem(value: '${appState.communities.length}', label: tr('stat.communities')),
                      StatItem(value: '$totalPlaces', label: tr('stat.places')),
                      StatItem(value: '$totalActivities', label: tr('stat.activities')),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: '🧭 ${tr('home.categories')}'),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final c in kCategories)
                        GestureDetector(
                          onTap: () {
                            // ส่งหมวดที่เลือกไปให้หน้าชุมชนกรองต่อ
                            selectedCategory.value = c.$2;
                            appState.goToTab(1);
                          },
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.aquaLight,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.lg),
                                ),
                                child: Text(c.$1,
                                    style: const TextStyle(fontSize: 22)),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(trData(c.$2), style: AppText.hint),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SectionHeader(
                    title: '🏘️ ${tr('home.featured')}',
                    actionLabel: tr('common.seeAll'),
                    onAction: () {
                      selectedCategory.value = null;
                      appState.goToTab(1);
                    },
                  ),
                ],
              ),
            ),
            // ---------- ชุมชนแนะนำ ----------
            // จอแคบเลื่อนแนวนอนแบบมือถือ จอกว้างเปลี่ยนเป็นตาราง
            // ย่อหน้าต่างบนคอมแล้วคอลัมน์จะลดลงเองจนเหลือแถวละใบ
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns = Breakpoints.columnsFor(width);

                if (columns == 1) {
                  return SizedBox(
                    height: 250,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl),
                      itemCount: appState.communities.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: AppSpacing.md),
                      itemBuilder: (context, i) => SizedBox(
                        width: 240,
                        child: CommunityCard(
                          community: appState.communities[i],
                          imageHeight: 120,
                          onTap: () => _openCommunity(
                              context, appState.communities[i]),
                        ),
                      ),
                    ),
                  );
                }

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: appState.communities.length,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: AppSpacing.md,
                      crossAxisSpacing: AppSpacing.md,
                      mainAxisExtent: 268,
                    ),
                    itemBuilder: (context, i) => CommunityCard(
                      community: appState.communities[i],
                      onTap: () =>
                          _openCommunity(context, appState.communities[i]),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),

            // ---------- กิจกรรมยอดนิยม ----------
            // เติมพื้นที่ด้านล่างด้วยการ์ดกิจกรรม 2 คอลัมน์ แบบหน้าแรกของแอปท่องเที่ยว
            if (_popular().isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: '🔥 ${tr('home.popular')}',
                      actionLabel: tr('common.seeAll'),
                      onAction: () {
                        selectedCategory.value = null;
                        appState.goToTab(1);
                      },
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _popular().length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: AppSpacing.md,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisExtent: 200,
                      ),
                      itemBuilder: (context, i) {
                        final (c, a) = _popular()[i];
                        return _ActivityCard(
                          community: c,
                          activity: a,
                          onTap: () => _openCommunity(context, c),
                        );
                      },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  /// กิจกรรมจากทุกชุมชน สลับกันทีละชุมชนให้หลากหลาย สูงสุด 6 รายการ
  List<(Community, Activity)> _popular() {
    final perCommunity = [
      for (final c in appState.communities)
        [for (final a in c.activities) if (a.category == 'กิจกรรม') (c, a)],
    ];
    final result = <(Community, Activity)>[];
    for (var round = 0; result.length < 6; round++) {
      var added = false;
      for (final list in perCommunity) {
        if (round < list.length && result.length < 6) {
          result.add(list[round]);
          added = true;
        }
      }
      if (!added) break;
    }
    return result;
  }
}

/// การ์ดกิจกรรมขนาดเล็ก รูปด้านบน ชื่อและราคาด้านล่าง
class _ActivityCard extends StatelessWidget {
  final Community community;
  final Activity activity;
  final VoidCallback onTap;

  const _ActivityCard({
    required this.community,
    required this.activity,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = activity;
    final image = a.imageUrl.isNotEmpty ? a.imageUrl : community.imageUrl;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                GradientCover(
                  gradient: community.cover,
                  imageUrl: image,
                  height: 110,
                  radius: 0,
                ),
                Positioned(
                  left: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(a.icon, style: const TextStyle(fontSize: 15)),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(height: 1.3)),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(community.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.hint
                                  .copyWith(color: AppColors.textMuted)),
                        ),
                        Text(
                          a.price == 0 ? tr('community.free') : '฿${a.price}',
                          style: AppText.hint.copyWith(
                              color: AppColors.teal,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// หมวดหมู่ที่เลือกจากหน้าแรก ส่งต่อไปให้หน้าชุมชน
final selectedCategory = ValueNotifier<String?>(null);