import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/mock_data.dart';

/// ชั้นเชื่อมต่อ Supabase ทุกคำสั่งที่คุยกับฐานข้อมูลอยู่ในไฟล์นี้ไฟล์เดียว
/// หน้าจอไม่ต้องรู้จัก Supabase เลย คุยผ่าน AppState อย่างเดียว
class SupabaseService {
  // ---------------------------------------------------------------
  // ค่าตั้งต้นของโปรเจกต์ ดูได้จาก Supabase → Project Settings → API
  // anon key ปลอดภัยที่จะฝังในแอป เพราะ RLS เป็นตัวคุมสิทธิ์จริง
  // ---------------------------------------------------------------
  static const url = 'https://rzkybwmkowzxhfcznzvr.supabase.co';
  static const anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJ6a3lid21rb3d6eGhmY3puenZyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODg4NzAzNDAsImV4cCI6MjEwNDQ0NjM0MH0.N2tPexaF7ttJhzeO1cyhApxWe-tiYSMvTEK3EjJ5eXM';

  static SupabaseClient get client => Supabase.instance.client;

  /// เรียกครั้งเดียวตอนเปิดแอป ก่อน runApp
  static Future<void> init() async {
    await Supabase.initialize(url: url, anonKey: anonKey);
  }

  static User? get currentUser => client.auth.currentUser;
  static bool get isLoggedIn => currentUser != null;

  // =================================================================
  // ผู้ใช้และการยืนยันตัวตน
  // =================================================================

