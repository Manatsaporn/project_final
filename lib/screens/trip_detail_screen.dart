import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../services/app_language.dart';
import '../widgets/common.dart';
import 'community_detail_screen.dart';
import 'chat_room_screen.dart';

class TripDetailScreen extends StatelessWidget {
  final TripPlan plan;
  const TripDetailScreen({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    final community = appState.communityById(plan.communityId);

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([appState, lang]),
        builder: (context, _) {
          // ถ้าลบรายการจนหมด แผนจะถูกลบไปด้วย ให้เด้งกลับอัตโนมัติ
          if (!appState.plans.contains(plan)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.of(context).canPop()) Navigator.of(context).pop();
            });
            return const SizedBox.shrink();
          }

          final confirmed = plan.status == 'ยืนยันแล้ว';
          final cancelled = plan.status == 'ยกเลิก';

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl,
                    AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
                decoration: const BoxDecoration(gradient: AppColors.heroGradient),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(plan.displayTitle(community),
                        style: AppText.h1.copyWith(color: Colors.white)),
                    Text('${community.displayName} · ${plan.dateRange}',
                        style: AppText.caption.copyWith(color: AppColors.aqua)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          StatItem(value: '${plan.people}', label: tr('trip.people')),
                          StatItem(value: '${plan.dayCount}', label: tr('trip.days')),
                          StatItem(value: '฿${plan.total}', label: tr('trip.budget')),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(child: Text(tr('trip.itemList'), style: AppText.h3)),
                        Text(tr('trip.swipeToDelete'),
                            style: AppText.hint
                                .copyWith(color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final item in plan.items)
                      _itemRow(context, item, community),
                    const SizedBox(height: AppSpacing.sm),
                    DottedAddButton(
                      label: tr('trip.addItem'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              CommunityDetailScreen(community: community),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.sand,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr('trip.grandTotal'), style: AppText.body),
                                Text(tr('trip.autoTotal'),
                                    style: AppText.hint
                                        .copyWith(color: AppColors.textLight)),
                              ],
                            ),
                          ),
                          Text('฿${plan.total}',
                              style: AppText.h1.copyWith(color: AppColors.teal)),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                color: AppColors.card,
                child: SafeArea(
                  top: false,
                  // การจองถูกส่งให้ชุมชนตั้งแต่ตอนกดจองแล้ว
                  // ที่นี่จึงเป็นการรอผลจากชุมชน ไม่ใช่ให้นักท่องเที่ยวยืนยันเอง
                  child: cancelled
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cancel_outlined,
                                color: AppColors.textMuted, size: 20),
                            const SizedBox(width: AppSpacing.sm),
                            Text(tr('trip.cancelled'),
                                style: AppText.body
                                    .copyWith(color: AppColors.textMuted)),
                          ],
                        )
                      : confirmed
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppColors.success, size: 20),
                            const SizedBox(width: AppSpacing.sm),
                            Text(tr('trip.confirmed'),
                                style: AppText.body
                                    .copyWith(color: AppColors.success)),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.hourglass_top,
                                    color: AppColors.gold, size: 18),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: Text(
                                      '${tr('trip.sentTo')} ${community.displayName}'
                                      ' · ${tr('trip.waiting')}',
                                      style: AppText.caption
                                          .copyWith(color: AppColors.gold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: SecondaryButton(
                                    label: tr('trip.ask'),
                                    icon: Icons.chat_bubble_outline,
                                    onPressed: () =>
                                        Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ChatRoomScreen(
                                            community: community),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: DangerButton(
                                    label: tr('trip.cancelBooking'),
                                    onPressed: () =>
                                        _cancelBooking(context, plan),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }



  Widget _itemRow(BuildContext context, TripItem item, Community community) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Dismissible(
        key: ValueKey(item),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.coralLight,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.danger),
        ),
        onDismissed: (_) {
          appState.removeItem(plan, item);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${item.activity.displayName} · ${tr('trip.removed')}')),
          );
        },
        child: AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.aquaLight,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: ActivityThumb(
                    icon: item.activity.icon,
                    imageUrl: item.activity.imageUrl,
                    fallbackUrl: community.imageUrl,
                    size: 40),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.activity.displayName, style: AppText.body),
                    Text(
                        '${formatThaiDateShort(item.date)} ${formatTime(item.time)}',
                        style:
                            AppText.hint.copyWith(color: AppColors.textLight)),
                    Text('฿${item.activity.price} × ${item.people} ${tr('trip.people')}',
                        style:
                            AppText.hint.copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text('฿${item.total}',
                  style: AppText.body.copyWith(color: AppColors.teal)),
            ],
          ),
        ),
      ),
    );
  }

  /// ยืนยันก่อนยกเลิก เพราะชุมชนอาจเตรียมของไว้แล้ว
  void _cancelBooking(BuildContext context, TripPlan plan) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text(tr('trip.cancelBooking'), style: AppText.h3),
        content: Text(
          '${plan.displayTitle(appState.communityById(plan.communityId))}\n'
          '${tr('trip.cancelConfirm')}',
          style: AppText.bodyRegular.copyWith(color: AppColors.textLight),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('trip.keepBooking'),
                style: AppText.caption.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final ok = await appState.cancelBooking(plan);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor:
                      ok ? AppColors.textMuted : AppColors.danger,
                  content: Text(ok
                      ? tr('trip.cancelled')
                      : tr('trip.cancelFailed')),
                ),
              );
            },
            child: Text(tr('trip.cancelBooking'),
                style: AppText.caption.copyWith(
                    color: AppColors.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class DottedAddButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const DottedAddButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.aquaLight,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.aqua),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add, size: 18, color: AppColors.teal),
            const SizedBox(width: AppSpacing.sm),
            Text(label, style: AppText.body.copyWith(color: AppColors.teal)),
          ],
        ),
      ),
    );
  }
}