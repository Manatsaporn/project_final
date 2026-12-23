import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/app_language.dart';

/// หมวดของรายการในชุมชน ใช้เป็นแท็บในหน้ารายละเอียด
const kTabs = ['สถานที่', 'กิจกรรม', 'ที่พัก', 'บริการ'];

/// หมวดหมู่ความสนใจ ใช้กรองในหน้าแรก
const kCategories = [
  ('🌿', 'ธรรมชาติ'),
  ('🏛️', 'วัฒนธรรม'),
  ('🧭', 'ผจญภัย'),
  ('🍜', 'อาหาร'),
];

class Activity {
  final String id, name, category, note, icon;
  final int price; // 0 = ฟรี

  /// ลิงก์รูปของกิจกรรม ว่างได้ ถ้าว่างจะใช้อีโมจิแทน
  final String imageUrl;

  /// สถานะการอนุมัติ pending / approved / rejected
  final String status;
  final String rejectReason;

  /// คำแปลชื่อและรายละเอียด ว่างได้ ถ้าว่างจะใช้ภาษาไทยแทน
  final String nameEn, nameZh, noteEn, noteZh;

  const Activity({
    required this.id,
    required this.name,
    required this.category,
    required this.note,
    required this.icon,
    required this.price,
    this.imageUrl = '',
    this.status = 'approved',
    this.rejectReason = '',
    this.nameEn = '',
    this.nameZh = '',
    this.noteEn = '',
    this.noteZh = '',
  });

  /// ชื่อและรายละเอียดตามภาษาที่เลือก ใช้ตอนแสดงผลเท่านั้น
  String get displayName => pickLang(name, nameEn, nameZh);
  String get displayNote => pickLang(note, noteEn, noteZh);
}

class Community {
  final String id, nameTh, nameEn, district, description;
  final double rating;
  final Gradient cover;
  final List<String> themes;
  final List<Activity> activities;

  /// พิกัดจุดนัดพบของชุมชน ใช้ปักหมุดบนแผนที่และนำทาง
  final double lat, lng;

  /// ลิงก์รูปปกชุมชน ว่างได้ ถ้าว่างจะใช้พื้นไล่เฉดสีแทน
  final String imageUrl;

  /// สถานะการอนุมัติ pending / approved / rejected
  final String status;
  final String rejectReason;

  /// คำแปลชื่อและคำอธิบาย ว่างได้ ถ้าว่างจะถอยไปใช้ภาษาอังกฤษหรือไทยแทน
  final String nameZh, descriptionEn, descriptionZh;

  const Community({
    required this.id,
    required this.nameTh,
    required this.nameEn,
    required this.district,
    required this.description,
    required this.rating,
    required this.cover,
    required this.themes,
    required this.activities,
    required this.lat,
    required this.lng,
    this.imageUrl = '',
    this.status = 'approved',
    this.rejectReason = '',
    this.nameZh = '',
    this.descriptionEn = '',
    this.descriptionZh = '',
  });

  /// ชื่อ คำอธิบาย และอำเภอ ตามภาษาที่ผู้ใช้เลือก ใช้ตอนแสดงผลเท่านั้น
  String get displayName => pickLang(nameTh, nameEn, nameZh);
  String get displayDescription =>
      pickLang(description, descriptionEn, descriptionZh);
  String get displayDistrict => trData(district);

  /// ชื่อรองใต้ชื่อหลัก ภาษาไทยโชว์ชื่ออังกฤษ ภาษาอื่นโชว์ชื่อไทย
  String get subName => lang.isThai ? nameEn : nameTh;

  /// หาชื่อกิจกรรมตามภาษาจากชื่อภาษาไทย ใช้กับรีวิวที่เก็บชื่อไทยไว้
  String activityDisplayName(String thaiName) {
    for (final a in activities) {
      if (a.name == thaiName) return a.displayName;
    }
    return thaiName;
  }

  /// นับจากข้อมูลจริง จะได้ไม่ขัดกับที่แสดงบนการ์ด
  int get placeCount => activities.where((a) => a.category == 'สถานที่').length;
  int get activityCount =>
      activities.where((a) => a.category == 'กิจกรรม').length;