  /// สมัครสมาชิก ข้อมูลเพิ่มเติมส่งไปกับ metadata
  /// ตัว trigger ฝั่งฐานข้อมูลจะสร้างแถวใน profiles ให้เอง
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? nationality,
    String? phone,
    String? communityId,
  }) {
    return client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        if (nationality != null) 'nationality': nationality,
        if (phone != null) 'phone': phone,
        if (communityId != null) 'community_id': communityId,
        // บันทึกความยินยอม PDPA ไว้เป็นหลักฐานตามกฎหมาย
        'pdpa_consent': 'true',
        'pdpa_version': '1',
      },
    );
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() => client.auth.signOut();

  /// ถามเซิร์ฟเวอร์ว่ามีบัญชีนี้ในระบบหรือยัง
  /// ใช้แยกว่า "ยังไม่ได้สมัคร" กับ "รหัสผ่านผิด" ซึ่ง Supabase ตอบข้อความเดียวกัน
  static Future<bool> accountExists(String email) async {
    try {
      final result = await client
          .rpc('account_exists', params: {'p_email': email.trim()});
      return result == true;
    } catch (_) {
      // ถามไม่ได้ก็ถือว่าไม่รู้ ให้ฝั่งแอปแสดงข้อความกลาง ๆ แทน
      return true;
    }
  }

  /// ดึงโปรไฟล์ของผู้ใช้ที่ล็อกอินอยู่
  ///
  /// ถ้ายังไม่มีแถวใน profiles จะสร้างให้อัตโนมัติจากข้อมูลตอนสมัคร
  /// กรณีนี้เกิดได้ถ้าบัญชีถูกสมัครไว้ก่อนที่ trigger จะถูกสร้าง
  static Future<Map<String, dynamic>?> fetchMyProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final existing = await client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (existing != null) return existing;

    final meta = user.userMetadata ?? {};
    final fallbackName = (meta['full_name'] as String?) ??
        (user.email?.split('@').first ?? 'ผู้ใช้');

    try {
      return await client
          .from('profiles')
          .insert({
            'id': user.id,
            'full_name': fallbackName,
            'role': (meta['role'] as String?) ?? 'นักท่องเที่ยว',
            'nationality': meta['nationality'],
            'phone': meta['phone'],
          })
          .select()
          .single();
    } catch (_) {
      return null;
    }
  }

  static Future<void> updateMyProfile({
    String? fullName,
    String? language,
    bool? notificationsOn,
  }) async {
    final user = currentUser;
    if (user == null) return;
    await client.from('profiles').update({
      if (fullName != null) 'full_name': fullName,
      if (language != null) 'language': language,
      if (notificationsOn != null) 'notifications_on': notificationsOn,
    }).eq('id', user.id);
  }

  // =================================================================
  // ชุมชนและกิจกรรม
  // =================================================================

  /// ดึงชุมชนทั้งหมดพร้อมกิจกรรมในชุมชนนั้นในคำสั่งเดียว
  static Future<List<Community>> fetchCommunities() async {
    final rows = await client
        .from('communities')
        .select('*, activities(*)')
        .order('created_at');

    return [
      for (var i = 0; i < rows.length; i++) _communityFrom(rows[i], i),
    ];
  }

  static Community _communityFrom(Map<String, dynamic> row, int index) {
    final coverIndex = (row['cover_index'] as int?) ?? index;
    final activities = (row['activities'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['is_active'] != false)
        .map(_activityFrom)
        .toList();

    return Community(
      id: row['id'] as String,
      nameTh: row['name_th'] as String,
      nameEn: (row['name_en'] as String?) ?? row['name_th'] as String,
      district: row['district'] as String,
      description: (row['description'] as String?) ?? '',
      rating: 0, // คะแนนจริงคำนวณจากรีวิวที่โหลดมา
      cover: kCoverGradients[coverIndex % kCoverGradients.length],
      themes: ((row['themes'] as List?) ?? []).cast<String>(),
      activities: activities,
      lat: (row['lat'] as num).toDouble(),
      lng: (row['lng'] as num).toDouble(),
      imageUrl: (row['cover_url'] as String?) ?? '',
      status: (row['status'] as String?) ?? 'approved',
      rejectReason: (row['reject_reason'] as String?) ?? '',
      nameZh: (row['name_zh'] as String?) ?? '',
      descriptionEn: (row['description_en'] as String?) ?? '',
      descriptionZh: (row['description_zh'] as String?) ?? '',
    );
  }

  static Activity _activityFrom(Map<String, dynamic> row) => Activity(
        id: row['id'] as String,
        name: row['name'] as String,
        category: row['category'] as String,
        note: (row['note'] as String?) ?? '',
        icon: (row['icon'] as String?) ?? '📍',
        price: (row['price'] as num?)?.toInt() ?? 0,
        imageUrl: (row['image_url'] as String?) ?? '',
        status: (row['status'] as String?) ?? 'approved',
        rejectReason: (row['reject_reason'] as String?) ?? '',
        nameEn: (row['name_en'] as String?) ?? '',
        nameZh: (row['name_zh'] as String?) ?? '',
        noteEn: (row['note_en'] as String?) ?? '',
        noteZh: (row['note_zh'] as String?) ?? '',
      );

  /// สร้างชุมชนใหม่ คืนแถวที่ฐานข้อมูลสร้างให้ (มี id จริง)
  static Future<Community> insertCommunity({
    required String nameTh,
    required String nameEn,
    required String district,
    required String description,
    required List<String> themes,
    required double lat,
    required double lng,
    required int coverIndex,
    String imageUrl = '',
  }) async {
    final row = await client
        .from('communities')
        .insert({
          'owner_id': currentUser?.id,
          'name_th': nameTh,
          'name_en': nameEn,
          'district': district,
          'description': description,
          'themes': themes,
          'lat': lat,
          'lng': lng,
          'cover_index': coverIndex,
          if (imageUrl.isNotEmpty) 'cover_url': imageUrl,
        })
        .select('*, activities(*)')
        .single();
    return _communityFrom(row, coverIndex);
  }

  static Future<Activity> insertActivity({
    required String communityId,
    required String name,
    required String category,
    required String note,
    required String icon,
    required int price,
    String imageUrl = '',
  }) async {
    final row = await client
        .from('activities')
        .insert({
          'community_id': communityId,
          'name': name,
          'category': category,
          'note': note,
          'icon': icon,
          'price': price,
          if (imageUrl.isNotEmpty) 'image_url': imageUrl,
        })
        .select()
        .single();
    return _activityFrom(row);
  }

  static Future<void> deleteActivity(String activityId) =>
      client.from('activities').delete().eq('id', activityId);

  /// ชุมชนที่ยังไม่มีผู้ดูแล ใช้ให้เลือกตอนสมัครสมาชิก
  /// คืนคู่ของ (id, ชื่อชุมชน + อำเภอ)
  static Future<List<(String, String)>> fetchUnclaimedCommunities() async {
    final rows = await client
        .from('communities')
        .select('id, name_th, district')
        .filter('owner_id', 'is', null)
        .order('name_th');

    return rows
        .map((r) => (
              r['id'] as String,
              '${r['name_th']} · ${r['district']}',
            ))
        .toList();
  }

  /// ผูกชุมชนที่เลือกไว้ตอนสมัครเข้ากับบัญชีที่เพิ่งล็อกอิน
  /// ฝั่งฐานข้อมูลจะปฏิเสธถ้าชุมชนมีเจ้าของแล้ว หรือบัญชีนี้ดูแลชุมชนอื่นอยู่
  static Future<bool> claimCommunity(String communityId) async {
    try {
      final result = await client
          .rpc('claim_community', params: {'p_community_id': communityId});
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// รหัสชุมชนที่ผู้ใช้คนนี้เป็นเจ้าของ
  static Future<List<String>> fetchMyCommunityIds() async {
    final user = currentUser;
    if (user == null) return [];
    final rows =
        await client.from('communities').select('id').eq('owner_id', user.id);
    return rows.map((r) => r['id'] as String).toList();
  }

  static Future<void> updateCommunityCover(String communityId, String url) =>
      client
          .from('communities')
          .update({'cover_url': url}).eq('id', communityId);

  static Future<void> updateActivityImage(String activityId, String url) =>
      client.from('activities').update({'image_url': url}).eq('id', activityId);

  // =================================================================
  // อัปโหลดรูปเข้า Storage
  // =================================================================

  /// อัปโหลดรูปเข้าถัง images แล้วคืนลิงก์สาธารณะสำหรับเก็บลงฐานข้อมูล
  /// [folder] ใช้แยกประเภท เช่น communities หรือ activities
  static Future<String> uploadImage({
    required Uint8List bytes,
    required String folder,
    required String fileName,
  }) async {
    final ext = fileName.contains('.') ? fileName.split('.').last : 'jpg';
    final path =
        '$folder/${DateTime.now().millisecondsSinceEpoch}.${ext.toLowerCase()}';

    await client.storage.from('images').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: 'image/${ext == 'png' ? 'png' : 'jpeg'}',
            upsert: true,
          ),
        );

    return client.storage.from('images').getPublicUrl(path);
  }

  // =================================================================
  // ผู้ดูแลระบบ
  // =================================================================

  /// รายการที่รออนุมัติทั้งชุมชนและกิจกรรม เรียงจากเก่าไปใหม่
  static Future<List<PendingItem>> fetchPending() async {
    final communities = await client
        .from('communities')
        .select('id, name_th, district, cover_url, created_at, '
            'profiles!communities_owner_id_fkey(full_name)')
        .eq('status', 'pending')
        .order('created_at');

    final activities = await client
        .from('activities')
        .select('id, name, category, note, icon, image_url, price, created_at, '
            'communities(name_th, profiles!communities_owner_id_fkey(full_name))')
        .eq('status', 'pending')
        .order('created_at');

    final items = <PendingItem>[
      for (final row in communities)
        PendingItem(
          type: 'community',
          id: row['id'] as String,
          title: row['name_th'] as String,
          subtitle: (row['district'] as String?) ?? '',
          icon: '🏘️',
          imageUrl: (row['cover_url'] as String?) ?? '',
          ownerName: ((row['profiles'] as Map<String, dynamic>?)?['full_name']
                  as String?) ??
              '',
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
      for (final row in activities)
        PendingItem(
          type: 'activity',
          id: row['id'] as String,
          title: row['name'] as String,
          subtitle: _activitySubtitle(row),
          icon: (row['icon'] as String?) ?? '📍',
          imageUrl: (row['image_url'] as String?) ?? '',
          ownerName: _activityOwner(row),
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
    ];

    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  static String _activitySubtitle(Map<String, dynamic> row) {
    final community = row['communities'] as Map<String, dynamic>?;
    final price = (row['price'] as num?)?.toInt() ?? 0;
    final parts = [
      if (community != null) community['name_th'] as String,
      row['category'] as String,
      price == 0 ? 'ฟรี' : '฿$price',
    ];
    return parts.join(' · ');
  }

  static String _activityOwner(Map<String, dynamic> row) {
    final community = row['communities'] as Map<String, dynamic>?;
    final profile = community?['profiles'] as Map<String, dynamic>?;
    return (profile?['full_name'] as String?) ?? '';
  }

  /// อนุมัติหรือปฏิเสธรายการ ฐานข้อมูลจะตรวจสิทธิ์ให้เองอีกชั้น
  static Future<bool> moderate({
    required String type,
    required String id,
    required String status,
    String? reason,
  }) async {
    try {
      final result = await client.rpc('moderate_content', params: {
        'p_type': type,
        'p_id': id,
        'p_status': status,
        'p_reason': reason,
      });
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// รายชื่อผู้ใช้ทั้งหมดพร้อมสรุปกิจกรรม สำหรับหน้าจัดการผู้ใช้
  /// ฐานข้อมูลจะคืนรายการเปล่าถ้าคนเรียกไม่ใช่ผู้ดูแลระบบ
  static Future<List<Map<String, dynamic>>> fetchAllProfiles() async {
    try {
      final rows = await client.rpc('admin_user_summary');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (_) {
      // เผื่อยังไม่ได้รันไฟล์ SQL ล่าสุด ให้ดึงแบบพื้นฐานแทน
      final rows = await client
          .from('profiles')
          .select('id, full_name, role, phone, nationality, created_at')
          .order('created_at');
      return rows.cast<Map<String, dynamic>>();
    }
  }

  /// เปลี่ยนบทบาทของผู้ใช้
  static Future<bool> setUserRole(String userId, String role) async {
    try {
      final result = await client
          .rpc('admin_set_role', params: {'p_user': userId, 'p_role': role});
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// ชื่อเดียวกับ fetchAllProfiles ใช้ในหน้าจัดการผู้ใช้
  static Future<List<Map<String, dynamic>>> fetchUserSummary() =>
      fetchAllProfiles();

  /// ห้องสนทนาทั้งหมดที่ผู้ใช้คนนี้มีสิทธิ์เห็น
  /// ผู้ดูแลระบบเห็นทุกห้องของทุกชุมชนและทุกนักท่องเที่ยว
  static Future<List<AdminThread>> fetchAllChatThreads() async {
    final rows = await client
        .from('chat_threads')
        .select()
        .order('last_at', ascending: false);

    return rows
        .map((row) => AdminThread(
              communityId: row['community_id'] as String,
              guestId: row['guest_id'] as String,
              communityName: (row['community_name'] as String?) ?? '',
              communityCover: (row['community_cover'] as String?) ?? '',
              guestName: (row['guest_name'] as String?) ?? 'นักท่องเที่ยว',
              messageCount: (row['message_count'] as num?)?.toInt() ?? 0,
              lastMessage: (row['last_message'] as String?) ?? '',
              lastAt: DateTime.parse(row['last_at'] as String).toLocal(),
            ))
        .toList();
  }

  /// ข้อความทั้งหมดในห้องหนึ่ง ใช้ในหน้าอ่านย้อนหลังของผู้ดูแลระบบ
  static Future<List<ChatMessage>> fetchThreadMessages({
    required String communityId,
    required String guestId,
  }) async {
    final rows = await client
        .from('messages')
        .select('*, profiles!messages_sender_id_fkey(full_name)')
        .eq('community_id', communityId)
        .eq('guest_id', guestId)
        .order('created_at');

    final myId = currentUser?.id;
    final list = rows.map((row) => _messageFrom(row, myId)).toList();
    // เรียงจากเก่าไปใหม่เสมอ ไม่พึ่งลำดับที่เซิร์ฟเวอร์ส่งกลับมา
    list.sort((a, b) => a.sentAt.compareTo(b.sentAt));
    return list;
  }

  /// แผนทริปและการจองทั้งหมดของผู้ใช้คนหนึ่ง
  static Future<List<Map<String, dynamic>>> fetchUserBookings(
      String userId) async {
    final rows = await client
        .from('trip_plans')
        .select('id, title, status, created_at, '
            'communities(name_th), '
            'trip_items(booking_date, time_slot, people, price_at_booking, '
            'activities(name, icon))')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.cast<Map<String, dynamic>>();
  }

  /// รีวิวทั้งหมดที่ผู้ใช้คนนี้เขียน
  static Future<List<Map<String, dynamic>>> fetchUserReviews(
      String userId) async {
    final rows = await client
        .from('reviews')
        .select('rating, comment, created_at, '
            'communities(name_th), activities(name)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.cast<Map<String, dynamic>>();
  }

  // =================================================================
  // แผนทริปและการจอง
  // =================================================================

  static Future<List<TripPlan>> fetchMyPlans(
      Map<String, Activity> activityIndex) async {
    final user = currentUser;
    if (user == null) return [];

    final rows = await client
        .from('trip_plans')
        .select('*, trip_items(*, activities(*))')
        .eq('user_id', user.id)
        .order('created_at');

    return rows.map((row) {
      final plan = TripPlan(
        id: row['id'] as String,
        communityId: row['community_id'] as String,
        title: row['title'] as String,
      )..status = row['status'] as String;

      for (final item in (row['trip_items'] as List? ?? [])
          .cast<Map<String, dynamic>>()) {
        final activityRow = item['activities'] as Map<String, dynamic>?;
        if (activityRow == null) continue;

        final date = DateTime.parse(item['booking_date'] as String);
        final parts = (item['time_slot'] as String).split(':');

        plan.items.add(TripItem(
          activity: _activityFrom(activityRow),
          communityId: row['community_id'] as String,
          people: (item['people'] as num).toInt(),
          date: date,
          time: TimeOfDay(
              hour: int.parse(parts[0]), minute: int.parse(parts[1])),
          note: (item['note'] as String?) ?? '',
        ));
      }
      return plan;
    }).toList();
  }

  /// หาแผนของชุมชนนี้ ถ้ายังไม่มีให้สร้างใหม่ คืน id ของแผน
  static Future<String> upsertPlan({
    required String communityId,
    required String title,
  }) async {
    final user = currentUser!;
    final existing = await client
        .from('trip_plans')
        .select('id')
        .eq('user_id', user.id)
        .eq('community_id', communityId)
        .maybeSingle();

    if (existing != null) {
      await client
          .from('trip_plans')
          .update({'title': title, 'status': 'กำลังวางแผน'}).eq(
              'id', existing['id'] as String);
      return existing['id'] as String;
    }

    final row = await client
        .from('trip_plans')
        .insert({
          'user_id': user.id,
          'community_id': communityId,
          'title': title,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  static Future<void> insertTripItem({
    required String planId,
    required String activityId,
    required DateTime date,
    required TimeOfDay time,
    required int people,
    required String note,
    required int price,
  }) async {
    await client.from('trip_items').insert({
      'plan_id': planId,
      'activity_id': activityId,
      'booking_date':
          '${date.year}-${_two(date.month)}-${_two(date.day)}',
      'time_slot': '${_two(time.hour)}:${_two(time.minute)}:00',
      'people': people,
      'note': note,
      'price_at_booking': price,
    });
  }

  static Future<void> updatePlanStatus(String planId, String status) =>
      client.from('trip_plans').update({'status': status}).eq('id', planId);

  static Future<void> deletePlan(String planId) =>
      client.from('trip_plans').delete().eq('id', planId);

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// ดึงการจองที่นักท่องเที่ยวทำเข้ามาในชุมชนที่ผู้ใช้คนนี้ดูแล
  /// ใช้ในแดชบอร์ดฝั่งผู้ดูแลชุมชน
  static Future<List<IncomingBooking>> fetchIncomingBookings() async {
    final user = currentUser;
    if (user == null) return [];

    // รหัสชุมชนที่เราดูแล
    final mine =
        await client.from('communities').select('id, name_th').eq('owner_id', user.id);
    if (mine.isEmpty) return [];

    final ids = mine.map((c) => c['id'] as String).toList();
    final names = {
      for (final c in mine) c['id'] as String: c['name_th'] as String
    };

    // ดึงแผนทริปของชุมชนเหล่านั้น พร้อมรายการที่จองไว้ข้างใน
    final rows = await client
        .from('trip_plans')
        .select('id, status, community_id, '
            'profiles(full_name, phone), '
            'trip_items(booking_date, time_slot, people, note, '
            'price_at_booking, activities(name, icon))')
        .inFilter('community_id', ids)
        .order('created_at', ascending: false);

    final bookings = <IncomingBooking>[];

    for (final plan in rows) {
      final communityId = plan['community_id'] as String;
      final profile = plan['profiles'] as Map<String, dynamic>?;
      final items =
          (plan['trip_items'] as List? ?? []).cast<Map<String, dynamic>>();

      for (final item in items) {
        final activity = item['activities'] as Map<String, dynamic>?;
        final parts = ((item['time_slot'] as String?) ?? '00:00:00').split(':');
        final people = (item['people'] as num?)?.toInt() ?? 1;

        bookings.add(IncomingBooking(
          planId: plan['id'] as String,
          activityName: (activity?['name'] as String?) ?? 'กิจกรรม',
          activityIcon: (activity?['icon'] as String?) ?? '📍',
          communityName: names[communityId] ?? '',
          guestName: (profile?['full_name'] as String?) ?? 'นักท่องเที่ยว',
          guestPhone: (profile?['phone'] as String?) ?? '',
          date: DateTime.parse(item['booking_date'] as String),
          time: TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 0,
            minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
          ),
          people: people,
          total: ((item['price_at_booking'] as num?)?.toInt() ?? 0) * people,
          status: (plan['status'] as String?) ?? 'กำลังวางแผน',
          note: (item['note'] as String?) ?? '',
        ));
      }
    }

    bookings.sort((a, b) => a.date.compareTo(b.date));
    return bookings;
  }

  /// นักท่องเที่ยวยกเลิกการจองของตัวเอง
  static Future<bool> cancelMyBooking(String planId) async {
    try {
      final result =
          await client.rpc('cancel_my_booking', params: {'p_plan': planId});
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// ลบบัญชีถาวร ข้อมูลที่ผูกอยู่จะถูกลบตามไปด้วย
  static Future<bool> deleteMyAccount() async {
    try {
      final result = await client.rpc('delete_my_account');
      if (result == true) await signOut();
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// แก้ไขข้อมูลชุมชน ใช้ฝั่งผู้ดูแลชุมชน
  static Future<void> updateCommunity({
    required String id,
    String? nameTh,
    String? nameEn,
    String? district,
    String? description,
    List<String>? themes,
    double? lat,
    double? lng,
  }) async {
    await client.from('communities').update({
      if (nameTh != null) 'name_th': nameTh,
      if (nameEn != null) 'name_en': nameEn,
      if (district != null) 'district': district,
      if (description != null) 'description': description,
      if (themes != null) 'themes': themes,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    }).eq('id', id);
  }

  /// ชุมชนตอบรับหรือยกเลิกการจอง
  static Future<bool> respondToBooking(String planId, String status) async {
    try {
      final result = await client.rpc('respond_to_booking',
          params: {'p_plan': planId, 'p_status': status});
      return result == true;
    } catch (_) {
      return false;
    }
  }

  // =================================================================
  // รีวิว
  // =================================================================

  static Future<Map<String, List<Review>>> fetchReviews() async {
    final rows = await client
        .from('reviews')
        .select('*, activities(name), profiles(full_name)')
        .order('created_at', ascending: false);

    final result = <String, List<Review>>{};
    for (final row in rows) {
      final communityId = row['community_id'] as String;
      final activity = row['activities'] as Map<String, dynamic>?;
      final profile = row['profiles'] as Map<String, dynamic>?;

      result.putIfAbsent(communityId, () => []).add(Review(
            author: (profile?['full_name'] as String?) ?? 'ผู้ใช้',
            activityName: (activity?['name'] as String?) ?? 'กิจกรรม',
            comment: (row['comment'] as String?) ?? '',
            rating: (row['rating'] as num).toDouble(),
            date: formatThaiDateShort(
                DateTime.parse(row['created_at'] as String)),
          ));
    }
    return result;
  }

  static Future<void> insertReview({
    required String communityId,
    String? activityId,
    required double rating,
    required String comment,
  }) async {
    await client.from('reviews').insert({
      'user_id': currentUser!.id,
      'community_id': communityId,
      if (activityId != null) 'activity_id': activityId,
      'rating': rating,
      'comment': comment,
    });
  }

  // =================================================================
  // แชท
  // =================================================================

  /// ดึงข้อความทั้งหมดที่ผู้ใช้คนนี้มีสิทธิ์เห็น แล้วจัดกลุ่มเป็นห้องสนทนา
  /// คีย์ของแต่ละห้องคือ "รหัสชุมชน|รหัสนักท่องเที่ยว"
  static Future<Map<String, List<ChatMessage>>> fetchMessages() async {
    final rows = await client
        .from('messages')
        .select('*, profiles!messages_sender_id_fkey(full_name)')
        .order('created_at');

    final myId = currentUser?.id;
    final result = <String, List<ChatMessage>>{};

    for (final row in rows) {
      final guestId = row['guest_id'] as String?;
      if (guestId == null) continue;
      final key = '${row['community_id']}|$guestId';
      result.putIfAbsent(key, () => []).add(_messageFrom(row, myId));
    }

    // เรียงจากเก่าไปใหม่ในทุกห้อง ให้ข้อความล่าสุดอยู่ล่างสุดเสมอ
    for (final list in result.values) {
      list.sort((a, b) => a.sentAt.compareTo(b.sentAt));
    }
    return result;
  }

  /// รายชื่อห้องสนทนาในชุมชนที่ผู้ใช้คนนี้ดูแล ใช้ในแท็บแชทฝั่งผู้ดูแล
  static Future<List<GuestThread>> fetchGuestThreads() async {
    final user = currentUser;
    if (user == null) return [];

    final mine =
        await client.from('communities').select('id').eq('owner_id', user.id);
    if (mine.isEmpty) return [];
    final communityIds = mine.map((c) => c['id'] as String).toList();

    final rows = await client
        .from('messages')
        .select('community_id, guest_id, body, created_at, '
            'profiles!messages_guest_id_fkey(full_name)')
        .inFilter('community_id', communityIds)
        .not('guest_id', 'is', null)
        .order('created_at');

    // รวมข้อความเป็นห้อง เก็บเฉพาะข้อความล่าสุดของแต่ละห้อง
    final threads = <String, GuestThread>{};
    for (final row in rows) {
      final communityId = row['community_id'] as String;
      final guestId = row['guest_id'] as String;
      final profile = row['profiles'] as Map<String, dynamic>?;
      final at = DateTime.parse(row['created_at'] as String).toLocal();

      threads['$communityId|$guestId'] = GuestThread(
        communityId: communityId,
        guestId: guestId,
        guestName: (profile?['full_name'] as String?) ?? 'นักท่องเที่ยว',
        lastMessage: row['body'] as String,
        lastAt: at,
      );
    }

    final list = threads.values.toList()
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
    return list;
  }

  static ChatMessage _messageFrom(Map<String, dynamic> row, String? myId) {
    final profile = row['profiles'] as Map<String, dynamic>?;
    final createdAt = DateTime.parse(row['created_at'] as String).toLocal();
    final isMe = row['sender_id'] == myId && myId != null;

    return ChatMessage(
      author: isMe ? 'ฉัน' : (profile?['full_name'] as String?) ?? 'ทีมงานชุมชน',
      text: row['body'] as String,
      time: '${_two(createdAt.hour)}:${_two(createdAt.minute)}',
      isMe: isMe,
      sentAt: createdAt,
    );
  }

  static Future<void> insertMessage({
    required String communityId,
    required String guestId,
    required String body,
    bool isSystem = false,
  }) async {
    await client.from('messages').insert({
      'community_id': communityId,
      'sender_id': currentUser?.id,
      'guest_id': guestId,
      'body': body,
      'is_system': isSystem,
    });
  }

  /// จำนวนข้อความที่ยังไม่ได้อ่านของแต่ละห้อง
  /// ฐานข้อมูลคำนวณจากเวลาที่เปิดอ่านล่าสุด จึงจำได้แม้ปิดแอปไปแล้ว
  static Future<Map<String, int>> fetchUnreadCounts() async {
    try {
      final rows = await client.from('my_unread_counts').select();
      return {
        for (final row in rows)
          '${row['community_id']}|${row['guest_id']}':
              (row['unread_count'] as num).toInt(),
      };
    } catch (_) {
      // ยังไม่ได้รันไฟล์ SQL ล่าสุด ให้ถือว่าอ่านครบ
      return {};
    }
  }

  /// บันทึกว่าเปิดอ่านห้องนี้แล้ว
  static Future<void> markThreadRead({
    required String communityId,
    required String guestId,
  }) async {
    try {
      await client.rpc('mark_thread_read',
          params: {'p_community': communityId, 'p_guest': guestId});
    } catch (_) {
      // บันทึกไม่ได้ก็ไม่กระทบการใช้งาน
    }
  }

  /// ฟังข้อความใหม่แบบเรียลไทม์ ข้อความจากคนอื่นจะเด้งขึ้นเองไม่ต้องรีเฟรช
  static RealtimeChannel subscribeToMessages(
      void Function(String threadKey, ChatMessage message) onMessage) {
    final myId = currentUser?.id;
    return client
        .channel('public:messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final row = payload.newRecord;
            final guestId = row['guest_id'] as String?;
            if (guestId == null) return;
            onMessage('${row['community_id']}|$guestId',
                _messageFrom(row, myId));
          },
        )
        .subscribe();
  }
}