import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ภาษาที่รองรับ
enum AppLang { th, en, zh }

/// ตัวจัดการภาษาของทั้งแอป
///
/// เก็บภาษาที่เลือกไว้ในเครื่อง จึงจำได้แม้ปิดแอป
/// และเลือกได้ตั้งแต่หน้าเข้าสู่ระบบก่อนมีบัญชี
class LanguageStore extends ChangeNotifier {
  static const _key = 'app_language';

  AppLang _lang = AppLang.th;
  AppLang get lang => _lang;

  Locale get locale => switch (_lang) {
        AppLang.th => const Locale('th'),
        AppLang.en => const Locale('en'),
        AppLang.zh => const Locale('zh'),
      };

  bool get isThai => _lang == AppLang.th;

  /// รหัสสั้นที่ใช้เก็บในฐานข้อมูลและแสดงบนปุ่ม
  String get code => switch (_lang) {
        AppLang.th => 'TH',
        AppLang.en => 'EN',
        AppLang.zh => 'CN',
      };

  /// แปลงรหัสกลับเป็นภาษา ใช้ตอนอ่านค่าจากโปรไฟล์
  static AppLang fromCode(String code) => switch (code.toUpperCase()) {
        'EN' => AppLang.en,
        'CN' || 'ZH' => AppLang.zh,
        _ => AppLang.th,
      };

  /// โหลดภาษาที่เคยเลือกไว้ เรียกตอนเปิดแอป
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == 'en') _lang = AppLang.en;
    if (saved == 'zh') _lang = AppLang.zh;
    notifyListeners();
  }

  Future<void> set(AppLang value) async {
    if (_lang == value) return;
    _lang = value;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value.name);
  }

  /// แปลข้อความตามคีย์ ถ้าไม่เจอคีย์จะคืนคีย์นั้นกลับไป
  /// จะได้เห็นทันทีว่าข้อความไหนยังไม่ได้แปล
  String t(String key) {
    final row = _strings[key];
    if (row == null) return key;
    return switch (_lang) {
      AppLang.th => row.$1,
      AppLang.en => row.$2,
      AppLang.zh => row.$3,
    };
  }
}

/// ตัวแปรกลาง ใช้ได้ทุกหน้าโดยไม่ต้องส่งผ่าน constructor
final lang = LanguageStore();

/// ทางลัดสำหรับเรียกใช้ในหน้าจอ เช่น tr('login.title')
String tr(String key) => lang.t(key);

/// เลือกข้อความตามภาษา ถ้าภาษานั้นยังไม่มีคำแปลจะถอยกลับไปใช้ภาษาอังกฤษ แล้วจึงภาษาไทย
String pickLang(String th, String en, String zh) => switch (lang.lang) {
      AppLang.th => th,
      AppLang.en => en.isNotEmpty ? en : th,
      AppLang.zh => zh.isNotEmpty ? zh : (en.isNotEmpty ? en : th),
    };

/// ---------- วันที่และเวลาตามภาษา ----------
const _monthsTh = ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'];
const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _daysTh = ['จันทร์', 'อังคาร', 'พุธ', 'พฤหัสบดี', 'ศุกร์', 'เสาร์', 'อาทิตย์'];
const _daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _daysZh = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

/// วันที่แบบสั้น เช่น 25 ก.ย. 2569 / 25 Sep 2026 / 2026年9月25日
String formatDateShort(DateTime d) => switch (lang.lang) {
      AppLang.th => '${d.day} ${_monthsTh[d.month - 1]} ${d.year + 543}',
      AppLang.en => '${d.day} ${_monthsEn[d.month - 1]} ${d.year}',
      AppLang.zh => '${d.year}年${d.month}月${d.day}日',
    };

/// วันที่แบบมีชื่อวัน เช่น ศุกร์ 25 ก.ย. 2569 / Fri 25 Sep 2026 / 2026年9月25日 周五
String formatDateLong(DateTime d) => switch (lang.lang) {
      AppLang.th => '${_daysTh[d.weekday - 1]} ${formatDateShort(d)}',
      AppLang.en => '${_daysEn[d.weekday - 1]} ${formatDateShort(d)}',
      AppLang.zh => '${formatDateShort(d)} ${_daysZh[d.weekday - 1]}',
    };

/// เวลา ภาษาไทยต่อท้ายด้วย น.
String formatClock(int hour, int minute) {
  final hh = hour.toString().padLeft(2, '0');
  final mm = minute.toString().padLeft(2, '0');
  return lang.isThai ? '$hh:$mm น.' : '$hh:$mm';
}