  List<Activity> byCategory(String c) =>
      activities.where((a) => a.category == c).toList();
}

class TripItem {
  final Activity activity;
  final String communityId;
  final int people;
  final DateTime date;
  final TimeOfDay time;
  final String note;

  const TripItem({
    required this.activity,
    required this.communityId,
    required this.people,
    required this.date,
    required this.time,
    this.note = '',
  });

  int get total => activity.price * people;
}

class TripPlan {
  final String id;
  final String communityId;
  String title;
  /// ค่าในฐานข้อมูลคือ 'กำลังวางแผน' | 'ยืนยันแล้ว' | 'ยกเลิก'
  /// ใช้ statusLabel เวลาแสดงบนหน้าจอ จะสื่อความหมายกับผู้ใช้ได้ตรงกว่า
  String status;
  final List<TripItem> items;

  TripPlan({
    required this.id,
    required this.communityId,
    required this.title,
    this.status = 'กำลังวางแผน',
    List<TripItem>? items,
  }) : items = items ?? [];

  int get total => items.fold(0, (s, i) => s + i.total);

  int get people => items.isEmpty
      ? 0
      : items.map((i) => i.people).reduce((a, b) => a > b ? a : b);

  /// จำนวนวันที่ไม่ซ้ำกันในแผน
  int get dayCount => items
      .map((i) => '${i.date.year}-${i.date.month}-${i.date.day}')
      .toSet()
      .length;

  /// วันสุดท้ายของทริป ใช้แยกว่าเป็นทริปที่จะถึงหรือผ่านไปแล้ว
  DateTime? get lastDate {
    if (items.isEmpty) return null;
    final dates = items.map((i) => i.date).toList()..sort();
    return dates.last;
  }

  /// ทริปที่ยังไม่ผ่าน นับวันสุดท้ายเป็นวันนี้ด้วย
  bool get isUpcoming {
    final last = lastDate;
    if (last == null) return true;
    final now = DateTime.now();
    return !last.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// ข้อความสถานะที่แสดงให้นักท่องเที่ยวเห็น
  /// เมื่อจองแล้วแต่ชุมชนยังไม่ตอบรับ ควรบอกว่ารอยืนยัน ไม่ใช่กำลังวางแผน
  String get statusLabel {
    if (status == 'ยืนยันแล้ว') return tr('trip.statusConfirmed');
    if (status == 'ยกเลิก') return tr('trip.statusCancelled');
    return items.isEmpty ? tr('trip.statusEmpty') : tr('trip.waiting');
  }

  /// ชื่อทริปตามภาษา ชื่อที่ระบบตั้งให้อัตโนมัติ (ขึ้นต้นด้วย "ทริป") จะแปลให้
  /// ส่วนชื่อที่ผู้ใช้ตั้งเองจะแสดงตามที่พิมพ์ไว้
  String displayTitle(Community c) {
    if (lang.isThai || !title.startsWith('ทริป')) return title;
    final name = tr('trip.autoTitle').replaceAll('{name}', c.displayName);
    return dayCount > 0 ? '$name · $dayCount ${tr('trip.days')}' : name;
  }

  String get dateRange {
    if (items.isEmpty) return tr('trip.noDate');
    final dates = items.map((i) => i.date).toList()..sort();
    final first = formatThaiDateShort(dates.first);
    final last = formatThaiDateShort(dates.last);
    return first == last ? first : '$first – $last';
  }
}

/// ห้องสนทนาในมุมมองผู้ดูแลระบบ เห็นทั้งชื่อชุมชนและชื่อนักท่องเที่ยว
class AdminThread {
  final String communityId, guestId;
  final String communityName, communityCover, guestName, lastMessage;
  final int messageCount;
  final DateTime lastAt;

  const AdminThread({
    required this.communityId,
    required this.guestId,
    required this.communityName,
    required this.guestName,
    required this.lastMessage,
    required this.messageCount,
    required this.lastAt,
    this.communityCover = '',
  });
}

/// รายการที่รอผู้ดูแลระบบอนุมัติ
class PendingItem {
  /// 'community' หรือ 'activity'
  final String type;
  final String id, title, subtitle, icon, imageUrl, ownerName;
  final DateTime createdAt;

