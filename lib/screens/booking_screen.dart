import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../services/app_language.dart';
import '../widgets/common.dart';
import 'trip_detail_screen.dart';

/// หน้าจองกิจกรรม — เลือกวัน (ปฏิทิน) เวลา (วงล้อหมุน) จำนวนคน และข้อมูลผู้จอง
class BookingScreen extends StatefulWidget {
  final Community community;
  final Activity activity;
  const BookingScreen({
    super.key,
    required this.community,
    required this.activity,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  /// จองล่วงหน้าได้ตั้งแต่พรุ่งนี้ ถึง 90 วันข้างหน้า
  final DateTime _firstDate =
      DateUtils.dateOnly(DateTime.now().add(const Duration(days: 1)));
  final DateTime _lastDate =
      DateUtils.dateOnly(DateTime.now().add(const Duration(days: 90)));

  late DateTime _selectedDate = _firstDate;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  int _people = 2;

  late final _nameCtrl = TextEditingController(text: appState.userName);
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _nameError;
  String? _phoneError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _total => widget.activity.price * _people;

  /// เปิดปฏิทินให้เลือกวัน
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _firstDate,
      lastDate: _lastDate,
      helpText: tr('book.pickDate'),
      cancelText: tr('common.cancel'),
      confirmText: tr('book.ok'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.teal,
                onPrimary: Colors.white,
                surface: AppColors.card,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  /// เปิดวงล้อหมุนเลือกเวลา
  Future<void> _pickTime() async {
    var temp = _selectedTime;
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 300,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(tr('common.cancel'),
                          style: AppText.body
                              .copyWith(color: AppColors.textMuted)),
                    ),
                    Expanded(
                      child: Text(tr('book.pickTime'),
                          textAlign: TextAlign.center, style: AppText.h3),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _selectedTime = temp);
                        Navigator.of(ctx).pop();
                      },
                      child: Text(tr('book.ok'),
                          style: AppText.body.copyWith(color: AppColors.teal)),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE3EBEB)),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: true,
                  minuteInterval: 5,
                  initialDateTime: DateTime(
                    _selectedDate.year,
                    _selectedDate.month,
                    _selectedDate.day,
                    _selectedTime.hour,
                    _selectedTime.minute,
                  ),
                  onDateTimeChanged: (d) =>
                      temp = TimeOfDay(hour: d.hour, minute: d.minute),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirm() async {
    setState(() {
      _nameError = _nameCtrl.text.trim().isEmpty ? tr('book.errName') : null;
      final phone = _phoneCtrl.text.trim();
      _phoneError = phone.length < 9 ? tr('book.errPhone') : null;
    });
    if (_nameError != null || _phoneError != null) return;

    // บันทึกลงแผนทริปจริง แล้วให้ชุมชนตอบกลับในแชท
    final plan = await appState.addBooking(
      community: widget.community,
      activity: widget.activity,
      date: _selectedDate,
      time: _selectedTime,
      people: _people,
      note: _noteCtrl.text.trim(),
    );
    if (!mounted) return;

    // บันทึกลงฐานข้อมูลไม่สำเร็จ ต้องบอกผู้ใช้ ไม่ใช่ทำเหมือนจองสำเร็จ
    if (appState.bookingError != null) {
      final message = appState.bookingError!;
      appState.bookingError = null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          duration: const Duration(seconds: 6),
          content: Text(message),
        ),
      );
    }

    appState.notifyCommunityOfBooking(
      community: widget.community,
      activity: widget.activity,
      date: _selectedDate,
      time: _selectedTime,
      people: _people,
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: AppSpacing.sm),
            Text(tr('book.added'), style: AppText.h3),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.activity.displayName, style: AppText.body),
            const SizedBox(height: AppSpacing.sm),
            _summaryLine(tr('book.date'), formatThaiDate(_selectedDate)),
            _summaryLine(tr('book.time'), formatTime(_selectedTime)),
            _summaryLine(tr('book.count'), '$_people ${tr('book.perPerson')}'),
            _summaryLine(tr('book.guest'), _nameCtrl.text.trim()),
            _summaryLine(tr('book.total'), '฿$_total'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              // กลับไปหน้าชุมชนเพื่อจองรายการอื่นต่อ
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(tr('book.more'),
                style: AppText.body.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
              // เด้งไปหน้ารายละเอียดแผนทันที
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => TripDetailScreen(plan: plan)),
              );
            },
            child:
                Text(tr('book.viewTrip'), style: AppText.body.copyWith(color: AppColors.teal)),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          children: [
            SizedBox(
              width: 70,
              child: Text(label,
                  style: AppText.caption.copyWith(color: AppColors.textMuted)),
            ),
            Expanded(child: Text(value, style: AppText.caption)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm, AppSpacing.xxl * 1.4, AppSpacing.xl, AppSpacing.xl),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('book.title'),
                          style: AppText.h1.copyWith(color: Colors.white)),
                      Text(widget.community.displayName,
                          style: AppText.caption.copyWith(color: AppColors.aqua)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      ActivityThumb(
                          icon: a.icon,
                          imageUrl: a.imageUrl,
                          fallbackUrl: widget.community.imageUrl,
                          size: 56),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.displayName, style: AppText.h3),
                            Text(a.displayNote,
                                style: AppText.caption
                                    .copyWith(color: AppColors.textLight)),
                          ],
                        ),
                      ),
                      Text('฿${a.price}/${tr('book.perPerson')}',
                          style: AppText.body.copyWith(color: AppColors.teal)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                _label(tr('book.pickDate')),
                _pickerField(
                  icon: Icons.calendar_today,
                  text: formatThaiDate(_selectedDate),
                  onTap: _pickDate,
                ),
                const SizedBox(height: AppSpacing.lg),

                _label(tr('book.pickTime')),
                _pickerField(
                  icon: Icons.access_time,
                  text: formatTime(_selectedTime),
                  onTap: _pickTime,
                ),
                const SizedBox(height: AppSpacing.lg),

                _label(tr('book.people')),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      const Icon(Icons.group_outlined,
                          size: 18, color: AppColors.teal),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                          child: Text('$_people ${tr('book.perPerson')}', style: AppText.bodyRegular)),
                      IconButton(
                        onPressed:
                            _people > 1 ? () => setState(() => _people--) : null,
                        icon: const Icon(Icons.remove_circle_outline),
                        color: AppColors.teal,
                      ),
                      IconButton(
                        onPressed: _people < 20
                            ? () => setState(() => _people++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                        color: AppColors.teal,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                Text(tr('book.guestInfo'), style: AppText.h3),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _nameCtrl,
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: tr('book.guestName'),
                    errorText: _nameError,
                    prefixIcon: const Icon(Icons.person_outline,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: tr('book.guestPhone'),
                    errorText: _phoneError,
                    prefixIcon: const Icon(Icons.phone_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: tr('book.note'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.sand,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text(formatThaiDate(_selectedDate),
                                  style: AppText.caption
                                      .copyWith(color: AppColors.textLight))),
                          Text(formatTime(_selectedTime),
                              style: AppText.caption
                                  .copyWith(color: AppColors.textLight)),
                        ],
                      ),
                      const Divider(
                          height: AppSpacing.lg, color: Color(0x22D4A017)),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr('book.total'), style: AppText.body),
                                Text('฿${a.price} × $_people ${tr('book.perPerson')}',
                                    style: AppText.hint
                                        .copyWith(color: AppColors.textLight)),
                              ],
                            ),
                          ),
                          Text('฿$_total',
                              style: AppText.h2.copyWith(color: AppColors.teal)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(tr('book.payOnSite'),
                    textAlign: TextAlign.center,
                    style: AppText.hint.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: Color(0xFFE3EBEB))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr('book.total'),
                          style:
                              AppText.hint.copyWith(color: AppColors.textMuted)),
                      Text('฿$_total',
                          style: AppText.h3.copyWith(color: AppColors.teal)),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: PrimaryButton(
                        label: tr('book.submit'), onPressed: _confirm),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ช่องที่กดแล้วเปิดตัวเลือก หน้าตาเหมือนช่องกรอกอื่น
  Widget _pickerField({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md + 2),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: const Color(0xFFE3EBEB)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.teal),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(text, style: AppText.bodyRegular)),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.teal),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(text, style: AppText.body),
      );
}