/// คำแปลของข้อมูลที่เก็บเป็นภาษาไทยในฐานข้อมูล (หมวดหมู่ อำเภอ แท็บ)
/// ในโค้ดยังใช้คำไทยเป็นค่าจริงเหมือนเดิม แปลเฉพาะตอนแสดงผลเท่านั้น
const _dataWords = <String, (String, String)>{
  // หมวดหมู่ความสนใจ
  'ธรรมชาติ': ('Nature', '自然'),
  'วัฒนธรรม': ('Culture', '文化'),
  'ผจญภัย': ('Adventure', '探险'),
  'อาหาร': ('Food', '美食'),
  // แท็บในหน้ารายละเอียดชุมชน
  'สถานที่': ('Places', '景点'),
  'กิจกรรม': ('Activities', '活动'),
  'ที่พัก': ('Stays', '住宿'),
  'บริการ': ('Services', '服务'),
  // อำเภอ
  'ทั้งหมด': ('All', '全部'),
  'อ.เมืองภูเก็ต': ('Mueang Phuket', '普吉镇'),
  'อ.กะทู้': ('Kathu', '卡图'),
  'อ.ถลาง': ('Thalang', '塔朗'),
  // บทบาทผู้ใช้
  'นักท่องเที่ยว': ('Tourist', '游客'),
  'ผู้นำชุมชน': ('Community host', '社区负责人'),
  'ผู้ดูแลระบบ': ('Administrator', '系统管理员'),
  // สัญชาติ
  'ไทย': ('Thai', '泰国'),
  'จีน': ('Chinese', '中国'),
  'รัสเซีย': ('Russian', '俄罗斯'),
  'อินเดีย': ('Indian', '印度'),
  'มาเลเซีย': ('Malaysian', '马来西亚'),
  'เกาหลีใต้': ('South Korean', '韩国'),
  'ออสเตรเลีย': ('Australian', '澳大利亚'),
  'สหราชอาณาจักร': ('British', '英国'),
  'เยอรมนี': ('German', '德国'),
  'สหรัฐอเมริกา': ('American', '美国'),
  'อื่นๆ': ('Other', '其他'),
};

/// แปลคำไทยที่มาจากข้อมูล ถ้าไม่รู้จักคำนั้นจะคืนคำเดิมกลับไป
String trData(String th) {
  final row = _dataWords[th];
  if (row == null) return th;
  return pickLang(th, row.$1, row.$2);
}