  const PendingItem({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    this.icon = '📍',
    this.imageUrl = '',
    this.ownerName = '',
  });

  String get typeLabel => type == 'community' ? 'ชุมชน' : 'กิจกรรม';
}

/// ห้องสนทนาระหว่างชุมชนกับนักท่องเที่ยวหนึ่งคน
class GuestThread {
  final String communityId, guestId, guestName, lastMessage;
  final DateTime lastAt;

  const GuestThread({
    required this.communityId,
    required this.guestId,
    required this.guestName,
    required this.lastMessage,
    required this.lastAt,
  });

  String get key => '$communityId|$guestId';
}

/// การจองที่เข้ามาในชุมชน มองจากมุมผู้ดูแลชุมชน
class IncomingBooking {
  /// รหัสแผนทริป ใช้ตอนชุมชนกดยืนยันการจอง
  final String planId;

  final String activityName, activityIcon, communityName;
  final String guestName, guestPhone, status, note;
  final DateTime date;
  final TimeOfDay time;
  final int people, total;

  const IncomingBooking({
    required this.planId,
    required this.activityName,
    required this.activityIcon,
    required this.communityName,
    required this.guestName,
    required this.guestPhone,
    required this.date,
    required this.time,
    required this.people,
    required this.total,
    required this.status,
    this.note = '',
  });

  bool get isUpcoming => !date.isBefore(
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day));

  /// ยังไม่ได้ตอบรับ ใช้นับจุดแดงบนแท็บแดชบอร์ด
  bool get needsResponse => status == 'กำลังวางแผน' && isUpcoming;
}

class Review {
  final String author, comment, activityName, date;
  final double rating;
  const Review({
    required this.author,
    required this.comment,
    required this.activityName,
    required this.rating,
    required this.date,
  });
}

class ChatMessage {
  final String author, text, translated, time;
  final bool isMe;

  /// เวลาจริงของข้อความ ใช้เรียงลำดับและแบ่งวัน
  final DateTime sentAt;

  ChatMessage({
    required this.author,
    required this.text,
    required this.time,
    required this.isMe,
    this.translated = '',
    DateTime? sentAt,
  }) : sentAt = sentAt ?? DateTime.now();
}

/// ---------- ตัวช่วยจัดรูปแบบวันที่แบบไทย ----------

const kThaiMonths = [
  'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'
];

const kThaiDays = [
  'จันทร์', 'อังคาร', 'พุธ', 'พฤหัสบดี', 'ศุกร์', 'เสาร์', 'อาทิตย์'
];

/// ชื่อฟังก์ชันเดิมยังใช้ได้ แต่ตอนนี้จัดรูปแบบตามภาษาที่ผู้ใช้เลือก
String formatThaiDate(DateTime d) => formatDateLong(d);

String formatThaiDateShort(DateTime d) => formatDateShort(d);

String formatTime(TimeOfDay t) => formatClock(t.hour, t.minute);

/// ---------- ข้อมูลชุมชน ----------

/// จุดกึ่งกลางของแต่ละอำเภอ ใช้เป็นพิกัดตั้งต้นเวลาสร้างชุมชนใหม่
const kDistrictCenters = <String, (double, double)>{
  'อ.เมืองภูเก็ต': (7.8804, 98.3923),
  'อ.กะทู้': (7.9130, 98.3320),
  'อ.ถลาง': (8.0350, 98.3380),
};

/// จุดกึ่งกลางจังหวัดภูเก็ต ใช้เปิดแผนที่รวม
const kPhuketCenter = (7.9519, 98.3381);

/// จานสีปกสำหรับชุมชนที่ผู้นำชุมชนเพิ่มเข้ามาเอง
const kCoverGradients = <LinearGradient>[
  AppColors.heroGradient,
  LinearGradient(colors: [AppColors.tealLight, AppColors.aqua]),
  AppColors.sunsetGradient,
  LinearGradient(colors: [AppColors.teal, AppColors.aqua]),
  LinearGradient(colors: [AppColors.gold, AppColors.sunset]),
  LinearGradient(colors: [AppColors.tealDark, AppColors.tealLight]),
];

