import 'dart:async';

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// หน้าหลักของผู้ดูแลระบบ ใช้ตรวจและอนุมัติชุมชนกับกิจกรรมที่ผู้นำชุมชนส่งเข้ามา
/// ของที่ยังไม่อนุมัติ นักท่องเที่ยวจะยังไม่เห็นในแอป
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  List<PendingItem> _pending = [];
  bool _loading = true;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _load();
    _poller = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await SupabaseService.fetchPending();
      if (!mounted) return;
      setState(() {
        _pending = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _moderate(PendingItem item, String status,
      {String? reason}) async {
    final ok = await SupabaseService.moderate(
      type: item.type,
      id: item.id,
      status: status,
      reason: reason,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? AppColors.success : AppColors.danger,
        content: Text(ok
            ? (status == 'approved'
                ? 'อนุมัติ${item.title} แล้ว'
                : 'ปฏิเสธ${item.title} แล้ว')
            : 'ดำเนินการไม่สำเร็จ ตรวจสิทธิ์ผู้ดูแลระบบ'),
      ),
    );

    if (ok) {
      setState(() => _pending.remove(item));
      // โหลดข้อมูลชุดใหม่ ให้ชุมชนที่เพิ่งอนุมัติขึ้นในแอปทันที
      appState.loadEverything();
    }
  }

  /// ถามเหตุผลก่อนปฏิเสธ เพื่อให้ผู้นำชุมชนรู้ว่าต้องแก้อะไร
  Future<void> _askReject(PendingItem item) async {
    final ctrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text('ปฏิเสธรายการนี้', style: AppText.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: AppText.body),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: ctrl,
              maxLines: 3,
              style: AppText.bodyRegular,
              decoration: const InputDecoration(
                hintText: 'เหตุผล เช่น ข้อมูลไม่ครบ หรือรูปไม่ชัด',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('ยกเลิก',
                style: AppText.caption.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('ปฏิเสธ',
                style: AppText.caption.copyWith(
                    color: AppColors.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _moderate(item, 'rejected',
          reason: ctrl.text.trim().isEmpty ? null : ctrl.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final communities =
        _pending.where((p) => p.type == 'community').length;
    final activities = _pending.where((p) => p.type == 'activity').length;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _header(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: _statCard('🏘️', '$communities',
                              'ชุมชนรออนุมัติ', AppColors.teal)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                          child: _statCard('📋', '$activities',
                              'กิจกรรมรออนุมัติ', AppColors.sunset)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Text('รอการตรวจสอบ', style: AppText.h2),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh,
                            size: 20, color: AppColors.teal),
                        onPressed: _load,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.xxl),
                      child:
                          Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
                    )
                  else if (_pending.isEmpty)
                    _emptyState()
                  else
                    for (final item in _pending) _pendingCard(item),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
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
          Text('ผู้ดูแลระบบ',
              style: AppText.h1.copyWith(color: Colors.white)),
          const SizedBox(height: AppSpacing.xs),
          Text('ตรวจและอนุมัติเนื้อหาก่อนเผยแพร่ให้นักท่องเที่ยว',
              style: AppText.hint.copyWith(color: Colors.white70)),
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
          Text(value, style: AppText.h2.copyWith(color: color, fontSize: 22)),
          Text(label,
              style: AppText.hint.copyWith(color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.aquaLight,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          const Text('✅', style: TextStyle(fontSize: 32)),
          const SizedBox(height: AppSpacing.sm),
          Text('ไม่มีรายการค้าง', style: AppText.body),
          const SizedBox(height: AppSpacing.xs),
          Text('เมื่อผู้นำชุมชนส่งชุมชนหรือกิจกรรมใหม่เข้ามา\nรายการจะขึ้นที่นี่',
              textAlign: TextAlign.center,
              style: AppText.hint.copyWith(color: AppColors.textLight)),
        ],
      ),
    );
  }

  Widget _pendingCard(PendingItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ActivityThumb(
                    icon: item.icon, imageUrl: item.imageUrl, size: 48),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: AppText.body),
                      Text(item.subtitle,
                          style: AppText.hint
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 3),
                  decoration: BoxDecoration(
                    color: item.type == 'community'
                        ? AppColors.aquaLight
                        : const Color(0xFFFFF1E0),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(item.typeLabel,
                      style: AppText.hint.copyWith(
                        color: item.type == 'community'
                            ? AppColors.teal
                            : AppColors.sunset,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ],
            ),
            if (item.ownerName.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(Icons.person_outline,
                      size: 15, color: AppColors.textMuted),
                  const SizedBox(width: AppSpacing.sm),
                  Text('ส่งโดย ${item.ownerName}',
                      style: AppText.hint
                          .copyWith(color: AppColors.textLight)),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'ปฏิเสธ',
                    onPressed: () => _askReject(item),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: PrimaryButton(
                    label: 'อนุมัติ',
                    icon: Icons.check,
                    onPressed: () => _moderate(item, 'approved'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}