import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// หน้าจัดการผู้ใช้ สำหรับผู้ดูแลระบบ
/// เห็นทุกบัญชีพร้อมสรุปกิจกรรม และเปลี่ยนบทบาทได้
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String _filter = 'ทั้งหมด';

  static const _roles = ['นักท่องเที่ยว', 'ผู้นำชุมชน', 'ผู้ดูแลระบบ'];
  static const _filters = ['ทั้งหมด', ..._roles];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await SupabaseService.fetchUserSummary();
      if (!mounted) return;
      setState(() {
        _users = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _changeRole(Map<String, dynamic> user) async {
    final current = (user['role'] as String?) ?? '';

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('เปลี่ยนบทบาท', style: AppText.h2),
            Text((user['full_name'] as String?) ?? '',
                style: AppText.caption.copyWith(color: AppColors.textLight)),
            const SizedBox(height: AppSpacing.lg),
            for (final r in _roles)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text(_emojiFor(r),
                    style: const TextStyle(fontSize: 20)),
                title: Text(r, style: AppText.bodyRegular),
                trailing: r == current
                    ? const Icon(Icons.check_circle, color: AppColors.teal)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(r),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );

    if (picked == null || picked == current) return;

    final ok = await SupabaseService.setUserRole(user['id'] as String, picked);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? AppColors.success : AppColors.danger,
        content: Text(ok
            ? 'เปลี่ยนบทบาทเป็น $picked แล้ว'
            : 'เปลี่ยนไม่สำเร็จ · ระบบต้องมีผู้ดูแลระบบอย่างน้อยหนึ่งคน'),
      ),
    );
    if (ok) _load();
  }

  String _emojiFor(String role) => role == 'ผู้ดูแลระบบ'
      ? '🛡️'
      : role == 'ผู้นำชุมชน'
          ? '🏘️'
          : '👤';

  @override
  Widget build(BuildContext context) {
    final visible = _filter == 'ทั้งหมด'
        ? _users
        : _users.where((u) => u['role'] == _filter).toList();

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl,
                AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('👥 ผู้ใช้ในระบบ',
                    style: AppText.h1.copyWith(color: Colors.white)),
                Text('ทั้งหมด ${_users.length} บัญชี · แตะเพื่อเปลี่ยนบทบาท',
                    style: AppText.caption.copyWith(color: AppColors.aqua)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in _filters)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: AppChip(
                        label: f,
                        selected: _filter == f,
                        onTap: () => setState(() => _filter = f),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xxl),
                      itemCount: visible.length,
                      itemBuilder: (context, i) => _userCard(visible[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _userCard(Map<String, dynamic> user) {
    final role = (user['role'] as String?) ?? '';
    final isMe = user['id'] == appState.myId;

    final detail = [
      (user['email'] as String?) ?? '',
      if ((user['phone'] as String?)?.isNotEmpty ?? false) user['phone'],
      if ((user['nationality'] as String?)?.isNotEmpty ?? false)
        user['nationality'],
    ].where((e) => (e as String).isNotEmpty).join(' · ');

    final community = user['community_name'] as String?;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: () => _changeRole(user),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(_emojiFor(role), style: const TextStyle(fontSize: 22)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                                (user['full_name'] as String?) ?? 'ไม่ระบุชื่อ',
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body),
                          ),
                          if (isMe)
                            Padding(
                              padding:
                                  const EdgeInsets.only(left: AppSpacing.sm),
                              child: Text('(คุณ)',
                                  style: AppText.hint
                                      .copyWith(color: AppColors.teal)),
                            ),
                        ],
                      ),
                      Text(detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.hint
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(role,
                      style: AppText.hint.copyWith(
                          color: AppColors.teal,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            if (community != null && community.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(Icons.holiday_village_outlined,
                      size: 15, color: AppColors.textMuted),
                  const SizedBox(width: AppSpacing.sm),
                  Text('ดูแล$community',
                      style: AppText.hint
                          .copyWith(color: AppColors.textLight)),
                ],
              ),
            ],
            const Divider(height: AppSpacing.xl),
            Row(
              children: [
                _stat('🧳', user['plan_count'], 'แผนทริป'),
                _stat('🗓️', user['booking_count'], 'การจอง'),
                _stat('⭐', user['review_count'], 'รีวิว'),
                _stat('💬', user['message_count'], 'ข้อความ'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String emoji, dynamic value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text('$emoji ${(value as num?)?.toInt() ?? 0}',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
          Text(label,
              style: AppText.hint.copyWith(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}