/// ชุมชนตั้งต้น 6 แห่ง — ใช้ final ไม่ใช่ const เพราะผู้นำชุมชนเพิ่มได้ตอนรันแอป
final kCommunities = <Community>[
  const Community(
    id: 'bangrong',
    lat: 8.0466,
    lng: 98.4092,
    nameTh: 'ชุมชนบางโรง',
    nameEn: 'Bang Rong Community',
    district: 'อ.ถลาง',
    description:
        'ชุมชนมุสลิมริมป่าชายเลนที่มีวิถีประมงพื้นบ้าน ล่องเรือชมป่าโกงกาง ให้อาหารลิงแสม และชิมอาหารทะเลสดจากเรือ',
    rating: 4.8,
    cover: AppColors.heroGradient,
    themes: ['ธรรมชาติ', 'อาหาร'],
    activities: [
      Activity(
          id: 'br1',
          name: 'ท่าเรือบางโรง',
          category: 'สถานที่',
          note: 'จุดขึ้นเรือ ไม่มีค่าเข้าชม',
          icon: '⛵',
          price: 0),
      Activity(
          id: 'br2',
          name: 'ป่าชายเลนบ้านบางโรง',
          category: 'สถานที่',
          note: 'เส้นทางเดินศึกษาธรรมชาติ 800 ม.',
          icon: '🌿',
          price: 0),
      Activity(
          id: 'br3',
          name: 'ล่องเรือป่าโกงกาง',
          category: 'กิจกรรม',
          note: '2 ชั่วโมง · รวมไกด์ท้องถิ่น',
          icon: '🛶',
          price: 350),
      Activity(
          id: 'br4',
          name: 'พายคายัคชมลิงแสม',
          category: 'กิจกรรม',
          note: '1.5 ชั่วโมง · เหมาะกับครอบครัว',
          icon: '🚣',
          price: 400),
      Activity(
          id: 'br5',
          name: 'โฮมสเตย์บ้านริมเล',
          category: 'ที่พัก',
          note: 'พัก 2 ท่าน · รวมอาหารเช้า',
          icon: '🏠',
          price: 800),
      Activity(
          id: 'br6',
          name: 'มื้อกลางวันอาหารทะเล',
          category: 'บริการ',
          note: 'เมนูพื้นบ้าน · ต้มส้มปลากะพง',
          icon: '🍲',
          price: 250),
    ],
  ),
  const Community(
    id: 'oldtown',
    lat: 7.8845,
    lng: 98.3878,
    nameTh: 'ชุมชนเมืองเก่าภูเก็ต',
    nameEn: 'Old Town Phuket',
    district: 'อ.เมืองภูเก็ต',
    description:
        'ตึกชิโน-โปรตุกีสสีพาสเทลตลอดถนนถลางกับดีบุก อาหารพื้นเมืองฮกเกี้ยน และร้านกาแฟในตึกเก่าอายุร้อยปี',
    rating: 4.6,
    cover: LinearGradient(colors: [AppColors.tealLight, AppColors.aqua]),
    themes: ['วัฒนธรรม', 'อาหาร'],
    activities: [
      Activity(
          id: 'ot1',
          name: 'ถนนถลาง',
          category: 'สถานที่',
          note: 'ถนนสายหลักของย่านเมืองเก่า',
          icon: '🏛️',
          price: 0),
      Activity(
          id: 'ot2',
          name: 'พิพิธภัณฑ์ไทยหัว',
          category: 'สถานที่',
          note: 'เปิด 09:00–17:00 · ปิดวันจันทร์',
          icon: '🏫',
          price: 200),
      Activity(
          id: 'ot3',
          name: 'เดินชมตึกชิโน-โปรตุกีส',
          category: 'กิจกรรม',
          note: '2 ชั่วโมง · ไกด์เล่าประวัติแต่ละหลัง',
          icon: '🚶',
          price: 300),
      Activity(
          id: 'ot4',
          name: 'เวิร์กช็อปผ้าบาติก',
          category: 'กิจกรรม',
          note: '1.5 ชั่วโมง · ได้ผ้ากลับบ้าน',
          icon: '🎨',
          price: 450),
      Activity(
          id: 'ot5',
          name: 'เกสต์เฮาส์ตึกเก่า',
          category: 'ที่พัก',
          note: 'พัก 2 ท่าน · ใจกลางถนนดีบุก',
          icon: '🛏️',
          price: 950),
      Activity(
          id: 'ot6',
          name: 'ทัวร์ชิมอาหารฮกเกี้ยน',
          category: 'บริการ',
          note: 'ชิม 5 ร้าน · หมี่ฮกเกี้ยน โอต๊าว',
          icon: '🍜',
          price: 550),
    ],
  ),
  const Community(
    id: 'maikhao',
    lat: 8.162,
    lng: 98.2985,
    nameTh: 'ชุมชนไม้ขาว',
    nameEn: 'Mai Khao Community',
    district: 'อ.ถลาง',
    description:
        'หาดทรายยาวที่สุดของภูเก็ต เงียบสงบ เป็นแหล่งวางไข่เต่ามะเฟือง มีกิจกรรมอนุรักษ์ร่วมกับคนในพื้นที่',
    rating: 4.5,
    cover: AppColors.sunsetGradient,
    themes: ['ธรรมชาติ', 'ผจญภัย'],
    activities: [
      Activity(
          id: 'mk1',
          name: 'หาดไม้ขาว',
          category: 'สถานที่',
          note: 'ชายหาดยาว 9 กม. · ชมพระอาทิตย์ตก',
          icon: '🏖️',
          price: 0),
      Activity(
          id: 'mk2',
          name: 'ศูนย์อนุรักษ์เต่าทะเล',
          category: 'สถานที่',
          note: 'เปิด 08:30–16:30 ทุกวัน',
          icon: '🐢',
          price: 100),
      Activity(
          id: 'mk3',
          name: 'ปลูกป่าชายหาด',
          category: 'กิจกรรม',
          note: '2 ชั่วโมง · ได้ต้นกล้าคนละ 3 ต้น',
          icon: '🌱',
          price: 250),
      Activity(
          id: 'mk4',
          name: 'เดินสำรวจรอยเต่าตอนเช้า',
          category: 'กิจกรรม',
          note: '05:30–07:00 · ตามฤดูวางไข่',
          icon: '🥾',
          price: 300),
      Activity(
          id: 'mk5',
          name: 'บ้านพักติดหาด',
          category: 'ที่พัก',
          note: 'พัก 4 ท่าน · มีครัวให้ใช้',
          icon: '🏡',
          price: 1200),
      Activity(
          id: 'mk6',
          name: 'มื้อเย็นบาร์บีคิวริมหาด',
          category: 'บริการ',
          note: 'อาหารทะเลย่าง · จัดโต๊ะบนทราย',
          icon: '🔥',
          price: 450),
    ],
  ),
  const Community(
    id: 'rawai',
    lat: 7.774,
    lng: 98.3245,
    nameTh: 'ชุมชนราไวย์',
    nameEn: 'Rawai Community',
    district: 'อ.เมืองภูเก็ต',
    description:
        'ชุมชนชาวเลอูรักลาโว้ยที่อยู่กับทะเลอันดามันมากว่าสามร้อยปี มีตลาดปลาสดริมหาด เรือหางยาวไปเกาะใกล้เคียง และพิธีลอยเรือที่สืบทอดกันมา',
    rating: 4.7,
    cover: LinearGradient(colors: [AppColors.teal, AppColors.aqua]),
    themes: ['วัฒนธรรม', 'อาหาร'],
    activities: [
      Activity(
          id: 'rw1',
          name: 'หาดราไวย์',
          category: 'สถานที่',
          note: 'จุดชมเรือหางยาว ไม่มีค่าเข้าชม',
          icon: '🏖️',
          price: 0),
      Activity(
          id: 'rw2',
          name: 'หมู่บ้านชาวเลอูรักลาโว้ย',
          category: 'สถานที่',
          note: 'เรียนรู้วิถีชาวเล · มีไกด์ชุมชนพาชม',
          icon: '🛖',
          price: 0),
      Activity(
          id: 'rw3',
          name: 'นั่งเรือหางยาวไปเกาะเฮ',
          category: 'กิจกรรม',
          note: 'ครึ่งวัน · รวมเสื้อชูชีพและอุปกรณ์ดำน้ำตื้น',
          icon: '🚤',
          price: 600),
      Activity(
          id: 'rw4',
          name: 'เรียนสานใบเตยทะเล',
          category: 'กิจกรรม',
          note: '1.5 ชั่วโมง · ได้ของที่ระลึกกลับบ้าน',
          icon: '🧺',
          price: 300),
      Activity(
          id: 'rw5',
          name: 'บ้านพักริมหาดราไวย์',
          category: 'ที่พัก',
          note: 'พัก 2 ท่าน · เดินถึงตลาดปลา',
          icon: '🏡',
          price: 900),
      Activity(
          id: 'rw6',
          name: 'เลือกซื้อและปรุงอาหารทะเลที่ตลาดปลา',
          category: 'บริการ',
          note: 'ชาวบ้านปรุงให้ · คิดตามน้ำหนัก',
          icon: '🦐',
          price: 300),
    ],
  ),
  const Community(
    id: 'kathu',
    lat: 7.913,
    lng: 98.332,
    nameTh: 'ชุมชนกะทู้',
    nameEn: 'Kathu Community',
    district: 'อ.กะทู้',
    description:
        'ต้นกำเนิดเมืองเหมืองแร่ดีบุกของภูเก็ต มีพิพิธภัณฑ์เหมืองแร่ ศาลเจ้ากะทู้ซึ่งเป็นจุดเริ่มประเพณีกินผัก และอาหารฮกเกี้ยนสูตรดั้งเดิม',
    rating: 4.4,
    cover: LinearGradient(colors: [AppColors.gold, AppColors.sunset]),
    themes: ['วัฒนธรรม', 'อาหาร'],
    activities: [
      Activity(
          id: 'kt1',
          name: 'พิพิธภัณฑ์เหมืองแร่ภูเก็ต',
          category: 'สถานที่',
          note: 'เปิด 09:00–16:00 น. · ปิดวันจันทร์',
          icon: '⛏️',
          price: 100),
      Activity(
          id: 'kt2',
          name: 'ศาลเจ้ากะทู้',
          category: 'สถานที่',
          note: 'จุดเริ่มประเพณีกินผัก ไม่มีค่าเข้าชม',
          icon: '🏮',
          price: 0),
      Activity(
          id: 'kt3',
          name: 'เดินชมเมืองเหมืองแร่กับไกด์ชุมชน',
          category: 'กิจกรรม',
          note: '2 ชั่วโมง · ฟังเรื่องเล่าจากลูกหลานคนเหมือง',
          icon: '🚶',
          price: 300),
      Activity(
          id: 'kt4',
          name: 'เวิร์กช็อปทำขนมพื้นเมืองฮกเกี้ยน',
          category: 'กิจกรรม',
          note: '2 ชั่วโมง · ทำอังกู๊และโอ้เอ๋ว',
          icon: '🍡',
          price: 400),
      Activity(
          id: 'kt5',
          name: 'เกสต์เฮาส์ตึกเก่ากะทู้',
          category: 'ที่พัก',
          note: 'พัก 2 ท่าน · ตึกอายุกว่า 80 ปี',
          icon: '🛏️',
          price: 850),
      Activity(
          id: 'kt6',
          name: 'มื้อเที่ยงอาหารฮกเกี้ยนสูตรชุมชน',
          category: 'บริการ',
          note: 'หมี่ฮกเกี้ยน · หมูฮ้อง · โอ้เอ๋ว',
          icon: '🍜',
          price: 280),
    ],
  ),
];



