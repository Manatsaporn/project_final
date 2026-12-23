import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../data/mock_data.dart';
import 'home_screen.dart';
import 'communities_screen.dart';
import 'trip_plans_screen.dart';
import 'chat_list_screen.dart';
import 'profile_screen.dart';
import 'owner_home_screen.dart';
import 'manage_community_screen.dart';
import 'owner_chat_screen.dart';
import 'admin_home_screen.dart';
import 'admin_users_screen.dart';
import 'admin_chats_screen.dart';
import '../services/app_language.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  /// ไอคอนแท็บแบบแอปมือถือ (ตอนไม่ได้เลือก, ตอนเลือกอยู่)
  static const _tabIcons = <String, (IconData, IconData)>{
    'tab.home': (Icons.home_outlined, Icons.home_rounded),
    'tab.communities': (Icons.explore_outlined, Icons.explore),
    'tab.trips': (Icons.luggage_outlined, Icons.luggage),
    'tab.chat': (Icons.chat_bubble_outline, Icons.chat_bubble),
    'tab.messages': (Icons.chat_bubble_outline, Icons.chat_bubble),
    'tab.profile': (Icons.person_outline, Icons.person),
    'tab.approve': (Icons.verified_user_outlined, Icons.verified_user),
    'tab.users': (Icons.group_outlined, Icons.group),
    'tab.dashboard': (Icons.dashboard_outlined, Icons.dashboard),
    'tab.manage': (Icons.storefront_outlined, Icons.storefront),
  };

  /// แท็บของนักท่องเที่ยว เน้นการค้นหาและวางแผนเที่ยว
  static const _touristTabs = [
    ('🏘️', 'tab.home'),
    ('🌏', 'tab.communities'),
    ('🧳', 'tab.trips'),
    ('💬', 'tab.chat'),
    ('👤', 'tab.profile'),
  ];

  /// แท็บของผู้ดูแลระบบ เน้นการตรวจอนุมัติเนื้อหา
  static const _adminTabs = [
    ('🛡️', 'tab.approve'),
    ('🌏', 'tab.communities'),
    ('💬', 'tab.messages'),
    ('👥', 'tab.users'),
    ('👤', 'tab.profile'),
  ];

  /// แท็บของผู้ดูแลชุมชน เน้นการจัดการและรับจอง
  static const _ownerTabs = [
    ('📊', 'tab.dashboard'),
    ('🛠️', 'tab.manage'),
    ('💬', 'tab.chat'),
    ('👤', 'tab.profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([appState, lang]),
      builder: (context, _) {
        final role = appState.userRole;
        final isOwner = role == 'ผู้นำชุมชน';
        final isAdmin = role == 'ผู้ดูแลระบบ';

        final tabs = isAdmin
            ? _adminTabs
            : isOwner
                ? _ownerTabs
                : _touristTabs;

        // ผู้ดูแลระบบไม่มีแท็บแชท จึงไม่ต้องมีจุดแจ้งเตือน
        final chatIndex = isAdmin
            ? -1
            : isOwner
                ? 2
                : 3;

        final pages = isAdmin
            ? [
                const AdminHomeScreen(),
                const CommunitiesScreen(),
                const AdminChatsScreen(),
                const AdminUsersScreen(),
                const ProfileScreen(),
              ]
            : isOwner
                ? [
                    const OwnerHomeScreen(),
                    const ManageCommunityScreen(showBackButton: false),
                    const OwnerChatScreen(),
                    const ProfileScreen(),
                  ]
                : [
                    const HomeScreen(),
                    const CommunitiesScreen(),
                    const TripPlansScreen(),
                    const ChatListScreen(),
                    const ProfileScreen(),
                  ];

        return ValueListenableBuilder<int>(
          valueListenable: appState.tabIndex,
          builder: (context, rawIndex, __) {
            // กันดัชนีเกิน เวลาสลับบทบาทแล้วจำนวนแท็บไม่เท่ากัน
            final index = rawIndex.clamp(0, pages.length - 1);

            // แบบแอปมือถือ ไม่มีแถบนำทางด้านบนแบบเว็บ ใช้แถบแท็บด้านล่างอย่างเดียว
            return Scaffold(
          body: IndexedStack(index: index, children: pages),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: Color(0xFFE3EBEB))),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 62,
                child: Row(
                  children: [
                    for (int i = 0; i < tabs.length; i++)
                      Expanded(
                        child: InkWell(
                          onTap: () => appState.goToTab(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _tabIcon(tabs, i, index, chatIndex,
                                  isOwner: isOwner),
                              const SizedBox(height: 2),
                              Text(
                                tr(tabs[i].$2),
                                style: AppText.hint.copyWith(
                                  color: index == i
                                      ? AppColors.teal
                                      : AppColors.textMuted,
                                  fontWeight: index == i
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
          },
        );
      },
    );
  }

  /// ไอคอนแท็บ พร้อมจุดแดงบอกจำนวนข้อความที่ยังไม่อ่านบนแท็บแชท
  Widget _tabIcon(List<(String, String)> tabs, int i, int current,
      int chatIndex, {bool isOwner = false}) {
    final selected = current == i;
    final icons = _tabIcons[tabs[i].$2] ??
        (Icons.circle_outlined, Icons.circle);
    final icon = Icon(
      selected ? icons.$2 : icons.$1,
      size: 24,
      color: selected ? AppColors.teal : AppColors.textMuted,
    );

    // แท็บแดชบอร์ดของผู้ดูแลชุมชน แจ้งจำนวนการจองที่ยังไม่ได้ตอบรับ
    if (isOwner && i == 0) {
      return AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final waiting = appState.pendingBookingCount;
          return waiting == 0 ? icon : _withBadge(icon, waiting);
        },
      );
    }

    if (i != chatIndex) return icon;

    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        // ผู้ดูแลนับทุกห้องสนทนาในชุมชนของตัวเอง
        // นักท่องเที่ยวนับห้องของตัวเองในทุกชุมชน
        final unread = appState.userRole == 'ผู้นำชุมชน'
            ? appState.guestThreads
                .fold<int>(0, (s, t) => s + appState.unreadOf(t.key))
            : appState.communities.fold<int>(
                0, (s, c) => s + appState.unreadOf(appState.myChatKey(c.id)));
        return unread == 0 ? icon : _withBadge(icon, unread);
      },
    );
  }

  /// จุดแดงพร้อมตัวเลขมุมขวาบนของไอคอนแท็บ
  Widget _withBadge(Widget icon, int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -6,
          top: -3,
          child: Container(
            width: 14,
            height: 14,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.coral,
              shape: BoxShape.circle,
            ),
            child: Text('$count',
                style: const TextStyle(fontSize: 9, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}