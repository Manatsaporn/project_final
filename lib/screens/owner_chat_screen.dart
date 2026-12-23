import 'dart:async';

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'chat_room_screen.dart';

/// แท็บแชทของผู้ดูแลชุมชน
///
/// แสดงรายชื่อนักท่องเที่ยวที่ทักเข้ามาในชุมชนของตัวเอง แยกห้องรายคน
/// ต่างจากฝั่งนักท่องเที่ยวที่เห็นรายชื่อชุมชนให้เลือกคุย
class OwnerChatScreen extends StatefulWidget {
  const OwnerChatScreen({super.key});

  @override
  State<OwnerChatScreen> createState() => _OwnerChatScreenState();
}

class _OwnerChatScreenState extends State<OwnerChatScreen> {
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => appState.refreshChats());

    // ดึงข้อมูลใหม่ทุก 10 วินาที กันกรณีสัญญาณเรียลไทม์หลุด
    _poller = Timer.periodic(
        const Duration(seconds: 10), (_) => appState.refreshChats());
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final community = appState.myCommunity;
          final threads = appState.guestThreads;

          return Column(
            children: [
              _header(community?.nameTh, threads.length),
              Expanded(
                child: community == null
                    ? _empty(
                        emoji: '🏘️',
                        title: 'ยังไม่มีชุมชนในความดูแล',
                        detail: 'เมื่อบัญชีของคุณผูกกับชุมชนแล้ว\n'
                            'ห้องแชทจะแสดงที่นี่',
                      )
                    : threads.isEmpty
                        ? _empty(
                            emoji: '📭',
                            title: 'ยังไม่มีนักท่องเที่ยวทักเข้ามา',
                            detail: 'เมื่อมีคนส่งข้อความถึง${community.nameTh}\n'
                                'ห้องสนทนาจะขึ้นที่นี่',
                            onRefresh: appState.refreshChats,
                          )
                        : RefreshIndicator(
                            onRefresh: appState.refreshChats,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              itemCount: threads.length,
                              itemBuilder: (context, i) {
                                final t = threads[i];
                                final unread = appState.unreadOf(t.key);

                                return Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: AppSpacing.md),
                                  child: AppCard(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ChatRoomScreen(
                                          community: community,
                                          guestId: t.guestId,
                                          title: t.guestName,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const CircleAvatar(
                                          radius: 22,
                                          backgroundColor: AppColors.aquaLight,
                                          child: Icon(Icons.person,
                                              color: AppColors.teal, size: 22),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(t.guestName,
                                                  style: AppText.body),
                                              Text(
                                                t.lastMessage,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppText.hint.copyWith(
                                                    color:
                                                        AppColors.textMuted),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(_timeLabel(t.lastAt),
                                                style: AppText.hint.copyWith(
                                                    color:
                                                        AppColors.textMuted)),
                                            const SizedBox(height: 4),
                                            if (unread > 0)
                                              Container(
                                                padding: const EdgeInsets
                                                    .symmetric(
                                                    horizontal: 6, vertical: 2),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.coral,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Text('$unread',
                                                    style: const TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.white)),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(String? communityName, int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('💬 แชท', style: AppText.h1.copyWith(color: Colors.white)),
          Text(
            communityName == null
                ? 'คุยกับนักท่องเที่ยวที่สนใจชุมชนของคุณ'
                : count == 0
                    ? '$communityName · ยังไม่มีข้อความ'
                    : '$communityName · $count ห้องสนทนา',
            style: AppText.caption.copyWith(color: AppColors.aqua),
          ),
        ],
      ),
    );
  }

  Widget _empty({
    required String emoji,
    required String title,
    required String detail,
    Future<void> Function()? onRefresh,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 44)),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: AppText.h3),
            const SizedBox(height: AppSpacing.xs),
            Text(detail,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: AppColors.textLight)),
            if (onRefresh != null) ...[
              const SizedBox(height: AppSpacing.lg),
              TextButton.icon(
                onPressed: () => onRefresh(),
                icon: const Icon(Icons.refresh, size: 18, color: AppColors.teal),
                label: Text('รีเฟรช',
                    style: AppText.caption.copyWith(color: AppColors.teal)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// เวลาแบบย่อ วันนี้แสดงเวลา วันก่อนหน้าแสดงวันที่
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