import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../services/app_language.dart';
import '../widgets/common.dart';
import 'trip_detail_screen.dart';

class TripPlansScreen extends StatefulWidget {
  const TripPlansScreen({super.key});

  @override
  State<TripPlansScreen> createState() => _TripPlansScreenState();
}

class _TripPlansScreenState extends State<TripPlansScreen> {
  /// 0 = กำลังจะถึง, 1 = ผ่านมาแล้ว
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AnimatedBuilder(
        animation: Listenable.merge([appState, lang]),
        builder: (context, _) {
          final plans = appState.plans;
          final upcoming = plans.where((p) => p.isUpcoming).toList();
          final past = plans.where((p) => !p.isUpcoming).toList();
          final visible = _tab == 0 ? upcoming : past;

          if (plans.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('trip.title'), style: AppText.h1),
                  Text(tr('trip.empty'),
                      style:
                          AppText.caption.copyWith(color: AppColors.textLight)),
                  const Spacer(),
                  Center(child: _emptyState()),
                  const Spacer(),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Text(tr('trip.title'), style: AppText.h1),
              Text('${plans.length} ${tr('trip.plans')} · ${tr('trip.budget')} ฿${appState.grandTotal}',
                  style: AppText.caption.copyWith(color: AppColors.textLight)),
              const SizedBox(height: AppSpacing.lg),

              // แยกทริปที่กำลังจะถึงออกจากทริปที่ผ่านมาแล้ว
              Row(
                children: [
                  _tabChip(tr('trip.upcoming'), upcoming.length, 0),
                  const SizedBox(width: AppSpacing.sm),
                  _tabChip(tr('trip.past'), past.length, 1),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxl),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_tab == 0 ? '🗓️' : '📁',
                            style: const TextStyle(fontSize: 36)),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                            _tab == 0
                                ? tr('trip.noUpcoming')
                                : tr('trip.noPast'),
                            style: AppText.caption
                                .copyWith(color: AppColors.textLight)),
                      ],
                    ),
                  ),
                )
              else
                for (final p in visible) _planCard(context, p),
            ],
          );
        },
      ),
    );
  }

  /// ปุ่มสลับระหว่างทริปที่จะถึงกับทริปที่ผ่านมา
  Widget _tabChip(String label, int count, int value) {
    final selected = _tab == value;
    return Expanded(
      child: Material(
        color: selected ? AppColors.teal : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: () => setState(() => _tab = value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Center(
              child: Text('$label ($count)',
                  style: AppText.caption.copyWith(
                    color: selected ? Colors.white : AppColors.textLight,
                    fontWeight: FontWeight.w700,
                  )),
            ),
          ),
        ),
      ),
    );
  }

  Widget _planCard(BuildContext context, TripPlan p) {
    final confirmed = p.status == 'ยืนยันแล้ว';
    final community = appState.communityById(p.communityId);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TripDetailScreen(plan: p)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(p.displayTitle(community), style: AppText.h3)),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 3),
                  decoration: BoxDecoration(
                    color: confirmed ? AppColors.aquaLight : AppColors.sand,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(p.statusLabel,
                      style: AppText.hint.copyWith(
                        color: confirmed ? AppColors.teal : AppColors.gold,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('📍 ${community.displayName}',
                style: AppText.hint.copyWith(color: AppColors.textLight)),
            Text('📅 ${p.dateRange}  ·  👥 ${p.people} ${tr('trip.people')}  ·  🎯 ${p.items.length} ${tr('trip.items')}',
                style: AppText.hint.copyWith(color: AppColors.textLight)),
            const Divider(height: AppSpacing.xl, color: Color(0xFFEDF3F3)),
            Row(
              children: [
                Expanded(
                  child: Text(tr('trip.budget'),
                      style: AppText.caption.copyWith(color: AppColors.textLight)),
                ),
                Text('฿${p.total}',
                    style: AppText.h3.copyWith(color: AppColors.teal)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Column(
      children: [
        const Text('🗺️', style: TextStyle(fontSize: 40)),
        const SizedBox(height: AppSpacing.md),
        Text(tr('trip.empty'), style: AppText.h3),
        const SizedBox(height: AppSpacing.xs),
        Text(tr('trip.emptyHint'),
            style: AppText.caption.copyWith(color: AppColors.textMuted)),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: 160,
          child: PrimaryButton(
            label: tr('trip.explore'),
            onPressed: () => appState.goToTab(1),
          ),
        ),
      ],
    );
  }
}