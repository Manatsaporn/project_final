import 'package:flutter/material.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// หน้ารีวิวความพึงพอใจของแต่ละชุมชน
class ReviewsScreen extends StatelessWidget {
  final Community community;
  const ReviewsScreen({super.key, required this.community});

  void _openWriteReview(BuildContext context) {
    double rating = 5;
    final controller = TextEditingController();
    String activityName = community.activities.first.name;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.xl,
            right: AppSpacing.xl,
            top: AppSpacing.xl,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('review.rate'), style: AppText.h3),
              const SizedBox(height: AppSpacing.md),

              // เลือกว่ารีวิวรายการไหน
              DropdownButtonFormField<String>(
                initialValue: activityName,
                isExpanded: true,
                borderRadius: BorderRadius.circular(AppRadius.md),
                style: AppText.bodyRegular.copyWith(color: AppColors.text),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.local_activity_outlined,
                      size: 18, color: AppColors.textMuted),
                ),
                items: [
                  for (final a in community.activities)
                    DropdownMenuItem(value: a.name, child: Text(a.displayName)),
                ],
                onChanged: (v) => setSheet(() => activityName = v!),
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                children: [
                  for (int i = 1; i <= 5; i++)
                    IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => setSheet(() => rating = i.toDouble()),
                      icon: Icon(
                        rating >= i
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 34,
                        color: AppColors.gold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                maxLines: 4,
                style: AppText.bodyRegular,
                decoration: InputDecoration(
                  hintText: tr('review.hint'),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: tr('review.submit'),
                onPressed: () {
                  if (controller.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(tr('review.errEmpty'))),
                    );
                    return;
                  }
                  appState.addReview(
                    community.id,
                    Review(
                      author: appState.userName,
                      activityName: activityName,
                      comment: controller.text.trim(),
                      rating: rating,
                      date: formatThaiDateShort(DateTime.now()),
                    ),
                  );
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr('review.thanks'))),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${tr('review.titlePrefix')}${community.displayName}',
            style: AppText.h3),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final reviews = appState.reviewsOf(community.id);
          final average = appState.averageRating(community.id);

          // นับจำนวนรีวิวแยกตามดาว (5 → 1)
          final dist = List.filled(5, 0);
          for (final r in reviews) {
            dist[(5 - r.rating.round()).clamp(0, 4)]++;
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Column(
                      children: [
                        Text(average.toStringAsFixed(1),
                            style:
                                AppText.display.copyWith(color: AppColors.teal)),
                        RatingStars(rating: average),
                        const SizedBox(height: AppSpacing.xs),
                        Text('${reviews.length} ${tr('review.count')}',
                            style: AppText.hint
                                .copyWith(color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(
                      child: Column(
                        children: [
                          for (int i = 0; i < 5; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Text('${5 - i}', style: AppText.hint),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.star_rounded,
                                      size: 11, color: AppColors.gold),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                          AppRadius.pill),
                                      child: LinearProgressIndicator(
                                        value: reviews.isEmpty
                                            ? 0
                                            : dist[i] / reviews.length,
                                        minHeight: 6,
                                        backgroundColor: AppColors.aquaLight,
                                        valueColor: const AlwaysStoppedAnimation(
                                            AppColors.tealLight),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SecondaryButton(
                label: tr('review.write'),
                icon: Icons.edit_outlined,
                onPressed: () => _openWriteReview(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (reviews.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                  child: Center(
                    child: Text(tr('review.empty'),
                        style: AppText.caption
                            .copyWith(color: AppColors.textMuted)),
                  ),
                ),
              for (final r in reviews)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.aquaLight,
                              child: Icon(Icons.person,
                                  size: 16, color: AppColors.teal),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.author, style: AppText.body),
                                  Text('${community.activityDisplayName(r.activityName)} · ${r.date}',
                                      style: AppText.hint
                                          .copyWith(color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                            RatingStars(rating: r.rating, size: 13),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(r.comment,
                            style: AppText.bodyRegular
                                .copyWith(color: AppColors.textLight)),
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
}