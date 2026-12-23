import 'dart:async';

import 'package:flutter/material.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'chat_room_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => appState.refreshChats());
    // ดึงข้อความใหม่เป็นระยะ เพื่อให้ตัวเลขแจ้งเตือนตรงกับเซิร์ฟเวอร์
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
    return SafeArea(
      child: AnimatedBuilder(
        animation: Listenable.merge([appState, lang]),
        builder: (context, _) {
          final isOwner = appState.userRole == 'ผู้นำชุมชน';

          // ผู้ดูแลชุมชนเห็นห้องของชุมชนตัวเอง
          // นักท่องเที่ยวเห็นเฉพาะชุมชนที่เคยเริ่มคุยแล้ว
          // เริ่มคุยครั้งแรกได้จากปุ่ม "คุยกับชุมชน" ในหน้ารายละเอียดชุมชน
          final rooms = isOwner
              ? appState.myCommunities
              : appState.communities
                  .where((c) =>
                      appState.messagesOf(appState.myChatKey(c.id)).isNotEmpty)
                  .toList();

          return ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Row(
              children: [
                const Icon(Icons.chat_bubble_outline,
                    color: AppColors.teal, size: 26),
                const SizedBox(width: AppSpacing.sm),
                Text(tr('chat.title'), style: AppText.h1),
              ],
            ),
            Text(
                isOwner
                    ? tr('chat.subOwner')
                    : rooms.isEmpty
                        ? tr('chat.subNone')
                        : '${rooms.length} ${tr('chat.rooms')}',
                style: AppText.caption.copyWith(color: AppColors.textLight)),
            const SizedBox(height: AppSpacing.lg),

            if (rooms.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.aquaLight,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.forum_outlined,
                        size: 36, color: AppColors.teal),
                    const SizedBox(height: AppSpacing.sm),
                    Text(tr('chat.emptyTitle'), style: AppText.body),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isOwner
                          ? tr('chat.emptyOwner')
                          : tr('chat.emptyGuest'),
                      textAlign: TextAlign.center,
                      style: AppText.hint
                          .copyWith(color: AppColors.textLight),
                    ),
                    if (!isOwner) ...[
                      const SizedBox(height: AppSpacing.lg),
                      SecondaryButton(
                        label: tr('chat.goCommunities'),
                        icon: Icons.travel_explore,
                        onPressed: () => appState.goToTab(1),
                      ),
                    ],
                  ],
                ),
              ),

            for (final c in rooms)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => ChatRoomScreen(community: c)),
                  ),
                  child: Row(
                    children: [
                      GradientCover(
                        gradient: c.cover,
                        imageUrl: c.imageUrl,
                        width: 44,
                        height: 44,
                        radius: AppRadius.pill,
                        child: c.imageUrl.isEmpty
                            ? const Center(
                                child: Text('🏘️',
                                    style: TextStyle(fontSize: 18)))
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.displayName, style: AppText.body),
                            Text(appState.previewOf(appState.myChatKey(c.id)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.hint
                                    .copyWith(color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      if (appState.unreadOf(appState.myChatKey(c.id)) > 0)
                        Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.coral,
                            shape: BoxShape.circle,
                          ),
                          child: Text('${appState.unreadOf(appState.myChatKey(c.id))}',
                              style:
                                  AppText.hint.copyWith(color: Colors.white)),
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
}