import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'manage_community_screen.dart';

/// หน้าแรกของผู้ดูแลชุมชน แสดงภาพรวมชุมชนและการจองที่เข้ามา
/// ต่างจากหน้าแรกของนักท่องเที่ยวซึ่งเน้นการค้นหาและแนะนำที่เที่ยว
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await appState.loadIncomingBookings();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  /// ชุมชนกดตอบรับหรือยกเลิกการจอง
  Future<void> _respond(IncomingBooking b, String status) async {
    final ok = await appState.respondToBooking(b.planId, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? AppColors.success : AppColors.danger,
        content: Text(ok
            ? (status == 'ยืนยันแล้ว'
                ? 'ยืนยันการจอง${b.activityName} แล้ว'
                : 'ยกเลิกการจอง${b.activityName} แล้ว')
            : 'ดำเนินการไม่สำเร็จ ลองใหม่อีกครั้ง'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: AnimatedBuilder(
          animation: appState,
          builder: (context, _) {
            final mine = appState.myCommunities;
            final bookings = appState.incomingBookings;
            final upcoming = bookings.where((b) => b.isUpcoming).toList();
            final waiting = appState.pendingBookingCount;
            final activityCount =
                mine.fold<int>(0, (sum, c) => sum + c.activities.length);
            final revenue =
                bookings.fold<int>(0, (sum, b) => sum + b.total);

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                _header(mine.length),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---------- ตัวเลขสรุป ----------
                      Row(
                        children: [
                          Expanded(
                              child: _statCard(
                                  '🏘️',
                                  mine.isEmpty ? '—' : mine.first.nameTh
                                      .replaceFirst('ชุมชน', ''),
                                  'ชุมชนที่ดูแล',
                                  AppColors.teal)),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                              child: _statCard('📋', '$activityCount',
                                  'รายการทั้งหมด', AppColors.tealLight)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                              child: _statCard(
                                  waiting > 0 ? '🔔' : '🗓️',
                                  waiting > 0
                                      ? '$waiting'
                                      : '${upcoming.length}',
                                  waiting > 0
                                      ? 'รอตอบรับ'
                                      : 'การจองที่จะถึง',
                                  waiting > 0
                                      ? AppColors.coral
                                      : AppColors.sunset)),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                              child: _statCard('💰', '฿$revenue',
                                  'ยอดจองสะสม', AppColors.gold)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ---------- ทางลัด ----------
                      PrimaryButton(
                        label: 'จัดการชุมชนและกิจกรรม',
                        icon: Icons.tune,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ManageCommunityScreen()),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ---------- รายการจองที่เข้ามา ----------
                      Row(
                        children: [
                          Text('การจองที่เข้ามา', style: AppText.h2),
                          const Spacer(),
                          if (!_loading)
                            IconButton(
                              icon: const Icon(Icons.refresh,
                                  size: 20, color: AppColors.teal),
                              onPressed: _load,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      if (appState.bookingLoadError != null)
                        Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(alpha: .1),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    size: 18, color: AppColors.danger),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(appState.bookingLoadError!,
                                      style: AppText.hint
                                          .copyWith(color: AppColors.danger)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(AppSpacing.xxl),
                          child: Center(
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5)),
                        )
                      else if (bookings.isEmpty)
                        _emptyBookings(mine.isEmpty)
                      else
                        for (final b in bookings) _bookingCard(b),

                      const SizedBox(height: AppSpacing.xxl),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(int communityCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('สวัสดี ${appState.userName}',
              style: AppText.caption.copyWith(color: AppColors.aqua)),
          const SizedBox(height: 2),
          Text('แดชบอร์ดผู้ดูแลชุมชน',
              style: AppText.h1.copyWith(color: Colors.white)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            communityCount == 0
                ? 'เริ่มต้นด้วยการสร้างชุมชนของคุณ'
                : 'จัดการกิจกรรมและดูการจองของนักท่องเที่ยว',
            style: AppText.hint.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String emoji, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: const Color(0xFFE3EBEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: AppSpacing.xs),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.h2.copyWith(color: color, fontSize: 20)),
          Text(label,
              style: AppText.hint.copyWith(color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _emptyBookings(bool noCommunity) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.aquaLight,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          const Text('📭', style: TextStyle(fontSize: 32)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            noCommunity
                ? 'ยังไม่มีชุมชนในความดูแล'
                : 'ยังไม่มีการจองเข้ามา',
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            noCommunity
                ? 'สร้างชุมชนและลงกิจกรรมเพื่อเริ่มรับจอง'
                : 'เมื่อนักท่องเที่ยวจองกิจกรรม รายการจะขึ้นที่นี่',
            textAlign: TextAlign.center,
            style: AppText.hint.copyWith(color: AppColors.textLight),
          ),
        ],
      ),
    );
  }

  Widget _bookingCard(IncomingBooking b) {
    final confirmed = b.status == 'ยืนยันแล้ว';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ActivityThumb(icon: b.activityIcon, size: 40),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.activityName, style: AppText.body),
                      Text(b.communityName,
                          style: AppText.hint
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 3),
                  decoration: BoxDecoration(
                    color: confirmed
                        ? const Color(0xFFE9F9EF)
                        : AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(b.status,
                      style: AppText.hint.copyWith(
                        color:
                            confirmed ? AppColors.success : AppColors.teal,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            _row(Icons.person_outline, b.guestName),
            if (b.guestPhone.isNotEmpty)
              _row(Icons.phone_outlined, b.guestPhone),
            _row(Icons.event_outlined,
                '${formatThaiDateShort(b.date)} · ${formatTime(b.time)}'),
            _row(Icons.group_outlined, '${b.people} คน'),
            if (b.note.isNotEmpty) _row(Icons.notes, b.note),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: Text('รวม ฿${b.total}',
                  style: AppText.h3.copyWith(color: AppColors.teal)),
            ),
            if (b.needsResponse) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'ยกเลิก',
                      onPressed: () => _respond(b, 'ยกเลิก'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(
                      label: 'ยืนยันรับจอง',
                      icon: Icons.check,
                      onPressed: () => _respond(b, 'ยืนยันแล้ว'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text,
                style: AppText.caption.copyWith(color: AppColors.textLight)),
          ),
        ],
      ),
    );
  }
}