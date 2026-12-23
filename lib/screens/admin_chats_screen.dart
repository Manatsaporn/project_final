import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../services/supabase_service.dart';
import '../widgets/common.dart';

/// หน้าข้อความฝั่งผู้ดูแลระบบ
///
/// เห็นทุกห้องสนทนาระหว่างนักท่องเที่ยวกับชุมชน ใช้ตรวจสอบเมื่อมีการร้องเรียน
/// เป็นการอ่านอย่างเดียว ผู้ดูแลระบบส่งข้อความแทนใครไม่ได้
class AdminChatsScreen extends StatefulWidget {
  const AdminChatsScreen({super.key});

  @override
  State<AdminChatsScreen> createState() => _AdminChatsScreenState();
}

class _AdminChatsScreenState extends State<AdminChatsScreen> {
  List<AdminThread> _threads = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await SupabaseService.fetchAllChatThreads();
      if (!mounted) return;
      setState(() {
        _threads = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final visible = q.isEmpty
        ? _threads
        : _threads
            .where((t) =>
                t.guestName.toLowerCase().contains(q) ||
                t.communityName.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      body: Column(
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: TextField(
              style: AppText.bodyRegular,
              decoration: const InputDecoration(
                hintText: 'ค้นหาชื่อนักท่องเที่ยวหรือชุมชน',
                prefixIcon: Icon(Icons.search,
                    size: 18, color: AppColors.textMuted),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5))
                : visible.isEmpty
                    ? _empty()
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0,
                              AppSpacing.lg, AppSpacing.xxl),
                          itemCount: visible.length,
                          itemBuilder: (context, i) =>
                              _threadCard(visible[i]),
                        ),
                      ),
          ),
        ],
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
          Text('💬 ข้อความทั้งหมด',
              style: AppText.h1.copyWith(color: Colors.white)),
          Text(
              _threads.isEmpty
                  ? 'ยังไม่มีการสนทนาในระบบ'
                  : '${_threads.length} ห้องสนทนา · อ่านอย่างเดียว',
              style: AppText.caption.copyWith(color: AppColors.aqua)),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📭', style: TextStyle(fontSize: 44)),
            const SizedBox(height: AppSpacing.md),
            Text(
                _query.isEmpty
                    ? 'ยังไม่มีการสนทนา'
                    : 'ไม่พบห้องที่ตรงกับคำค้น',
                style: AppText.h3),
            const SizedBox(height: AppSpacing.xs),
            Text(
                _query.isEmpty
                    ? 'เมื่อนักท่องเที่ยวเริ่มคุยกับชุมชน\nห้องสนทนาจะขึ้นที่นี่'
                    : 'ลองค้นด้วยคำอื่น',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: AppColors.textLight)),
          ],
        ),
      ),
    );
  }

  Widget _threadCard(AdminThread t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AdminThreadScreen(thread: t)),
        ),
        child: Row(
          children: [
            ActivityThumb(
                icon: '🏘️', imageUrl: t.communityCover, size: 46),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${t.guestName} ↔ ${t.communityName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body),
                  Text(t.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.hint
                          .copyWith(color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_timeLabel(t.lastAt),
                    style:
                        AppText.hint.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 4),
                Text('${t.messageCount} ข้อความ',
                    style: AppText.hint.copyWith(color: AppColors.teal)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(DateTime at) {
    final now = DateTime.now();
    final sameDay =
        at.year == now.year && at.month == now.month && at.day == now.day;
    if (sameDay) {
      return '${at.hour.toString().padLeft(2, '0')}:'
          '${at.minute.toString().padLeft(2, '0')}';
    }
    return '${at.day}/${at.month}';
  }
}

/// อ่านบทสนทนาย้อนหลังในห้องหนึ่ง
class AdminThreadScreen extends StatefulWidget {
  final AdminThread thread;
  const AdminThreadScreen({super.key, required this.thread});

  @override
  State<AdminThreadScreen> createState() => _AdminThreadScreenState();
}

class _AdminThreadScreenState extends State<AdminThreadScreen> {
  List<ChatMessage> _messages = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await SupabaseService.fetchThreadMessages(
        communityId: widget.thread.communityId,
        guestId: widget.thread.guestId,
      );
      if (!mounted) return;
      setState(() {
        _messages = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.thread;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(AppSpacing.sm,
                AppSpacing.xxl * 1.3, AppSpacing.lg, AppSpacing.lg),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('👤 ${t.guestName}',
                          style: AppText.h3.copyWith(color: Colors.white)),
                      Text('🏘️ ${t.communityName}',
                          style:
                              AppText.hint.copyWith(color: AppColors.aqua)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5))
                : _messages.isEmpty
                    ? Center(
                        child: Text('ไม่มีข้อความในห้องนี้',
                            style: AppText.caption
                                .copyWith(color: AppColors.textMuted)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: _messages.length,
                        itemBuilder: (context, i) {
                          final m = _messages[i];
                          final prev = i == 0 ? null : _messages[i - 1];
                          final next = i == _messages.length - 1
                              ? null
                              : _messages[i + 1];

                          final newDay =
                              prev == null || !_sameDay(prev.sentAt, m.sentAt);
                          final firstOfGroup =
                              newDay || prev.author != m.author;
                          final lastOfGroup = next == null ||
                              next.author != m.author ||
                              !_sameDay(next.sentAt, m.sentAt) ||
                              next.time != m.time;

                          return Column(
                            children: [
                              if (newDay) _dateDivider(m.sentAt),
                              _row(m,
                                  firstOfGroup: firstOfGroup,
                                  lastOfGroup: lastOfGroup),
                            ],
                          );
                        },
                      ),
          ),
          // ย้ำว่าเป็นโหมดอ่านอย่างเดียว จะได้ไม่สับสนว่าทำไมพิมพ์ไม่ได้
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            color: AppColors.card,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.visibility_outlined,
                    size: 16, color: AppColors.textMuted),
                const SizedBox(width: AppSpacing.sm),
                Text('โหมดตรวจสอบ · ผู้ดูแลระบบส่งข้อความไม่ได้',
                    style:
                        AppText.hint.copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// ป้ายคั่นวัน แบบเดียวกับห้องแชทปกติ
  Widget _dateDivider(DateTime at) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    final label = _sameDay(at, now)
        ? 'วันนี้'
        : _sameDay(at, yesterday)
            ? 'เมื่อวาน'
            : formatThaiDateShort(at);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(label,
            style: AppText.hint.copyWith(color: AppColors.textMuted)),
      ),
    );
  }

  /// ในมุมมองผู้ดูแลระบบ ไม่มีใครเป็น "ฉัน"
  /// จึงวางนักท่องเที่ยวไว้ซ้าย และฝั่งชุมชนไว้ขวา
  Widget _row(ChatMessage m,
      {required bool firstOfGroup, required bool lastOfGroup}) {
    final fromGuest = m.author == widget.thread.guestName;
    final maxWidth = MediaQuery.of(context).size.width * .62;

    final bubble = Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      constraints: BoxConstraints(maxWidth: maxWidth),
      decoration: BoxDecoration(
        color: fromGuest ? Colors.white : AppColors.aquaLight,
        border: Border.all(color: const Color(0xFFE3EBEB)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(fromGuest && firstOfGroup ? 4 : 16),
          topRight: Radius.circular(!fromGuest && firstOfGroup ? 4 : 16),
          bottomLeft: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
        ),
      ),
      child: Text(m.text,
          style: AppText.bodyRegular.copyWith(color: AppColors.text)),
    );

    final timeLabel = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(m.time,
          style: AppText.hint.copyWith(color: AppColors.textMuted)),
    );

    final avatar = SizedBox(
      width: 34,
      child: firstOfGroup
          ? CircleAvatar(
              radius: 15,
              backgroundColor:
                  fromGuest ? AppColors.aquaLight : AppColors.tealLight,
              child: Icon(fromGuest ? Icons.person : Icons.holiday_village,
                  size: 16,
                  color: fromGuest ? AppColors.teal : Colors.white),
            )
          : null,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: lastOfGroup ? AppSpacing.md : 3),
      child: Row(
        mainAxisAlignment:
            fromGuest ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (fromGuest) ...[avatar, const SizedBox(width: AppSpacing.xs)],
          Flexible(
            child: Column(
              crossAxisAlignment: fromGuest
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                if (firstOfGroup)
                  Padding(
                    padding: const EdgeInsets.only(
                        left: 4, right: 4, bottom: 3),
                    child: Text(m.author,
                        style: AppText.hint
                            .copyWith(color: AppColors.textLight)),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: fromGuest
                      ? [
                          Flexible(child: bubble),
                          if (lastOfGroup) timeLabel,
                        ]
                      : [
                          if (lastOfGroup) timeLabel,
                          Flexible(child: bubble),
                        ],
                ),
              ],
            ),
          ),
          if (!fromGuest) ...[const SizedBox(width: AppSpacing.xs), avatar],
        ],
      ),
    );
  }
}