/// ตารางข้อความ เรียงตามลำดับ ไทย อังกฤษ จีน
/// ตารางข้อความ เรียงตามลำดับ ไทย อังกฤษ จีน
/// ตารางข้อความ เรียงตามลำดับ ไทย อังกฤษ จีน
const _strings = <String, (String, String, String)>{
  // ---------- ทั่วไป ----------
  'app.tagline': ('เที่ยวชุมชนภูเก็ต', 'Explore Phuket communities', '探索普吉社区'),
  'common.cancel': ('ยกเลิก', 'Cancel', '取消'),
  'common.confirm': ('ยืนยัน', 'Confirm', '确认'),
  'common.save': ('บันทึก', 'Save', '保存'),
  'common.back': ('ย้อนกลับ', 'Back', '返回'),
  'common.seeAll': ('ดูทั้งหมด', 'See all', '查看全部'),
  'common.search': ('ค้นหา', 'Search', '搜索'),
  'common.language': ('ภาษา', 'Language', '语言'),
  'common.new': ('ใหม่', 'New', '新'),
  'common.noReviews': ('ยังไม่มีรีวิว', 'No reviews yet', '暂无评价'),
  'common.home': ('หน้าแรก', 'Home', '首页'),
  // ---------- เข้าสู่ระบบ ----------
  'login.welcome': ('ยินดีต้อนรับกลับมา', 'Welcome back', '欢迎回来'),
  'login.subtitle': (
    'เข้าสู่ระบบเพื่อวางแผนเที่ยวชุมชนภูเก็ต',
    'Sign in to plan your community trip',
    '登录以规划您的普吉社区之旅'
  ),
  'login.email': (
    'อีเมล หรือ เบอร์โทร (ผู้ดูแลชุมชน)',
    'Email or phone (community host)',
    '邮箱或电话（社区负责人）'
  ),
  'login.password': ('รหัสผ่าน', 'Password', '密码'),
  'login.submit': ('เข้าสู่ระบบ', 'Sign in', '登录'),
  'login.busy': ('กำลังเข้าสู่ระบบ...', 'Signing in...', '正在登录...'),
  'login.noAccount': ('ยังไม่มีบัญชี? ', 'No account yet? ', '还没有账号？'),
  'login.register': ('สมัครสมาชิก', 'Sign up', '注册'),
  'login.errEmail': (
    'กรอกอีเมลหรือเบอร์โทร',
    'Enter your email or phone',
    '请输入邮箱或电话'
  ),
  'login.errEmailFormat': (
    'กรอกอีเมลหรือเบอร์โทรให้ถูกต้อง',
    'Enter a valid email or phone',
    '请输入有效的邮箱或电话'
  ),
  'login.errPassword': ('กรอกรหัสผ่าน', 'Enter your password', '请输入密码'),
  'login.errWrong': (
    'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง',
    'Incorrect username or password',
    '用户名或密码不正确'
  ),
  'login.errWrongLong': (
    'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง กรุณาลองใหม่',
    'Incorrect username or password. Please try again',
    '用户名或密码不正确，请重试'
  ),
  'login.errNoAccount': (
    'ยังไม่มีบัญชีนี้ในระบบ',
    'This account does not exist',
    '该账号不存在'
  ),
  'login.promptTitle': ('ยังไม่มีบัญชีนี้', 'Account not found', '未找到账号'),
  'login.promptBody': (
    'กรุณาสมัครสมาชิกก่อนเข้าสู่ระบบ',
    'Please sign up before signing in',
    '请先注册再登录'
  ),
  'login.registered': (
    'สมัครสมาชิกสำเร็จ กรอกรหัสผ่านเพื่อเข้าสู่ระบบ',
    'Signed up. Enter your password to sign in',
    '注册成功，请输入密码登录'
  ),
  // ---------- สมัครสมาชิก ----------
  'reg.title': ('สมัครสมาชิก', 'Create account', '注册账号'),
  'reg.subtitle': (
    'เริ่มต้นการเดินทางในภูเก็ต',
    'Start your journey in Phuket',
    '开启您的普吉之旅'
  ),
  'reg.roleLabel': ('สมัครในฐานะ', 'Register as', '注册身份'),
  'reg.roleTourist': ('นักท่องเที่ยว', 'Tourist', '游客'),
  'reg.roleHost': ('คนในชุมชน', 'Community member', '社区成员'),
  'reg.fullName': ('ชื่อ-นามสกุล', 'Full name', '姓名'),
  'reg.email': ('อีเมล', 'Email', '邮箱'),
  'reg.hostName': ('ชื่อผู้ดูแล / คนในชุมชน', 'Host name', '负责人姓名'),
  'reg.phone': ('เบอร์โทรติดต่อ', 'Contact phone', '联系电话'),
  'reg.community': ('เลือกชุมชนที่ดูแล', 'Select your community', '选择您负责的社区'),
  'reg.communityLoading': (
    'กำลังโหลดรายชื่อชุมชน',
    'Loading communities',
    '正在加载社区列表'
  ),
  'reg.communityFull': (
    'ทุกชุมชนมีผู้ดูแลครบแล้ว กรุณาติดต่อผู้ดูแลระบบ',
    'All communities already have a host. Please contact the administrator',
    '所有社区均已有负责人，请联系管理员'
  ),
  'reg.nationality': ('สัญชาติ', 'Nationality', '国籍'),
  'reg.password': (
    'สร้างรหัสผ่าน (อย่างน้อย 6 ตัวอักษร)',
    'Create password (at least 6 characters)',
    '设置密码（至少6位）'
  ),
  'reg.confirmPassword': ('ยืนยันรหัสผ่าน', 'Confirm password', '确认密码'),
  'reg.langLabel': ('ภาษาที่ต้องการ', 'Preferred language', '偏好语言'),
  'reg.submit': ('สมัครสมาชิก', 'Sign up', '注册'),
  'reg.busy': ('กำลังสมัคร...', 'Signing up...', '正在注册...'),
  'reg.hasAccount': ('มีบัญชีแล้ว? ', 'Already have an account? ', '已有账号？'),
  'reg.signIn': ('เข้าสู่ระบบ', 'Sign in', '登录'),
  'reg.errName': ('กรอกชื่อ-นามสกุล', 'Enter your full name', '请输入姓名'),
  'reg.errEmail': ('กรอกอีเมล', 'Enter your email', '请输入邮箱'),
  'reg.errEmailFormat': (
    'กรอกอีเมลให้ถูกต้อง',
    'Enter a valid email',
    '请输入有效的邮箱'
  ),
  'reg.errPhone': (
    'กรอกเบอร์โทรให้ครบ 10 หลัก',
    'Enter a 10-digit phone number',
    '请输入10位电话号码'
  ),
  'reg.errCommunity': ('เลือกชุมชนที่ดูแล', 'Select your community', '请选择社区'),
  'reg.errPassword': (
    'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร',
    'Password must be at least 6 characters',
    '密码至少需要6位'
  ),
  'reg.errConfirm': ('รหัสผ่านไม่ตรงกัน', 'Passwords do not match', '两次密码不一致'),
  'reg.errTaken': (
    'อีเมลนี้ถูกใช้สมัครไปแล้ว',
    'This email is already registered',
    '该邮箱已被注册'
  ),
  'reg.takenTitle': ('เคยสมัครไว้แล้ว', 'Already registered', '已注册过'),
  'reg.takenRetry': ('กรอกใหม่', 'Try another', '重新填写'),
  'reg.takenGoLogin': ('ไปเข้าสู่ระบบ', 'Go to sign in', '前往登录'),
  // ---------- PDPA ----------
  'pdpa.errRequired': (
    'กรุณายินยอมก่อนสมัครสมาชิก',
    'Please give consent before signing up',
    '请先同意后再注册'
  ),
  'pdpa.readFull': (
    'อ่านนโยบายความเป็นส่วนตัวฉบับเต็ม',
    'Read the full privacy policy',
    '阅读完整隐私政策'
  ),
  // ---------- แท็บ ----------
  'tab.home': ('หน้าแรก', 'Home', '首页'),
  'tab.communities': ('ชุมชน', 'Communities', '社区'),
  'tab.trips': ('แผนทริป', 'Trips', '行程'),
  'tab.chat': ('แชท', 'Chat', '聊天'),
  'tab.profile': ('โปรไฟล์', 'Profile', '我的'),
  'tab.dashboard': ('แดชบอร์ด', 'Dashboard', '仪表板'),
  'tab.manage': ('จัดการ', 'Manage', '管理'),
  'tab.approve': ('อนุมัติ', 'Approve', '审核'),
  'tab.users': ('ผู้ใช้', 'Users', '用户'),
  'tab.messages': ('ข้อความ', 'Messages', '消息'),
  // ---------- หน้าแรก ----------
  'home.hello': ('สวัสดี', 'Hello', '你好'),
  'home.featured': ('ชุมชนแนะนำ', 'Featured communities', '推荐社区'),
  'home.categories': ('หมวดหมู่', 'Categories', '分类'),
  'home.popular': ('กิจกรรมยอดนิยม', 'Popular activities', '热门活动'),
  // ---------- ชุมชน ----------
  'communities.title': ('ชุมชนทั้งหมด', 'All communities', '全部社区'),
  'communities.count': ('ชุมชนในภูเก็ต', 'communities in Phuket', '个普吉社区'),
  'communities.map': ('แผนที่', 'Map', '地图'),
  'communities.empty': (
    'ไม่พบชุมชนที่ตรงกับเงื่อนไข',
    'No communities match your filters',
    '没有符合条件的社区'
  ),
  'community.book': ('จองกิจกรรม', 'Book activity', '预订活动'),
  'community.chat': ('คุยกับชุมชน', 'Chat with host', '联系社区'),
  'community.free': ('ฟรี', 'Free', '免费'),
  // ---------- โปรไฟล์ ----------
  'profile.account': ('บัญชีของฉัน', 'My account', '我的账号'),
  'profile.personal': ('ข้อมูลส่วนตัว', 'Personal information', '个人信息'),
  'profile.notifications': ('การแจ้งเตือน', 'Notifications', '通知'),
  'profile.privacy': ('นโยบายความเป็นส่วนตัว', 'Privacy policy', '隐私政策'),
  'profile.cookies': ('การตั้งค่าคุกกี้', 'Cookie settings', 'Cookie 设置'),
  'profile.terms': ('ข้อกำหนดการใช้งาน', 'Terms of use', '使用条款'),
  'profile.logout': ('ออกจากระบบ', 'Sign out', '退出登录'),
  'profile.deleteAccount': ('ลบบัญชีถาวร', 'Delete account', '永久删除账号'),
  'profile.tourist': ('นักท่องเที่ยว', 'Tourist', '游客'),
  'profile.host': ('ผู้นำชุมชน', 'Community host', '社区负责人'),
  'profile.admin': ('ผู้ดูแลระบบ', 'Administrator', '系统管理员'),
  // ---------- หน้าแรก เพิ่มเติม ----------
  'home.explore': ('สำรวจภูเก็ต', 'Explore Phuket', '探索普吉'),
  'home.exploreSub': (
    'ค้นพบเสน่ห์ชุมชนท้องถิ่นที่ไม่มีในคู่มือทั่วไป',
    'Discover local communities beyond the usual guidebooks',
    '发现旅游指南之外的本地社区'
  ),
  'stat.communities': ('ชุมชน', 'Communities', '社区'),
  'stat.places': ('สถานที่', 'Places', '景点'),
  'stat.activities': ('กิจกรรม', 'Activities', '活动'),
  // ---------- ชุมชนทั้งหมด เพิ่มเติม ----------
  'filter.all': ('ทั้งหมด', 'All', '全部'),
  'communities.searchHint': (
    'ค้นหาชุมชน...',
    'Search communities...',
    '搜索社区...'
  ),
  'communities.category': ('หมวด', 'Category', '分类'),
  'communities.emptyHint': (
    'ลองเปลี่ยนอำเภอหรือคำค้นหาดูครับ',
    'Try another district or keyword',
    '请尝试其他区域或关键词'
  ),
  // ---------- รายละเอียดชุมชน ----------
  'detail.emptyCategory': (
    'ยังไม่มีรายการในหมวดนี้',
    'No items in this category yet',
    '此分类暂无项目'
  ),
  'detail.reviews': ('รีวิวจากผู้ที่เคยไป', 'Reviews from visitors', '游客评价'),
  'detail.pickActivity': (
    'เลือกรายการที่ต้องการจอง',
    'Choose an item to book',
    '选择要预订的项目'
  ),
  // ---------- การจอง ----------
  'book.title': ('จองกิจกรรม', 'Book activity', '预订活动'),
  'book.perPerson': ('คน', 'person', '人'),
  'book.pickDate': ('เลือกวันที่จอง', 'Select booking date', '选择预订日期'),
  'book.pickTime': ('เลือกเวลา', 'Select time', '选择时间'),
  'book.people': ('จำนวนผู้เข้าร่วม', 'Number of people', '参加人数'),
  'book.guestInfo': ('ข้อมูลผู้จอง', 'Guest information', '预订人信息'),
  'book.guestName': ('ชื่อ-นามสกุล', 'Full name', '姓名'),
  'book.guestPhone': ('เบอร์โทรติดต่อ', 'Contact phone', '联系电话'),
  'book.note': (
    'หมายเหตุถึงชุมชน เช่น แพ้อาหาร มีเด็กเล็ก (ไม่บังคับ)',
    'Note to the host, e.g. allergies or small children (optional)',
    '给社区的备注，如过敏、携带儿童（选填）'
  ),
  'book.payOnSite': (
    'ชำระเงินกับชุมชนโดยตรงในวันเดินทาง',
    'Pay the host directly on the day of your visit',
    '出行当天直接向社区付款'
  ),
  'book.submit': ('ยืนยันการจอง', 'Confirm booking', '确认预订'),
  'book.errName': ('กรอกชื่อผู้จอง', 'Enter the guest name', '请输入预订人姓名'),
  'book.errPhone': ('กรอกเบอร์โทรให้ครบ', 'Enter a complete phone number', '请输入完整电话号码'),
  'book.added': ('เพิ่มเข้าแผนแล้ว', 'Added to your trip', '已加入行程'),
  'book.date': ('วันที่', 'Date', '日期'),
  'book.time': ('เวลา', 'Time', '时间'),
  'book.count': ('จำนวน', 'People', '人数'),
  'book.guest': ('ผู้จอง', 'Guest', '预订人'),
  'book.total': ('ยอดรวม', 'Total', '合计'),
  'book.more': ('จองเพิ่ม', 'Book more', '继续预订'),
  'book.viewTrip': ('ดูแผนทริป', 'View trip', '查看行程'),
  'book.ok': ('ตกลง', 'OK', '确定'),
  // ---------- แผนทริป ----------
  'trip.title': ('🧳 แผนทริปของฉัน', '🧳 My trips', '🧳 我的行程'),
  'trip.plans': ('แผน', 'plans', '个行程'),
  'trip.budget': ('งบประมาณรวม', 'Total budget', '总预算'),
  'trip.upcoming': ('กำลังจะถึง', 'Upcoming', '即将出行'),
  'trip.past': ('ผ่านมาแล้ว', 'Past', '已结束'),
  'trip.noUpcoming': ('ยังไม่มีทริปที่กำลังจะถึง', 'No upcoming trips', '暂无即将出行的行程'),
  'trip.noPast': ('ยังไม่มีทริปที่ผ่านมา', 'No past trips', '暂无已结束的行程'),
  'trip.empty': ('ยังไม่มีแผนทริป', 'No trips yet', '还没有行程'),
  'trip.emptyHint': (
    'เลือกชุมชนแล้วจองกิจกรรมที่สนใจ',
    'Pick a community and book an activity',
    '选择社区并预订感兴趣的活动'
  ),
  'trip.explore': ('สำรวจชุมชน', 'Explore communities', '浏览社区'),
  'trip.people': ('คน', 'people', '人'),
  'trip.items': ('รายการ', 'items', '个项目'),
  'trip.days': ('วัน', 'days', '天'),
  'trip.itemList': ('รายการในแผน', 'Trip items', '行程项目'),
  'trip.swipeToDelete': ('ปัดซ้ายเพื่อลบ', 'Swipe left to remove', '左滑删除'),
  'trip.addItem': ('เพิ่มกิจกรรม / บริการ', 'Add activity or service', '添加活动或服务'),
  'trip.grandTotal': ('ยอดรวมทั้งหมด', 'Grand total', '总计'),
  'trip.autoTotal': (
    'คำนวณอัตโนมัติจากรายการในแผน',
    'Calculated from the items above',
    '根据上方项目自动计算'
  ),
  'trip.removed': ('ลบออกจากแผนแล้ว', 'Removed from your trip', '已从行程中移除'),
  'trip.cancelled': ('ยกเลิกการจองแล้ว', 'Booking cancelled', '预订已取消'),
  'trip.confirmed': ('ชุมชนยืนยันการจองแล้ว', 'The host confirmed your booking', '社区已确认您的预订'),
  'trip.waiting': ('รอชุมชนยืนยัน', 'Waiting for host confirmation', '等待社区确认'),
  'trip.sentTo': ('ส่งให้', 'Sent to', '已发送给'),
  'trip.ask': ('สอบถาม', 'Ask', '咨询'),
  'trip.cancelBooking': ('ยกเลิกการจอง', 'Cancel booking', '取消预订'),
  'trip.cancelConfirm': (
    'ชุมชนจะเห็นว่าคุณยกเลิกแล้ว',
    'The host will see that you cancelled',
    '社区将看到您已取消'
  ),
  'trip.keepBooking': ('ไม่ยกเลิก', 'Keep booking', '不取消'),
  'trip.cancelFailed': (
    'ยกเลิกไม่สำเร็จ ลองใหม่อีกครั้ง',
    'Could not cancel. Please try again',
    '取消失败，请重试'
  ),
  // ---------- แชท ----------
  'chat.title': ('แชท', 'Chat', '聊天'),
  'chat.subOwner': (
    'ข้อความจากนักท่องเที่ยวถึงชุมชนของคุณ',
    'Messages from travellers to your community',
    '游客发给您社区的消息'
  ),
  'chat.subNone': (
    'ยังไม่ได้เริ่มคุยกับชุมชนใด',
    'You have not chatted with any community yet',
    '您还没有与任何社区聊天'
  ),
  'chat.rooms': ('ห้องสนทนา', 'conversations', '个对话'),
  'chat.emptyTitle': ('ยังไม่มีห้องแชท', 'No chats yet', '暂无聊天'),
  'chat.emptyOwner': (
    'เมื่อได้รับมอบหมายชุมชนแล้ว ห้องแชทจะขึ้นที่นี่',
    'Chats will appear here once you are assigned a community',
    '分配社区后，聊天会显示在这里'
  ),
  'chat.emptyGuest': (
    'เปิดหน้าชุมชนที่สนใจแล้วกดปุ่ม "คุยกับชุมชน"\nห้องแชทจะมาแสดงที่นี่',
    'Open a community you like and tap "Chat with host".\nYour chats will appear here',
    '打开感兴趣的社区并点击"联系社区"\n聊天会显示在这里'
  ),
  'chat.goCommunities': ('ไปหน้าชุมชน', 'Browse communities', '浏览社区'),
  // ---------- โปรไฟล์ เพิ่มเติม ----------
  'profile.accountSection': ('บัญชี', 'Account', '账号'),
  'profile.otherSection': ('อื่นๆ', 'Other', '其他'),
  'profile.dangerSection': ('เขตอันตราย', 'Danger zone', '危险区域'),
  'profile.on': ('เปิด', 'On', '开启'),
  'profile.off': ('ปิด', 'Off', '关闭'),
  'profile.changeable': ('เปลี่ยนได้', 'Change', '可更改'),
  'profile.termsBody': (
    'การจองผ่าน Pukgo เป็นการนัดหมายกับชุมชนโดยตรง การชำระเงินเกิดขึ้นในวันเดินทาง '
        'กรุณาแจ้งยกเลิกล่วงหน้าอย่างน้อย 24 ชั่วโมง เพื่อให้ชุมชนเตรียมงานได้ทัน',
    'Bookings made through Pukgo are arranged directly with the community, and payment is made on the day of the trip. '
        'Please cancel at least 24 hours in advance so the community has time to prepare.',
    '通过 Pukgo 预订即与社区直接约定，费用在出行当天支付。'
        '如需取消，请至少提前 24 小时通知，以便社区做好准备。'
  ),
  'profile.deleteHint': (
    'ลบบัญชีและข้อมูลทั้งหมดของคุณถาวร กู้คืนไม่ได้',
    'Permanently deletes your account and all your data. This cannot be undone',
    '永久删除您的账号及所有数据，无法恢复'
  ),
  'profile.fullName': ('ชื่อ-นามสกุล', 'Full name', '姓名'),
  'profile.email': ('อีเมล', 'Email', '邮箱'),
  'profile.saved': ('บันทึกข้อมูลแล้ว', 'Saved', '已保存'),
  'profile.notifyTitle': (
    'รับแจ้งเตือนจากชุมชน',
    'Notifications from communities',
    '接收社区通知'
  ),
  'profile.notifySub': (
    'ข้อความใหม่และการยืนยันการจอง',
    'New messages and booking confirmations',
    '新消息和预订确认'
  ),
  'profile.chooseLang': ('เลือกภาษา', 'Choose language', '选择语言'),
  'profile.cookieResetTitle': ('ตั้งค่าคุกกี้ใหม่', 'Reset cookie settings', '重新设置 Cookie'),
  'profile.cookieResetBody': (
    'ระบบจะลบการยินยอมที่บันทึกไว้ และแสดงแบนเนอร์ให้เลือกใหม่เมื่อเปิดแอปครั้งถัดไป',
    'Your saved consent will be cleared and the banner will ask you again next time you open the app',
    '系统将清除已保存的同意设置，下次打开应用时会再次询问'
  ),
  'profile.cookieResetDone': (
    'ล้างการยินยอมแล้ว ระบบจะถามใหม่เมื่อเปิดแอปครั้งถัดไป',
    'Consent cleared. You will be asked again next time you open the app',
    '已清除同意设置，下次打开应用时会再次询问'
  ),
  'profile.cookieResetBtn': ('ล้างการยินยอม', 'Clear consent', '清除同意'),
  'profile.logoutTitle': ('ออกจากระบบ?', 'Sign out?', '退出登录？'),
  'profile.logoutBody': (
    'แผนทริปที่ยังไม่ยืนยันจะหายไป',
    'Trip plans that are not confirmed will be lost',
    '未确认的行程计划将会丢失'
  ),
  'profile.deleteTitle': ('ลบบัญชีถาวร?', 'Delete account permanently?', '永久删除账号？'),
  'profile.deleteBody': (
    'ข้อมูลทั้งหมดของคุณ รวมถึงแผนทริป รีวิว และข้อความ จะถูกลบและกู้คืนไม่ได้\n'
        'หากคุณดูแลชุมชนอยู่ ชุมชนจะยังอยู่แต่ไม่มีผู้ดูแล',
    'All your data, including trip plans, reviews and messages, will be deleted and cannot be recovered.\n'
        'If you manage a community, it will remain but without a host',
    '您的所有数据（包括行程计划、评价和消息）将被删除且无法恢复。\n'
        '如果您负责某个社区，该社区会保留，但将没有负责人'
  ),
  'profile.deleteBtn': ('ลบบัญชี', 'Delete', '删除'),
  'profile.deleteFail': (
    'ลบบัญชีไม่สำเร็จ ลองใหม่อีกครั้ง',
    'Could not delete the account. Please try again',
    '删除账号失败，请重试'
  ),
  'profile.deleteDone': ('ลบบัญชีเรียบร้อยแล้ว', 'Account deleted', '账号已删除'),
  // ---------- สมัครสมาชิก เพิ่มเติม ----------
  'reg.idPhone': ('หมายเลขโทรศัพท์', 'phone number', '电话号码'),
  'reg.idEmail': ('อีเมล', 'email', '邮箱'),
  'reg.pdpaText': (
    'ข้าพเจ้ายินยอมให้ Pukgo เก็บและใช้{id} ชื่อ-นามสกุล และข้อมูลการจองของข้าพเจ้า '
        'เพื่อใช้ยืนยันตัวตนในการเข้าสู่ระบบ แจ้งผลการจอง และส่งต่อให้ชุมชนที่ข้าพเจ้าจองเพื่อเตรียมการรองรับ '
        'โดยจะไม่นำไปใช้เพื่อการโฆษณาหรือเปิดเผยแก่บุคคลภายนอก',
    'I agree that Pukgo may collect and use my {id}, full name and booking details '
        'to verify my identity when signing in, notify me about bookings, and share them with the community I book '
        'so they can prepare. They will not be used for advertising or disclosed to third parties.',
    '本人同意 Pukgo 收集并使用本人的{id}、姓名和预订信息，'
        '用于登录时验证身份、通知预订结果，以及转交给本人预订的社区以便做好接待准备。'
        '这些信息不会用于广告，也不会向第三方披露。'
  ),
  'reg.alreadyBody': (
    '{id} เคยสมัครสมาชิกไว้แล้ว\nไม่ต้องสมัครใหม่ กดเข้าสู่ระบบด้วยรหัสผ่านเดิมได้เลย',
    '{id} is already registered.\nNo need to sign up again, just sign in with your existing password',
    '{id} 已经注册过了。\n无需重新注册，直接用原来的密码登录即可'
  ),
  // ---------- คุกกี้ ----------
  'cookie.title': ('เว็บไซต์นี้ใช้คุกกี้', 'This site uses cookies', '本网站使用 Cookie'),
  'cookie.body': (
    'เราใช้คุกกี้ที่จำเป็นเพื่อให้ระบบเข้าสู่ระบบและการจองทำงานได้ '
        'และใช้คุกกี้เพื่อการวิเคราะห์การใช้งานเพื่อปรับปรุงบริการ '
        'คุณเลือกได้ว่าจะยอมรับส่วนที่ไม่จำเป็นหรือไม่',
    'We use essential cookies so sign-in and bookings work, '
        'and analytics cookies to improve the service. '
        'You can choose whether to accept the optional ones.',
    '我们使用必要的 Cookie 以确保登录和预订功能正常，'
        '并使用分析 Cookie 来改进服务。'
        '您可以选择是否接受非必要的 Cookie。'
  ),
  'cookie.necessary': ('คุกกี้ที่จำเป็น', 'Essential cookies', '必要 Cookie'),
  'cookie.necessaryDetail': (
    'จดจำสถานะการเข้าสู่ระบบและความปลอดภัย ปิดไม่ได้',
    'Remember your sign-in and keep things secure. Always on',
    '记住登录状态并保障安全，无法关闭'
  ),
  'cookie.analytics': ('คุกกี้เพื่อการวิเคราะห์', 'Analytics cookies', '分析 Cookie'),
  'cookie.analyticsDetail': (
    'นับจำนวนการเข้าชมแบบไม่ระบุตัวตน เพื่อปรับปรุงแอป',
    'Count visits anonymously to improve the app',
    '匿名统计访问量，用于改进应用'
  ),
  'cookie.hide': ('ซ่อนรายละเอียด', 'Hide details', '隐藏详情'),
  'cookie.settings': ('ตั้งค่า', 'Settings', '设置'),
  'cookie.necessaryOnly': ('ใช้เฉพาะที่จำเป็น', 'Essential only', '仅必要'),
  'cookie.save': ('บันทึกการตั้งค่า', 'Save settings', '保存设置'),
  'cookie.acceptAll': ('ยอมรับทั้งหมด', 'Accept all', '全部接受'),
  // ---------- นโยบายความเป็นส่วนตัว ----------
  'privacy.law': (
    'ตามพระราชบัญญัติคุ้มครองข้อมูลส่วนบุคคล พ.ศ. 2562',
    'Under Thailand\'s Personal Data Protection Act B.E. 2562 (2019)',
    '依据泰国《个人数据保护法》（2019 年）'
  ),
  // ---------- แถบนำทาง ----------
  'nav.backHome': ('กลับหน้าแรก', 'Back to home', '返回首页'),
  // ---------- รีวิว ----------
  'review.titlePrefix': ('รีวิว', 'Reviews · ', '评价 · '),
  'review.count': ('รีวิว', 'reviews', '条评价'),
  'review.write': ('เขียนรีวิวของคุณ', 'Write a review', '写评价'),
  'review.empty': (
    'ยังไม่มีรีวิว มาเป็นคนแรกกันครับ',
    'No reviews yet. Be the first to write one',
    '暂无评价，快来写第一条吧'
  ),
  'review.rate': ('ให้คะแนนความพึงพอใจ', 'Rate your experience', '为您的体验打分'),
  'review.hint': (
    'เล่าประสบการณ์ของคุณให้นักท่องเที่ยวคนอื่นฟัง...',
    'Tell other travellers about your experience...',
    '和其他游客分享您的体验...'
  ),
  'review.submit': ('ส่งรีวิว', 'Submit review', '提交评价'),
  'review.errEmpty': ('กรุณาเขียนรีวิวก่อนส่ง', 'Please write your review first', '请先填写评价内容'),
  'review.thanks': ('ขอบคุณสำหรับรีวิวครับ', 'Thanks for your review', '感谢您的评价'),
  // ---------- ห้องแชท ----------
  'chat.autoTranslate': ('แปลภาษาอัตโนมัติ', 'Auto-translate', '自动翻译'),
  'chat.emptyRoomOwner': ('ยังไม่มีข้อความในห้องนี้', 'No messages in this chat yet', '此对话暂无消息'),
  'chat.emptyRoomGuest': (
    'ยังไม่มีข้อความ ทักทายชุมชนได้เลยครับ',
    'No messages yet. Say hello to the community',
    '暂无消息，和社区打个招呼吧'
  ),
  'chat.inputHint': ('พิมพ์ข้อความ...', 'Type a message...', '输入消息...'),
  'chat.today': ('วันนี้', 'Today', '今天'),
  'chat.yesterday': ('เมื่อวาน', 'Yesterday', '昨天'),
  'chat.sendFailed': ('ส่งข้อความไม่สำเร็จ', 'Message not sent', '消息发送失败'),
  // ---------- แผนที่ ----------
  'map.section': ('แผนที่และการเดินทาง', 'Map & directions', '地图与交通'),
  'map.fullscreen': ('ดูเต็มจอ', 'Full screen', '全屏查看'),
  'map.navigate': ('นำทาง', 'Directions', '导航'),
  'map.details': ('ดูรายละเอียด', 'View details', '查看详情'),
  'map.allCommunities': ('ชุมชนในภูเก็ต {n} แห่ง', '{n} communities in Phuket', '普吉共 {n} 个社区'),
  'map.distanceM': ('ห่างจากคุณ {n} ม.', '{n} m from you', '距您 {n} 米'),
  'map.distanceKm': ('ห่างจากคุณ {n} กม.', '{n} km from you', '距您 {n} 公里'),
  'map.errService': (
    'กรุณาเปิดบริการตำแหน่งของเครื่องก่อน',
    'Please turn on location services first',
    '请先开启设备的定位服务'
  ),
  'map.errPermission': (
    'แอปยังไม่ได้รับอนุญาตให้เข้าถึงตำแหน่ง',
    'The app does not have permission to access your location',
    '应用尚未获得定位权限'
  ),
  // ---------- สถานะทริป ----------
  'trip.statusConfirmed': ('ชุมชนยืนยันแล้ว', 'Confirmed', '已确认'),
  'trip.statusCancelled': ('ยกเลิกแล้ว', 'Cancelled', '已取消'),
  'trip.statusEmpty': ('ยังไม่มีรายการ', 'No items yet', '暂无项目'),
  'trip.noDate': ('ยังไม่ระบุวัน', 'No date yet', '未定日期'),
  'trip.autoTitle': ('ทริป{name}', 'Trip to {name}', '{name}之旅'),
  'trip.saveFailed': (
    'บันทึกการจองไม่สำเร็จ ตรวจการเชื่อมต่อแล้วลองใหม่',
    'Could not save the booking. Check your connection and try again',
    '预订保存失败，请检查网络后重试'
  ),
  // ---------- เข้าสู่ระบบ เพิ่มเติม ----------
  'login.notFoundBody': (
    'ไม่พบบัญชีของ {email} ในระบบ\nกรุณาสมัครสมาชิกก่อนเข้าสู่ระบบ',
    'No account found for {email}.\nPlease sign up before signing in',
    '系统中没有 {email} 的账号。\n请先注册再登录'
  ),
  'login.confirmEmail': (
    'กรุณายืนยันอีเมลก่อนเข้าสู่ระบบ',
    'Please confirm your email before signing in',
    '请先验证邮箱再登录'
  ),
  'common.networkError': (
    'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง',
    'Could not reach the server. Please try again',
    '无法连接服务器，请重试'
  ),
};