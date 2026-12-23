import 'dart:async';

import 'package:flutter/material.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';

class ChatRoomScreen extends StatefulWidget {
  final Community community;

  /// รหัสนักท่องเที่ยวเจ้าของห้อง ถ้าไม่ส่งมาแปลว่าเป็นห้องของผู้ใช้เอง
  /// ฝั่งผู้ดูแลจะส่งรหัสของนักท่องเที่ยวที่เลือกจากรายการเข้ามา
  final String? guestId;

  /// ชื่อที่แสดงบนหัวห้อง ฝั่งผู้ดูแลใช้ชื่อนักท่องเที่ยว
  final String? title;

  /// ซ่อนปุ่มย้อนกลับเมื่อใช้เป็นแท็บ เพราะไม่มีหน้าก่อนหน้าให้กลับไป
  final bool showBackButton;

  const ChatRoomScreen({
    super.key,
    required this.community,
    this.guestId,
    this.title,
    this.showBackButton = true,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  /// เจ้าของห้อง ถ้าไม่ระบุคือผู้ใช้ปัจจุบัน
  String get _guestId => widget.guestId ?? appState.myId;
  String get _threadKey => appState.chatKey(widget.community.id, _guestId);
  bool get _isOwnerView => widget.guestId != null;

  Timer? _poller;

  @override
  void initState() {
    super.initState();
    // เข้าห้องแล้วถือว่าอ่านแล้ว ดึงข้อความล่าสุด และเลื่อนลงล่างสุด
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      appState.markRead(_threadKey);
      await appState.refreshChats();
      if (!mounted) return;
      appState.markRead(_threadKey);
      _scrollToBottom();
    });

    // อยู่ในห้องให้ดึงข้อความใหม่ทุก 5 วินาที กันสัญญาณเรียลไทม์หลุด
    _poller = Timer.periodic(const Duration(seconds: 5), (_) async {
      await appState.refreshChats();
      if (!mounted) return;
      appState.markRead(_threadKey);
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final now = TimeOfDay.now();
    appState.sendMessage(widget.community.id, _guestId, text,
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}');
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm, AppSpacing.xxl * 1.4, AppSpacing.lg, AppSpacing.lg),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Row(
              children: [
                if (widget.showBackButton)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  )
                else
                  const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          _isOwnerView
                              ? '👤 ${widget.title ?? trData('นักท่องเที่ยว')}'
                              : '🏘️ ${widget.community.displayName}',
                          style: AppText.h3.copyWith(color: Colors.white)),
                      Text(
                          _isOwnerView
                              ? widget.community.displayName
                              : '🌐 ${tr('chat.autoTranslate')} · 🟢 Realtime',
                          style: AppText.hint.copyWith(color: AppColors.aqua)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: appState,
              builder: (context, _) {
                final messages = appState.messagesOf(_threadKey);
                WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _scrollToBottom());
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                        _isOwnerView
                            ? tr('chat.emptyRoomOwner')
                            : tr('chat.emptyRoomGuest'),
                        style:
                            AppText.caption.copyWith(color: AppColors.textMuted)),
                  );
                }
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final m = messages[i];
                    final prev = i == 0 ? null : messages[i - 1];
                    final next =
                        i == messages.length - 1 ? null : messages[i + 1];

                    // ขึ้นวันใหม่ให้คั่นด้วยป้ายวันที่
                    final newDay = prev == null ||
                        !_sameDay(prev.sentAt, m.sentAt);

                    // ข้อความติดกันจากคนเดียวกันในนาทีเดียวกัน ถือเป็นกลุ่มเดียว
                    final firstOfGroup = newDay ||
                        prev.isMe != m.isMe ||
                        prev.author != m.author;
                    final lastOfGroup = next == null ||
                        next.isMe != m.isMe ||
                        next.author != m.author ||
                        !_sameDay(next.sentAt, m.sentAt) ||
                        next.time != m.time;

