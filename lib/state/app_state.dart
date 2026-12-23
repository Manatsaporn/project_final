import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/mock_data.dart';
import '../services/app_language.dart';
import '../services/supabase_service.dart';

/// ศูนย์กลางข้อมูลของแอป ทุกหน้าอ่านและเขียนผ่านตัวนี้
/// ทำให้การจอง แผนทริป แชท และรีวิว เชื่อมถึงกันจริง
class AppState extends ChangeNotifier {
  // ---------- ผู้ใช้ ----------
  String userName = '';
  String userEmail = '';
  String userRole = 'นักท่องเที่ยว';
  String language = 'TH';
  bool notificationsOn = true;

  /// true เมื่อโหลดข้อมูลจากเซิร์ฟเวอร์สำเร็จ
  /// ถ้าต่อเน็ตไม่ได้จะเป็น false แล้วใช้ข้อมูลตัวอย่างแทน แอปจึงยังเดโมได้เสมอ
  bool online = false;
  bool loading = false;
  String? loadError;

  // ---------- เข้าสู่ระบบ / สมัครสมาชิก ----------

  /// สมัครสมาชิก คืน null ถ้าสำเร็จ หรือข้อความบอกสาเหตุถ้าไม่สำเร็จ
  Future<String?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? nationality,
    String? phone,
    String? communityId,
  }) async {
    try {
      await SupabaseService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        nationality: nationality,
        phone: phone,
        communityId: communityId,
      );
      return null;
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('already')) {
        return tr('reg.errTaken');
      }
      return e.message;
    } catch (e) {
      return tr('common.networkError');
    }
  }

  /// รหัสบอกสาเหตุที่เข้าสู่ระบบไม่สำเร็จ ใช้ให้หน้าจอเลือกแสดงผลต่างกัน
  static const noAccount = 'NO_ACCOUNT';
  static const wrongPassword = 'WRONG_PASSWORD';

  /// เข้าสู่ระบบ คืน null ถ้าสำเร็จ หรือข้อความบอกสาเหตุถ้าไม่สำเร็จ
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await SupabaseService.signIn(email: email, password: password);
      await loadEverything();
      goToTab(0);
      return null;
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid login')) {
        // แยกให้ชัดว่าเป็นเพราะยังไม่สมัคร หรือกรอกรหัสผ่านผิด
        final exists = await SupabaseService.accountExists(email);
        return exists ? wrongPassword : noAccount;
      }
      if (msg.contains('not confirmed')) {
        return tr('login.confirmEmail');
      }
      return e.message;
    } catch (e) {
      return tr('common.networkError');
    }
  }

  // ---------- โหลดข้อมูลทั้งหมดจากเซิร์ฟเวอร์ ----------

  /// เรียกหลังเข้าสู่ระบบสำเร็จ ดึงชุมชน กิจกรรม แผนทริป รีวิว และแชท
  Future<void> loadEverything() async {
    loading = true;
    loadError = null;
    notifyListeners();

    try {
      userEmail = SupabaseService.currentUser?.email ?? '';

      final profile = await SupabaseService.fetchMyProfile();
      if (profile != null) {
        userName = (profile['full_name'] as String?) ?? '';
        userRole = (profile['role'] as String?) ?? 'นักท่องเที่ยว';
        language = (profile['language'] as String?) ?? 'TH';
        notificationsOn = (profile['notifications_on'] as bool?) ?? true;
      }

      // กันกรณีชื่อว่าง ให้ใช้ส่วนหน้าของอีเมลแทน จะได้ไม่โชว์ช่องว่าง
      if (userName.trim().isEmpty) {
        userName = userEmail.contains('@')
            ? userEmail.split('@').first
            : 'ผู้ใช้';
      }

      final serverCommunities = await SupabaseService.fetchCommunities();
      if (serverCommunities.isNotEmpty) {
        communities
          ..clear()
          ..addAll(serverCommunities);
      }

      myCommunityIds
        ..clear()
        ..addAll(await SupabaseService.fetchMyCommunityIds());

      // ผู้ดูแลที่เลือกชุมชนไว้ตอนสมัคร แต่ยังไม่ได้ผูก ให้ผูกให้ตอนล็อกอินครั้งแรก
      if (userRole == 'ผู้นำชุมชน' && myCommunityIds.isEmpty) {
        final pending =
            SupabaseService.currentUser?.userMetadata?['community_id'];
        if (pending is String && pending.isNotEmpty) {
          final claimed = await SupabaseService.claimCommunity(pending);
          if (claimed) myCommunityIds.add(pending);
        }
      }

      _reviews
        ..clear()
        ..addAll(await SupabaseService.fetchReviews());

      _chats
        ..clear()
        ..addAll(await SupabaseService.fetchMessages());

      // จำนวนข้อความที่ยังไม่ได้อ่าน ฐานข้อมูลเป็นคนนับจากเวลาที่เปิดอ่านล่าสุด
      // จึงจำได้ว่าห้องไหนอ่านไปแล้ว แม้ปิดแอปแล้วเปิดใหม่
      _unread.clear();
      _applyUnreadCounts(await SupabaseService.fetchUnreadCounts());

      plans
        ..clear()
        ..addAll(await SupabaseService.fetchMyPlans({}));

      _listenToMessages();
      online = true;
      await loadGuestThreads();
      await loadIncomingBookings();
    } catch (e) {
      // ต่อเซิร์ฟเวอร์ไม่ได้ ใช้ข้อมูลตัวอย่างต่อไปเพื่อให้เดโมได้
      online = false;
      loadError = 'ใช้ข้อมูลตัวอย่างชั่วคราว (เชื่อมต่อเซิร์ฟเวอร์ไม่ได้)';
    }

    loading = false;
    notifyListeners();
  }

  RealtimeChannel? _messageChannel;

  void _listenToMessages() {
    _messageChannel?.unsubscribe();
    _messageChannel = SupabaseService.subscribeToMessages((key, message) {
      final list = _chats.putIfAbsent(key, () => []);
      // กันข้อความซ้ำ เพราะฝั่งเราก็เพิ่มเข้า list ตอนกดส่งแล้ว
      if (list.isNotEmpty &&
          list.last.text == message.text &&
          list.last.isMe == message.isMe) {
        return;
      }
      list.add(message);
      if (!message.isMe) {
        _unread[key] = (_unread[key] ?? 0) + 1;
        loadGuestThreads();
      }
      notifyListeners();
    });
  }

  void updateProfile({String? name, String? email}) {
    if (name != null && name.trim().isNotEmpty) userName = name.trim();
    if (email != null && email.trim().isNotEmpty) userEmail = email.trim();
    notifyListeners();
    if (online) SupabaseService.updateMyProfile(fullName: userName);
  }

  void setLanguage(String value) {
    language = value;
    notifyListeners();
    if (online) SupabaseService.updateMyProfile(language: value);
  }

  void toggleNotifications(bool value) {
    notificationsOn = value;
    notifyListeners();
    if (online) SupabaseService.updateMyProfile(notificationsOn: value);
  }

  void logout() {
    _messageChannel?.unsubscribe();
    _messageChannel = null;
    if (online) SupabaseService.signOut();
    online = false;
    userName = '';
    userEmail = '';
    userRole = 'นักท่องเที่ยว';
    communities
      ..clear()
      ..addAll(kCommunities);
    plans.clear();
    myCommunityIds.clear();
    guestThreads.clear();
    incomingBookings.clear();
    _chats.clear();
    _unread.clear();
    _lastMarked.clear();
    _reviews
      ..clear()
      ..addAll({for (final e in kSeedReviews.entries) e.key: [...e.value]});
    tabIndex.value = 0;
    notifyListeners();
  }

  // ---------- ชุมชน ----------
  /// รายชื่อชุมชนทั้งหมด เริ่มจากชุมชนตั้งต้น 6 แห่ง
  /// ผู้นำชุมชนเพิ่มชุมชนใหม่เข้ามาได้ตอนใช้งาน
  final List<Community> communities = [...kCommunities];

  /// รหัสชุมชนที่ผู้ใช้คนนี้เป็นผู้ดูแล
  final List<String> myCommunityIds = [];

  Community communityById(String id) =>
      communities.firstWhere((c) => c.id == id, orElse: () => communities.first);

  List<Community> get myCommunities =>
      communities.where((c) => myCommunityIds.contains(c.id)).toList();

  /// หนึ่งบัญชีผู้นำชุมชนดูแลได้หนึ่งชุมชนเท่านั้น
  static const maxCommunitiesPerOwner = 1;

  /// สร้างชุมชนเพิ่มได้อีกไหม
  bool get canAddCommunity => myCommunityIds.length < maxCommunitiesPerOwner;

  /// ชุมชนของฉัน คืน null ถ้ายังไม่ได้สร้าง
  Community? get myCommunity =>
      myCommunities.isEmpty ? null : myCommunities.first;

  /// สร้างชุมชนใหม่ ผู้สร้างจะกลายเป็นผู้ดูแลชุมชนนั้นทันที
  Future<Community> addCommunity({
    required String nameTh,
    required String nameEn,
    required String district,
    required String description,
    required List<String> themes,
    double? lat,
    double? lng,
    String imageUrl = '',
  }) async {
    // หนึ่งบัญชีต่อหนึ่งชุมชน กันไว้อีกชั้นเผื่อมีการเรียกซ้ำ
    if (!canAddCommunity) {
      throw StateError('หนึ่งบัญชีสร้างได้เพียงหนึ่งชุมชน');
    }

    final center = kDistrictCenters[district] ?? kPhuketCenter;
    final coverIndex = communities.length % kCoverGradients.length;
    final safeThemes = themes.isEmpty ? ['ธรรมชาติ'] : themes;

    // บันทึกลงฐานข้อมูลก่อน จะได้ใช้ id จริงจากเซิร์ฟเวอร์
    if (online) {
      final saved = await SupabaseService.insertCommunity(
        nameTh: nameTh,
        nameEn: nameEn.isEmpty ? nameTh : nameEn,
        district: district,
        description: description,
        themes: safeThemes,
        lat: lat ?? center.$1,
        lng: lng ?? center.$2,
        coverIndex: coverIndex,
        imageUrl: imageUrl,
      );
      communities.add(saved);
      myCommunityIds.add(saved.id);
      notifyListeners();
      return saved;
    }

    final id = 'c${DateTime.now().millisecondsSinceEpoch}';
    final community = Community(
      id: id,
      nameTh: nameTh,
      nameEn: nameEn.isEmpty ? nameTh : nameEn,
      district: district,
      description: description,
      rating: 0,
      cover: kCoverGradients[coverIndex],
      themes: safeThemes,
      activities: [],
      lat: lat ?? center.$1,
      lng: lng ?? center.$2,
      imageUrl: imageUrl,
    );
    communities.add(community);
    myCommunityIds.add(id);
    notifyListeners();
    return community;
  }

  /// เพิ่มกิจกรรมเข้าชุมชน
  Future<Activity> addActivity({
    required String communityId,
    required String name,
    required String category,
    required String note,
    required String icon,
    required int price,
    String imageUrl = '',
  }) async {
    final community = communityById(communityId);

    if (online) {
      final saved = await SupabaseService.insertActivity(
        communityId: communityId,
        name: name,
        category: category,
        note: note,
        icon: icon.isEmpty ? '📍' : icon,
        price: price,
        imageUrl: imageUrl,
      );
      community.activities.add(saved);
      notifyListeners();
      return saved;
    }

    final activity = Activity(
      id: 'a${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      category: category,
      note: note,
      icon: icon.isEmpty ? '📍' : icon,
      price: price,
      imageUrl: imageUrl,
    );
    community.activities.add(activity);
    notifyListeners();
    return activity;
  }

  /// เปลี่ยนรูปปกของชุมชน
  Future<void> setCommunityCover(String communityId, String url) async {
    final old = communityById(communityId);
    final index = communities.indexOf(old);
    if (index < 0) return;

    communities[index] = Community(
      id: old.id,
      nameTh: old.nameTh,
      nameEn: old.nameEn,
      district: old.district,
      description: old.description,
      rating: old.rating,
      cover: old.cover,
      themes: old.themes,
      activities: old.activities,
      lat: old.lat,
      lng: old.lng,
      imageUrl: url,
      status: old.status,
      rejectReason: old.rejectReason,
      nameZh: old.nameZh,
      descriptionEn: old.descriptionEn,
      descriptionZh: old.descriptionZh,
    );
    notifyListeners();
    if (online) await SupabaseService.updateCommunityCover(communityId, url);
  }

  /// ลบกิจกรรมออกจากชุมชน
  void removeActivity(String communityId, String activityId) {
    communityById(communityId).activities.removeWhere((a) => a.id == activityId);
    notifyListeners();
    if (online) SupabaseService.deleteActivity(activityId);
  }

  // ---------- แท็บล่าง ----------
  /// ใช้สั่งสลับแท็บจากหน้าอื่น เช่น กด "ดูทั้งหมด" แล้วไปแท็บชุมชน
  final tabIndex = ValueNotifier<int>(0);

  void goToTab(int index) => tabIndex.value = index;

  // ---------- แผนทริป ----------
  final List<TripPlan> plans = [];

  int get grandTotal => plans.fold(0, (s, p) => s + p.total);

  /// เพิ่มรายการที่จองเข้าแผนของชุมชนนั้น ถ้ายังไม่มีแผนจะสร้างใหม่ให้
  /// คืนค่าแผนที่ถูกเพิ่มเข้าไป
  Future<TripPlan> addBooking({
    required Community community,
    required Activity activity,
    required DateTime date,
    required TimeOfDay time,
    required int people,
    String note = '',
  }) async {
    var plan = plans.where((p) => p.communityId == community.id).firstOrNull;

    if (plan == null) {
      plan = TripPlan(
        id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
        communityId: community.id,
        title: 'ทริป${community.nameTh.replaceFirst('ชุมชน', '')}',
      );
      plans.add(plan);
    }

    plan.items.add(TripItem(
      activity: activity,
      communityId: community.id,
      people: people,
      date: date,
      time: time,
      note: note,
    ));

    // เพิ่มรายการใหม่ถือว่ากลับมาเป็นสถานะวางแผน
    plan.status = 'กำลังวางแผน';
    plan.title = 'ทริป${community.nameTh.replaceFirst('ชุมชน', '')} '
        '${plan.dayCount} วัน';

    notifyListeners();

    // บันทึกการจองลงฐานข้อมูล
    if (online) {
      try {
        final planId = await SupabaseService.upsertPlan(
          communityId: community.id,
          title: plan.title,
        );
        await SupabaseService.insertTripItem(
          planId: planId,
          activityId: activity.id,
          date: date,
          time: time,
          people: people,
          note: note,
          price: activity.price,
        );
      } catch (e) {
        // จองไว้ในเครื่องแล้ว แต่บันทึกลงฐานข้อมูลไม่สำเร็จ
        // เก็บสาเหตุไว้ให้หน้าจอแสดง จะได้รู้ว่าข้อมูลไม่ตรงกัน
        bookingError = e is PostgrestException
            ? '${tr('trip.saveFailed')}: ${e.message}'
            : tr('trip.saveFailed');
        notifyListeners();
      }
    }

    return plan;
  }

  void removeItem(TripPlan plan, TripItem item) {
    plan.items.remove(item);
    if (plan.items.isEmpty) plans.remove(plan);
    notifyListeners();
  }

  void confirmPlan(TripPlan plan) {
    plan.status = 'ยืนยันแล้ว';
    notifyListeners();
    if (online) SupabaseService.updatePlanStatus(plan.id, 'ยืนยันแล้ว');
  }

  /// นักท่องเที่ยวยกเลิกการจอง แผนยังอยู่แต่เปลี่ยนสถานะเป็นยกเลิก
  /// ชุมชนจะเห็นว่าถูกยกเลิกด้วย จึงไม่ต้องรอรับจองอีก
  Future<bool> cancelBooking(TripPlan plan) async {
    final previous = plan.status;
    plan.status = 'ยกเลิก';
    notifyListeners();

    if (!online) return true;

    final ok = await SupabaseService.cancelMyBooking(plan.id);
    if (!ok) {
      plan.status = previous;
      notifyListeners();
    }
    return ok;
  }

  /// ลบบัญชีถาวร
  Future<bool> deleteAccount() async {
    if (!online) return false;
    final ok = await SupabaseService.deleteMyAccount();
    if (ok) logout();
    return ok;
  }

  /// แก้ไขข้อมูลชุมชนที่ตัวเองดูแล
  Future<void> updateCommunity({
    required String id,
    required String nameTh,
    required String nameEn,
    required String district,
    required String description,
    required List<String> themes,
    double? lat,
    double? lng,
  }) async {
    final index = communities.indexWhere((c) => c.id == id);
    if (index < 0) return;
    final old = communities[index];

    communities[index] = Community(
      id: old.id,
      nameTh: nameTh,
      nameEn: nameEn.isEmpty ? nameTh : nameEn,
      district: district,
      description: description,
      rating: old.rating,
      cover: old.cover,
      themes: themes.isEmpty ? old.themes : themes,
      activities: old.activities,
      lat: lat ?? old.lat,
      lng: lng ?? old.lng,
      imageUrl: old.imageUrl,
      status: old.status,
      rejectReason: old.rejectReason,
      nameZh: old.nameZh,
      descriptionEn: old.descriptionEn,
      descriptionZh: old.descriptionZh,
    );
    notifyListeners();

    if (online) {
      await SupabaseService.updateCommunity(
        id: id,
        nameTh: nameTh,
        nameEn: nameEn.isEmpty ? nameTh : nameEn,
        district: district,
        description: description,
        themes: themes,
        lat: lat,
        lng: lng,
      );
    }
  }

  void deletePlan(TripPlan plan) {
    plans.remove(plan);
    notifyListeners();
    if (online) SupabaseService.deletePlan(plan.id);
  }

  // ---------- รีวิว ----------
  final Map<String, List<Review>> _reviews = {
    for (final e in kSeedReviews.entries) e.key: [...e.value]
  };

  List<Review> reviewsOf(String communityId) => _reviews[communityId] ?? [];

  /// จำนวนรีวิวของชุมชน ใช้แสดงคู่กับดาว
  int reviewCountOf(String communityId) => reviewsOf(communityId).length;

  /// คะแนนที่จะแสดงบนการ์ด ถ้ายังไม่มีรีวิวจะคืน 0 ให้หน้าจอไปแสดงว่ายังไม่มี
  double displayRating(String communityId) => averageRating(communityId);

  double averageRating(String communityId) {
    final list = reviewsOf(communityId);
    if (list.isEmpty) return 0;
    return list.fold(0.0, (s, r) => s + r.rating) / list.length;
  }

  void addReview(String communityId, Review review, {String? activityId}) {
    _reviews.putIfAbsent(communityId, () => []).insert(0, review);
    notifyListeners();
    if (online) {
      SupabaseService.insertReview(
        communityId: communityId,
        activityId: activityId,
        rating: review.rating,
        comment: review.comment,
      );
    }
  }

  // ---------- แชท ----------
  //
  // หนึ่งห้องสนทนา = ชุมชนหนึ่งแห่ง คู่กับนักท่องเที่ยวหนึ่งคน
  // คีย์ของห้องคือ "รหัสชุมชน|รหัสนักท่องเที่ยว"
  // นักท่องเที่ยวเห็นห้องของตัวเองในแต่ละชุมชน
  // ผู้ดูแลเห็นทุกห้องของชุมชนที่ดูแล แยกเป็นรายคน

  final Map<String, List<ChatMessage>> _chats = {};
  final Map<String, int> _unread = {};

  /// ห้องสนทนาทั้งหมดในชุมชนที่ฉันดูแล ใช้ในแท็บแชทฝั่งผู้ดูแล
  final List<GuestThread> guestThreads = [];

  /// การจองที่เข้ามาในชุมชนที่ฉันดูแล ใช้ในแดชบอร์ดและนับจุดแดง
  final List<IncomingBooking> incomingBookings = [];

  /// จำนวนการจองที่ยังไม่ได้ตอบรับ
  int get pendingBookingCount =>
      incomingBookings.where((b) => b.needsResponse).length;

  /// โหลดรายการจองของชุมชนที่ฉันดูแล
  Future<void> loadIncomingBookings() async {
    if (!online || userRole != 'ผู้นำชุมชน') return;
    try {
      final rows = await SupabaseService.fetchIncomingBookings();
      incomingBookings
        ..clear()
        ..addAll(rows);
      bookingLoadError = null;
      notifyListeners();
    } catch (e) {
      // โหลดไม่สำเร็จ เก็บสาเหตุไว้ให้แดชบอร์ดแสดง
      bookingLoadError = e is PostgrestException
          ? 'โหลดรายการจองไม่สำเร็จ: ${e.message}'
          : 'โหลดรายการจองไม่สำเร็จ ตรวจการเชื่อมต่อแล้วลองใหม่';
      notifyListeners();
    }
  }

  /// ชุมชนตอบรับหรือยกเลิกการจอง
  Future<bool> respondToBooking(String planId, String status) async {
    if (!online) return false;
    final ok = await SupabaseService.respondToBooking(planId, status);
    if (ok) await loadIncomingBookings();
    return ok;
  }

  /// รหัสผู้ใช้ปัจจุบัน ใช้ประกอบคีย์ห้อง
  String get myId => SupabaseService.currentUser?.id ?? 'local';

  String chatKey(String communityId, String guestId) =>
      '$communityId|$guestId';

  /// คีย์ห้องของฉันในชุมชนนั้น ใช้ฝั่งนักท่องเที่ยว
  String myChatKey(String communityId) => chatKey(communityId, myId);

  List<ChatMessage> messagesOf(String threadKey) => _chats[threadKey] ?? [];

  int unreadOf(String threadKey) => _unread[threadKey] ?? 0;

  String previewOf(String threadKey) {
    final list = messagesOf(threadKey);
    return list.isEmpty ? 'ยังไม่มีข้อความ' : list.last.text;
  }

  /// เวลาที่เปิดอ่านล่าสุดของแต่ละห้อง เก็บไว้ในเครื่อง
  /// ใช้สองอย่าง คือกันไม่ให้ยิงคำสั่งถี่เกินไป
  /// และกันไม่ให้จุดแดงกลับมาทั้งที่เราอ่านไปแล้ว
  final Map<String, DateTime> _lastMarked = {};

  /// ใส่ตัวเลขข้อความใหม่จากเซิร์ฟเวอร์ลงในหน่วยความจำ
  /// ห้องที่เราเพิ่งเปิดอ่าน และไม่มีข้อความใหม่กว่านั้น จะถือว่าอ่านแล้ว
  void _applyUnreadCounts(Map<String, int> counts) {
    for (final key in {..._chats.keys, ...counts.keys}) {
      final serverCount = counts[key] ?? 0;
      final readAt = _lastMarked[key];

      if (serverCount == 0 || readAt == null) {
        _unread[key] = serverCount;
        continue;
      }

      // มีข้อความจากอีกฝ่ายที่ใหม่กว่าเวลาที่เราเปิดอ่านหรือไม่
      final newer = (_chats[key] ?? [])
          .where((m) => !m.isMe && m.sentAt.isAfter(readAt))
          .length;
      _unread[key] = newer;
    }
  }

  void markRead(String threadKey) {
    final had = (_unread[threadKey] ?? 0) > 0;
    _unread[threadKey] = 0;
    if (had) notifyListeners();

    // บันทึกลงฐานข้อมูลด้วย จะได้ไม่กลับมาเตือนซ้ำหลังเปิดแอปใหม่
    if (!online) return;

    // อยู่ในห้องเดิม ระบบจะเรียกซ้ำทุกไม่กี่วินาที จึงเว้นระยะการบันทึกไว้
    final last = _lastMarked[threadKey];
    final tooSoon = !had &&
        last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 20);

    // บันทึกเวลาในเครื่องทุกครั้ง เพื่อไม่ให้จุดแดงกลับมาหลังรีเฟรช
    _lastMarked[threadKey] = DateTime.now();
    if (tooSoon) return;

    final parts = threadKey.split('|');
    if (parts.length != 2) return;
    SupabaseService.markThreadRead(
      communityId: parts.first,
      guestId: parts.last,
    );
  }

  /// ดึงข้อความและรายชื่อห้องใหม่จากเซิร์ฟเวอร์
  /// ใช้เมื่อเปิดแท็บแชท และเรียกซ้ำเป็นระยะ เผื่อสัญญาณเรียลไทม์หลุด
  Future<void> refreshChats() async {
    if (!online) return;
    try {
      final fresh = await SupabaseService.fetchMessages();
      final counts = await SupabaseService.fetchUnreadCounts();

      _chats
        ..clear()
        ..addAll(fresh);

      _applyUnreadCounts(counts);

      notifyListeners();
      await loadGuestThreads();
    } catch (_) {
      // ดึงไม่ได้ก็ใช้ข้อมูลเดิมไปก่อน
    }
  }

  /// โหลดรายชื่อห้องสนทนาของผู้ดูแล
  Future<void> loadGuestThreads() async {
    if (!online || userRole != 'ผู้นำชุมชน') return;
    try {
      final rows = await SupabaseService.fetchGuestThreads();
      guestThreads
        ..clear()
        ..addAll(rows);
      notifyListeners();
    } catch (_) {
      // โหลดไม่ได้ก็ปล่อยรายการเดิมไว้
    }
  }

  void sendMessage(
      String communityId, String guestId, String text, String time) {
    final key = chatKey(communityId, guestId);
    _chats.putIfAbsent(key, () => []).add(
          ChatMessage(author: 'ฉัน', text: text, time: time, isMe: true),
        );
    notifyListeners();

    if (online) {
      SupabaseService.insertMessage(
        communityId: communityId,
        guestId: guestId,
        body: text,
      ).then((_) {
        chatError = null;
        loadGuestThreads();
      }).catchError((e) {
        // ส่งไม่สำเร็จ แสดงสาเหตุจริงจากเซิร์ฟเวอร์ จะได้แก้ถูกจุด
        final detail = e is PostgrestException
            ? '${e.message}${e.hint == null ? '' : ' (${e.hint})'}'
            : e.toString();
        chatError = '${tr('chat.sendFailed')}: $detail';
        notifyListeners();
      });
    }
  }

  /// ข้อความแจ้งเตือนเมื่อส่งแชทไม่สำเร็จ
  String? chatError;

  /// ข้อความแจ้งเตือนเมื่อบันทึกการจองลงฐานข้อมูลไม่สำเร็จ
  String? bookingError;

  /// ข้อความแจ้งเตือนเมื่อโหลดรายการจองฝั่งชุมชนไม่สำเร็จ
  String? bookingLoadError;

  /// ข้อความอัตโนมัติจากชุมชนเมื่อมีการจอง เข้าไปในห้องของผู้จองคนนั้น
  void notifyCommunityOfBooking({
    required Community community,
    required Activity activity,
    required DateTime date,
    required TimeOfDay time,
    required int people,
  }) {
    final key = myChatKey(community.id);
    _chats.putIfAbsent(key, () => []).add(
          ChatMessage(
            author: 'ทีมงาน${community.nameTh.replaceFirst('ชุมชน', '')}',
            text: 'รับจอง${activity.name} '
                '${formatThaiDateShort(date)} ${formatTime(time)} '
                'จำนวน $people คน เรียบร้อยครับ',
            time: formatTime(time),
            isMe: false,
          ),
        );
    notifyListeners();
  }

}

/// ตัวแปรกลางที่ทุกหน้าเรียกใช้
final appState = AppState();

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}