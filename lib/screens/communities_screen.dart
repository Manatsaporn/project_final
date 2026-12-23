import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../data/mock_data.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import '../services/app_language.dart';
import 'community_detail_screen.dart';
import 'map_screen.dart';
import 'home_screen.dart' show selectedCategory;

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  String _district = 'ทั้งหมด';
  String _keyword = '';

  static const _districts = ['ทั้งหมด', 'อ.เมืองภูเก็ต', 'อ.กะทู้', 'อ.ถลาง'];

  @override
  Widget build(BuildContext context) {
    // วาดใหม่เมื่อเปลี่ยนภาษา
    return AnimatedBuilder(
      animation: lang,
      builder: (context, _) => SafeArea(
      child: ValueListenableBuilder<String?>(
        valueListenable: selectedCategory,
        builder: (context, category, _) {
          final list = appState.communities.where((c) {
            final matchDistrict =
                _district == 'ทั้งหมด' || c.district == _district;
            final matchCategory =
                category == null || c.themes.contains(category);
            final matchKeyword = _keyword.isEmpty ||
                c.nameTh.contains(_keyword) ||
                c.nameEn.toLowerCase().contains(_keyword.toLowerCase()) ||
                c.nameZh.contains(_keyword);
            return matchDistrict && matchCategory && matchKeyword;
          }).toList();

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('🏘️ ${tr('communities.title')}', style: AppText.h1),
                          Text('${appState.communities.length} ${tr('communities.count')}',
                              style: AppText.caption
                                  .copyWith(color: AppColors.textLight)),
                        ],
                      ),
                    ),
                    // เปิดแผนที่รวมทุกชุมชน
                    Material(
                      color: AppColors.aquaLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const MapScreen()),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm),
                          child: Row(
                            children: [
                              const Icon(Icons.map_outlined,
                                  size: 18, color: AppColors.teal),
                              const SizedBox(width: 4),
                              Text(tr('communities.map'),
                                  style: const TextStyle(
                                      color: AppColors.teal,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  onChanged: (v) => setState(() => _keyword = v),
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: tr('communities.searchHint'),
                    prefixIcon:
                        Icon(Icons.search, size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ป้ายบอกว่ากำลังกรองด้วยหมวดหมู่จากหน้าแรก
                if (category != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.aquaLight,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${tr('communities.category')}: ${trData(category)}',
                                  style: AppText.hint
                                      .copyWith(color: AppColors.teal)),
                              const SizedBox(width: AppSpacing.xs),
                              GestureDetector(
                                onTap: () => selectedCategory.value = null,
                                child: const Icon(Icons.close,
                                    size: 14, color: AppColors.teal),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final d in _districts)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: AppChip(
                            label: trData(d),
                            selected: _district == d,
                            onTap: () => setState(() => _district = d),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🔍', style: TextStyle(fontSize: 36)),
                              const SizedBox(height: AppSpacing.sm),
                              Text(tr('communities.empty'),
                                  style: AppText.body),
                              const SizedBox(height: AppSpacing.xs),
                              Text(tr('communities.emptyHint'),
                                  style: AppText.caption
                                      .copyWith(color: AppColors.textMuted)),
                            ],
                          ),
                        )
                      // จอแคบเรียงลงมาทีละใบ จอกว้างจัดเป็นตาราง
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final columns =
                                Breakpoints.columnsFor(constraints.maxWidth);

                            if (columns == 1) {
                              return ListView.separated(
                                itemCount: list.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: AppSpacing.md),
                                itemBuilder: (context, i) =>
                                    _communityRow(list[i]),
                              );
                            }

                            return GridView.builder(
                              itemCount: list.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: AppSpacing.md,
                                crossAxisSpacing: AppSpacing.md,
                                mainAxisExtent: 268,
                              ),
                              itemBuilder: (context, i) => CommunityCard(
                                community: list[i],
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => CommunityDetailScreen(
                                        community: list[i]),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _communityRow(Community c) {
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CommunityDetailScreen(community: c)),
      ),
      child: Row(
        children: [
          GradientCover(
              gradient: c.cover,
              imageUrl: c.imageUrl,
              width: 72,
              height: 72,
              radius: AppRadius.md),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.displayName, style: AppText.body),
                Text(c.subName,
                    style: AppText.hint.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.place, size: 12, color: AppColors.coral),
                    Text(c.displayDistrict,
                        style: AppText.hint.copyWith(color: AppColors.textLight)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(c.displayDescription,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.hint.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text('📍${c.placeCount}  🎯${c.activityCount}',
                        style: AppText.hint.copyWith(color: AppColors.textLight)),
                    const SizedBox(width: AppSpacing.sm),
                    if (appState.reviewCountOf(c.id) == 0)
                      Text(tr('common.noReviews'),
                          style: AppText.hint
                              .copyWith(color: AppColors.textMuted))
                    else ...[
                      RatingStars(
                          rating: appState.averageRating(c.id), size: 12),
                      const SizedBox(width: 4),
                      Text('(${appState.reviewCountOf(c.id)})',
                          style: AppText.hint
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}