                    return Column(
                      children: [
                        if (newDay) _dateDivider(m.sentAt),
                        _bubble(m,
                            firstOfGroup: firstOfGroup,
                            lastOfGroup: lastOfGroup),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          // แจ้งเตือนเมื่อส่งข้อความไม่สำเร็จ
          AnimatedBuilder(
            animation: appState,
            builder: (context, _) {
              if (appState.chatError == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: AppColors.danger.withValues(alpha: .1),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        size: 16, color: AppColors.danger),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(appState.chatError!,
                          maxLines: 3,
                          style: AppText.hint
                              .copyWith(color: AppColors.danger)),
                    ),
                  ],
                ),
              );
            },
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: Color(0xFFE3EBEB))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: AppText.bodyRegular,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: tr('chat.inputHint'),
                        fillColor: AppColors.bg,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  InkWell(
                    onTap: _send,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        gradient: AppColors.heroGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// ป้ายคั่นวัน แบบเดียวกับแอปแชททั่วไป
  Widget _dateDivider(DateTime at) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    final label = _sameDay(at, now)
        ? tr('chat.today')
        : _sameDay(at, yesterday)
            ? tr('chat.yesterday')
            : formatThaiDateShort(at);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(label,
            style: AppText.hint.copyWith(color: AppColors.textMuted)),
      ),
    );
  }

  /// ฟองข้อความสไตล์แอปแชท
  /// ฝั่งเราอยู่ขวาไม่มีรูปโปรไฟล์ ฝั่งตรงข้ามอยู่ซ้ายมีรูปและชื่อกำกับ
  /// เวลาแสดงนอกฟอง และแสดงเฉพาะข้อความสุดท้ายของแต่ละกลุ่ม
  Widget _bubble(ChatMessage m,
      {required bool firstOfGroup, required bool lastOfGroup}) {
    final maxWidth = MediaQuery.of(context).size.width * .68;

    final bubble = Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      constraints: BoxConstraints(maxWidth: maxWidth),
      decoration: BoxDecoration(
        color: m.isMe ? AppColors.teal : Colors.white,
        border: m.isMe
            ? null
            : Border.all(color: const Color(0xFFE3EBEB)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(m.isMe || !firstOfGroup ? 16 : 4),
          topRight: Radius.circular(!m.isMe || !firstOfGroup ? 16 : 4),
          bottomLeft: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.text,
              style: AppText.bodyRegular
                  .copyWith(color: m.isMe ? Colors.white : AppColors.text)),
          if (m.translated.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm, vertical: 3),
              decoration: BoxDecoration(
                color: m.isMe
                    ? Colors.white24
                    : AppColors.aquaLight,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text('🌐 ${m.translated}',
                  style: AppText.hint.copyWith(
                      color: m.isMe ? Colors.white : AppColors.teal)),
            ),
          ],
        ],
      ),
    );

    final timeLabel = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(m.time,
          style: AppText.hint.copyWith(color: AppColors.textMuted)),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: lastOfGroup ? AppSpacing.md : 3),
      child: Row(
        mainAxisAlignment:
            m.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!m.isMe) ...[
            // ช่องรูปโปรไฟล์ เว้นว่างไว้ถ้าไม่ใช่ข้อความแรกของกลุ่ม
            SizedBox(
              width: 34,
              child: firstOfGroup
                  ? const CircleAvatar(
                      radius: 15,
                      backgroundColor: AppColors.aquaLight,
                      child: Icon(Icons.person,
                          size: 16, color: AppColors.teal),
                    )
                  : null,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: m.isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!m.isMe && firstOfGroup)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(m.author,
                        style: AppText.hint
                            .copyWith(color: AppColors.textLight)),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: m.isMe
                      ? [
                          if (lastOfGroup) timeLabel,
                          Flexible(child: bubble),
                        ]
                      : [
                          Flexible(child: bubble),
                          if (lastOfGroup) timeLabel,
                        ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}