/// ---------- รีวิวตั้งต้น แยกตามชุมชน ----------

const kSeedReviews = <String, List<Review>>{
  'bangrong': [
    Review(
        author: 'น้อย ใจดี',
        activityName: 'ล่องเรือป่าโกงกาง',
        comment:
            'ไกด์ชุมชนเล่าเรื่องป่าโกงกางได้สนุกมาก เด็ก ๆ ชอบตอนให้อาหารลิง ควรไปช่วงเช้าเพราะแดดไม่แรง',
        rating: 5,
        date: '2 ส.ค. 2569'),
    Review(
        author: 'John Smith',
        activityName: 'มื้อกลางวันอาหารทะเล',
        comment: 'อาหารสดมาก ราคาสมเหตุสมผล แต่ต้องรอสักพักเพราะทำสดใหม่ทุกจาน',
        rating: 4.5,
        date: '28 ก.ค. 2569'),
    Review(
        author: 'มานี รักเล',
        activityName: 'โฮมสเตย์บ้านริมเล',
        comment:
            'บ้านสะอาด เจ้าของบ้านเป็นกันเอง วิวตอนเช้าสวยมาก อยากกลับไปอีก',
        rating: 4.8,
        date: '15 ก.ค. 2569'),
  ],
  'oldtown': [
    Review(
        author: 'ปิยะ วงศ์ทอง',
        activityName: 'เดินชมตึกชิโน-โปรตุกีส',
        comment:
            'ไกด์ความรู้แน่นมาก เล่าที่มาของแต่ละตึกได้ละเอียด แนะนำให้ไปช่วงบ่ายแก่ ๆ แดดไม่ร้อนและถ่ายรูปสวย',
        rating: 4.7,
        date: '5 ส.ค. 2569'),
    Review(
        author: 'Anna Müller',
        activityName: 'เวิร์กช็อปผ้าบาติก',
        comment:
            'สนุกกว่าที่คิด ครูใจเย็นมาก ได้ผ้าลายของตัวเองกลับบ้านเป็นของที่ระลึก',
        rating: 4.5,
        date: '30 ก.ค. 2569'),
  ],
  'rawai': [
    Review(
        author: 'กัญญา ทองดี',
        activityName: 'นั่งเรือหางยาวไปเกาะเฮ',
        comment:
            'คนขับเรือเป็นชาวเลในพื้นที่ ดูแลดีมาก น้ำใสจนเห็นปลา แนะนำให้ไปรอบเช้าเพราะคลื่นน้อย',
        rating: 4.8,
        date: '12 ส.ค. 2569'),
    Review(
        author: 'Yuki Tanaka',
        activityName: 'เลือกซื้อและปรุงอาหารทะเลที่ตลาดปลา',
        comment: 'เลือกกุ้งเองแล้วให้ร้านทำให้ สดและถูกกว่าร้านทั่วไปเยอะ',
        rating: 4.6,
        date: '3 ส.ค. 2569'),
  ],
  'kathu': [
    Review(
        author: 'วีระ แซ่ตัน',
        activityName: 'เดินชมเมืองเหมืองแร่กับไกด์ชุมชน',
        comment:
            'ไกด์เป็นลูกหลานคนเหมืองจริง เล่าเรื่องได้มีชีวิตชีวา ได้เห็นภูเก็ตอีกมุมที่ไม่เคยรู้',
        rating: 4.6,
        date: '20 ส.ค. 2569'),
    Review(
        author: 'Emma Wilson',
        activityName: 'เวิร์กช็อปทำขนมพื้นเมืองฮกเกี้ยน',
        comment: 'สนุกมาก ได้ทำโอ้เอ๋วเองครั้งแรก ครูอธิบายเป็นขั้นตอนเข้าใจง่าย',
        rating: 4.4,
        date: '14 ส.ค. 2569'),
  ],
  'maikhao': [
    Review(
        author: 'สมชาย ทะเลใส',
        activityName: 'ปลูกป่าชายหาด',
        comment:
            'ได้ทำอะไรดี ๆ ให้ชายหาด ทีมงานเตรียมอุปกรณ์ครบ เหมาะพาเด็กมาเรียนรู้',
        rating: 4.6,
        date: '10 ส.ค. 2569'),
    Review(
        author: 'Lisa Chen',
        activityName: 'หาดไม้ขาว',
        comment:
            'หาดเงียบและสะอาดกว่าหาดอื่นในภูเก็ตมาก พระอาทิตย์ตกสวยจนต้องอยู่ต่ออีกวัน',
        rating: 4.4,
        date: '22 ก.ค. 2569'),
  ],
};

/// ---------- ข้อความตั้งต้นในห้องแชท แยกตามชุมชน ----------