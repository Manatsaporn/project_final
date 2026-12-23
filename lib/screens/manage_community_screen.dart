import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../services/supabase_service.dart';
import '../widgets/common.dart';
import '../widgets/community_map.dart';
import 'community_detail_screen.dart';
import 'map_screen.dart';

/// เลือกรูปจากเครื่องแล้วอัปโหลดขึ้น Supabase Storage คืนลิงก์สาธารณะ
/// คืน null ถ้าผู้ใช้กดยกเลิกหรืออัปโหลดไม่สำเร็จ
Future<String?> pickAndUploadImage(
  BuildContext context, {
  required String folder,
}) async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 80,
  );
  if (picked == null) return null;

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('กำลังอัปโหลดรูป...')),
    );
  }

  try {
    final bytes = await picked.readAsBytes();
    return await SupabaseService.uploadImage(
      bytes: bytes,
      folder: folder,
      fileName: picked.name,
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('อัปโหลดรูปไม่สำเร็จ ลองใหม่อีกครั้ง')),
      );
    }
    return null;
  }
}

/// หน้าสำหรับผู้นำชุมชน ใช้เพิ่มชุมชนของตัวเองและเพิ่มกิจกรรมในชุมชนนั้น
class ManageCommunityScreen extends StatelessWidget {
  /// ซ่อนปุ่มย้อนกลับเมื่อใช้เป็นแท็บ เพราะไม่มีหน้าก่อนหน้าให้กลับไป
  final bool showBackButton;

  const ManageCommunityScreen({super.key, this.showBackButton = true});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final mine = appState.myCommunities;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(context, mine.length),
              Expanded(
                child: mine.isEmpty
                    ? _emptyState(context)
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        children: [
                          for (final c in mine) _communityCard(context, c),
                          const SizedBox(height: AppSpacing.lg),
                          // หนึ่งบัญชีดูแลได้หนึ่งชุมชน จึงไม่มีปุ่มเพิ่มอีก
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.aquaLight,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline,
                                    size: 18, color: AppColors.teal),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'หนึ่งบัญชีผู้ดูแลรับผิดชอบหนึ่งชุมชน '
                                    'หากต้องการดูแลชุมชนอื่น กรุณาสมัครบัญชีใหม่',
                                    style: AppText.hint
                                        .copyWith(color: AppColors.teal),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.xxl * 1.6, AppSpacing.xl, AppSpacing.xl),
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBackButton) ...[
            IconButton(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text('จัดการชุมชนของฉัน',
              style: AppText.h1.copyWith(color: Colors.white)),
          Text(
              count == 0
                  ? 'ยังไม่มีชุมชนในความดูแล'
                  : 'หนึ่งบัญชีต่อหนึ่งชุมชน',
              style: AppText.caption.copyWith(color: AppColors.aqua)),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏘️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: AppSpacing.md),
            Text('ยังไม่มีชุมชนของคุณ', style: AppText.h3),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'สร้างชุมชนเพื่อเริ่มลงกิจกรรม ที่พัก และบริการ\n'
              'ให้นักท่องเที่ยวจองได้ (หนึ่งบัญชีสร้างได้หนึ่งชุมชน)',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.textLight),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: 'สร้างชุมชนของฉัน',
              icon: Icons.add,
              onPressed: () => _addCommunity(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _communityCard(BuildContext context, Community c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // รูปปกชุมชน แตะเพื่อเปลี่ยน
            Stack(
              children: [
                GradientCover(
                    gradient: c.cover,
                    imageUrl: c.imageUrl,
                    height: 130,
                    radius: AppRadius.md),
                Positioned(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      onTap: () async {
                        final url = await pickAndUploadImage(context,
                            folder: 'communities');
                        if (url != null) {
                          await appState.setCommunityCover(c.id, url);
                        }
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: 6),
                        child: Row(
                          children: [
                            Icon(Icons.photo_camera_outlined,
                                size: 16, color: AppColors.teal),
                            SizedBox(width: 4),
                            Text('เปลี่ยนรูปปก',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.teal)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.nameTh, style: AppText.h3),
                      Text('📍 ${c.district}',
                          style: AppText.hint
                              .copyWith(color: AppColors.textLight)),
                      statusBadge(c.status, reason: c.rejectReason),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'แก้ไขข้อมูลชุมชน',
                  icon: const Icon(Icons.edit_outlined,
                      size: 20, color: AppColors.teal),
                  onPressed: () => _editCommunity(context, c),
                ),
                IconButton(
                  tooltip: 'ดูบนแผนที่',
                  icon: const Icon(Icons.map_outlined,
                      size: 20, color: AppColors.teal),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => MapScreen(focus: c)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CommunityDetailScreen(community: c),
                    ),
                  ),
                  child: Text('ดูหน้าชุมชน',
                      style: AppText.hint.copyWith(color: AppColors.teal)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('มีทั้งหมด ${c.activities.length} รายการ',
                style: AppText.caption.copyWith(color: AppColors.textLight)),
            const SizedBox(height: AppSpacing.md),
            if (c.activities.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.aquaLight,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text('ยังไม่มีรายการ กดปุ่มด้านล่างเพื่อเพิ่มรายการแรก',
                    style: AppText.hint.copyWith(color: AppColors.teal)),
              )
            else
              for (final tab in kTabs)
                if (c.byCategory(tab).isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(tab,
                        style: AppText.hint
                            .copyWith(color: AppColors.textMuted)),
                  ),
                  for (final a in c.byCategory(tab))
                    _activityRow(context, c, a),
                  const SizedBox(height: AppSpacing.sm),
                ],
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: 'เพิ่มรายการในชุมชนนี้',
              icon: Icons.add,
              onPressed: () => _addActivity(context, c),
            ),
          ],
        ),
      ),
    );
  }

  /// ป้ายบอกสถานะการอนุมัติ
  static Widget statusBadge(String status, {String reason = ''}) {
    if (status == 'approved') return const SizedBox.shrink();

    final rejected = status == 'rejected';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: rejected
              ? const Color(0xFFFDE8E8)
              : const Color(0xFFFFF4E0),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          rejected
              ? '❌ ถูกปฏิเสธ${reason.isEmpty ? '' : ' · $reason'}'
              : '⏳ รออนุมัติจากผู้ดูแลระบบ',
          style: AppText.hint.copyWith(
            color: rejected ? AppColors.danger : AppColors.gold,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _activityRow(BuildContext context, Community c, Activity a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          ActivityThumb(icon: a.icon, imageUrl: a.imageUrl, size: 40),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.name, style: AppText.bodyRegular),
                Text(a.note,
                    style: AppText.hint.copyWith(color: AppColors.textMuted)),
                statusBadge(a.status, reason: a.rejectReason),
              ],
            ),
          ),
          Text(a.price == 0 ? 'ฟรี' : '฿${a.price}',
              style: AppText.caption.copyWith(
                  color: AppColors.teal, fontWeight: FontWeight.w700)),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                size: 18, color: AppColors.textMuted),
            onPressed: () => _confirmRemove(context, c, a),
          ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, Community c, Activity a) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text('ลบรายการนี้', style: AppText.h3),
        content: Text('ต้องการลบ "${a.name}" ออกจาก${c.nameTh} ใช่ไหม',
            style: AppText.bodyRegular.copyWith(color: AppColors.textLight)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('ยกเลิก',
                style: AppText.caption.copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              appState.removeActivity(c.id, a.id);
              Navigator.of(dialogContext).pop();
            },
            child: Text('ลบ',
                style: AppText.caption.copyWith(
                    color: AppColors.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ---------- ฟอร์มสร้างชุมชน ----------

  void _addCommunity(BuildContext context) {
    final nameThCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var district = 'อ.เมืองภูเก็ต';
    final themes = <String>{};
    String? nameError;
    // พิกัดจุดนัดพบ เริ่มที่กึ่งกลางอำเภอ ผู้นำชุมชนแตะบนแผนที่เพื่อย้ายหมุดได้
    var pin = LatLng(kDistrictCenters['อ.เมืองภูเก็ต']!.$1,
        kDistrictCenters['อ.เมืองภูเก็ต']!.$2);
    final mapController = MapController();
    var coverUrl = '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.xl,
            right: AppSpacing.xl,
            top: AppSpacing.xl,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('สร้างชุมชนใหม่', style: AppText.h2),
                const SizedBox(height: AppSpacing.lg),
                // รูปปกชุมชน
                GestureDetector(
                  onTap: () async {
                    final url = await pickAndUploadImage(sheetContext,
                        folder: 'communities');
                    if (url != null) setSheetState(() => coverUrl = url);
                  },
                  child: Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                          color: const Color(0xFFE3EBEB), width: 1.5),
                      image: coverUrl.isEmpty
                          ? null
                          : DecorationImage(
                              image: NetworkImage(coverUrl),
                              fit: BoxFit.cover),
                    ),
                    child: coverUrl.isNotEmpty
                        ? null
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_photo_alternate_outlined,
                                  size: 28, color: AppColors.teal),
                              const SizedBox(height: 4),
                              Text('แตะเพื่อเพิ่มรูปปกชุมชน',
                                  style: AppText.hint
                                      .copyWith(color: AppColors.textMuted)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: nameThCtrl,
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: 'ชื่อชุมชน (ภาษาไทย)',
                    errorText: nameError,
                    prefixIcon: const Icon(Icons.holiday_village_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: nameEnCtrl,
                  style: AppText.bodyRegular,
                  decoration: const InputDecoration(
                    hintText: 'ชื่อภาษาอังกฤษ (ไม่บังคับ)',
                    prefixIcon: Icon(Icons.language,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: district,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: AppColors.teal),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.place_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                  style: AppText.bodyRegular.copyWith(color: AppColors.text),
                  items: const [
                    DropdownMenuItem(
                        value: 'อ.เมืองภูเก็ต', child: Text('อ.เมืองภูเก็ต')),
                    DropdownMenuItem(value: 'อ.กะทู้', child: Text('อ.กะทู้')),
                    DropdownMenuItem(value: 'อ.ถลาง', child: Text('อ.ถลาง')),
                  ],
                  onChanged: (v) => setSheetState(() {
                    district = v!;
                    final center = kDistrictCenters[district]!;
                    pin = LatLng(center.$1, center.$2);
                    mapController.move(pin, 12);
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  style: AppText.bodyRegular,
                  decoration: const InputDecoration(
                    hintText: 'เล่าเรื่องราวของชุมชนสั้น ๆ',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('ปักหมุดจุดนัดพบ (แตะบนแผนที่)',
                    style:
                        AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(
                    height: 180,
                    child: FlutterMap(
                      mapController: mapController,
                      options: MapOptions(
                        initialCenter: pin,
                        initialZoom: 12,
                        onTap: (_, point) => setSheetState(() => pin = point),
                      ),
                      children: [
                        buildTileLayer(),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: pin,
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_on,
                                  color: AppColors.coral, size: 40),
                            ),
                          ],
                        ),
                        mapAttribution(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'พิกัด ${pin.latitude.toStringAsFixed(4)}, '
                  '${pin.longitude.toStringAsFixed(4)}',
                  style: AppText.hint.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('จุดเด่นของชุมชน',
                    style:
                        AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final cat in kCategories)
                      AppChip(
                        label: '${cat.$1} ${cat.$2}',
                        selected: themes.contains(cat.$2),
                        onTap: () => setSheetState(() {
                          themes.contains(cat.$2)
                              ? themes.remove(cat.$2)
                              : themes.add(cat.$2);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'สร้างชุมชน',
                  onPressed: () async {
                    final nameTh = nameThCtrl.text.trim();
                    if (nameTh.isEmpty) {
                      setSheetState(() => nameError = 'กรอกชื่อชุมชน');
                      return;
                    }
                    if (!appState.canAddCommunity) {
                      setSheetState(() =>
                          nameError = 'บัญชีนี้มีชุมชนในความดูแลแล้ว');
                      return;
                    }
                    final created = await appState.addCommunity(
                      nameTh: nameTh,
                      nameEn: nameEnCtrl.text.trim(),
                      district: district,
                      description: descCtrl.text.trim().isEmpty
                          ? 'ชุมชนท่องเที่ยวใน$district'
                          : descCtrl.text.trim(),
                      themes: themes.toList(),
                      lat: pin.latitude,
                      lng: pin.longitude,
                      imageUrl: coverUrl,
                    );
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('ส่ง$nameTh ให้ผู้ดูแลระบบตรวจแล้ว '
                            'จะแสดงในแอปเมื่อได้รับอนุมัติ'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- ฟอร์มแก้ไขข้อมูลชุมชน ----------

  void _editCommunity(BuildContext context, Community c) {
    final nameThCtrl = TextEditingController(text: c.nameTh);
    final nameEnCtrl = TextEditingController(text: c.nameEn);
    final descCtrl = TextEditingController(text: c.description);
    var district = kDistrictCenters.containsKey(c.district)
        ? c.district
        : 'อ.เมืองภูเก็ต';
    final themes = <String>{...c.themes};
    var pin = LatLng(c.lat, c.lng);
    final mapController = MapController();
    String? nameError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.xl,
            right: AppSpacing.xl,
            top: AppSpacing.xl,
            bottom:
                MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('แก้ไขข้อมูลชุมชน', style: AppText.h2),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: nameThCtrl,
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: 'ชื่อชุมชน (ภาษาไทย)',
                    errorText: nameError,
                    prefixIcon: const Icon(Icons.holiday_village_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: nameEnCtrl,
                  style: AppText.bodyRegular,
                  decoration: const InputDecoration(
                    hintText: 'ชื่อภาษาอังกฤษ',
                    prefixIcon: Icon(Icons.language,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: district,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: AppColors.teal),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.place_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                  style: AppText.bodyRegular.copyWith(color: AppColors.text),
                  items: const [
                    DropdownMenuItem(
                        value: 'อ.เมืองภูเก็ต', child: Text('อ.เมืองภูเก็ต')),
                    DropdownMenuItem(value: 'อ.กะทู้', child: Text('อ.กะทู้')),
                    DropdownMenuItem(value: 'อ.ถลาง', child: Text('อ.ถลาง')),
                  ],
                  onChanged: (v) => setSheetState(() => district = v!),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  style: AppText.bodyRegular,
                  decoration: const InputDecoration(
                    hintText: 'เล่าเรื่องราวของชุมชนสั้น ๆ',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('ย้ายหมุดจุดนัดพบ (แตะบนแผนที่)',
                    style:
                        AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(
                    height: 170,
                    child: FlutterMap(
                      mapController: mapController,
                      options: MapOptions(
                        initialCenter: pin,
                        initialZoom: 13,
                        onTap: (_, point) => setSheetState(() => pin = point),
                      ),
                      children: [
                        buildTileLayer(),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: pin,
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_on,
                                  color: AppColors.coral, size: 40),
                            ),
                          ],
                        ),
                        mapAttribution(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('จุดเด่นของชุมชน',
                    style:
                        AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final cat in kCategories)
                      AppChip(
                        label: '${cat.$1} ${cat.$2}',
                        selected: themes.contains(cat.$2),
                        onTap: () => setSheetState(() {
                          themes.contains(cat.$2)
                              ? themes.remove(cat.$2)
                              : themes.add(cat.$2);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'บันทึกการแก้ไข',
                  onPressed: () async {
                    final nameTh = nameThCtrl.text.trim();
                    if (nameTh.isEmpty) {
                      setSheetState(() => nameError = 'กรอกชื่อชุมชน');
                      return;
                    }
                    await appState.updateCommunity(
                      id: c.id,
                      nameTh: nameTh,
                      nameEn: nameEnCtrl.text.trim(),
                      district: district,
                      description: descCtrl.text.trim(),
                      themes: themes.toList(),
                      lat: pin.latitude,
                      lng: pin.longitude,
                    );
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('บันทึกการแก้ไขแล้ว')),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- ฟอร์มเพิ่มกิจกรรม ----------

  void _addActivity(BuildContext context, Community c) {
    final nameCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    var category = kTabs.first;
    var icon = '📍';
    var photoUrl = '';
    String? nameError;

    const iconChoices = [
      '📍', '⛵', '🌿', '🛶', '🏠', '🍲', '🏖️', '🚤',
      '🧺', '🌱', '🦪', '🏮', '⛏️', '🍜', '🛏️', '🎨',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.xl,
            right: AppSpacing.xl,
            top: AppSpacing.xl,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('เพิ่มรายการใน${c.nameTh}', style: AppText.h2),
                const SizedBox(height: AppSpacing.lg),
                // รูปของกิจกรรม
                GestureDetector(
                  onTap: () async {
                    final url = await pickAndUploadImage(sheetContext,
                        folder: 'activities');
                    if (url != null) setSheetState(() => photoUrl = url);
                  },
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                          color: const Color(0xFFE3EBEB), width: 1.5),
                      image: photoUrl.isEmpty
                          ? null
                          : DecorationImage(
                              image: NetworkImage(photoUrl),
                              fit: BoxFit.cover),
                    ),
                    child: photoUrl.isNotEmpty
                        ? null
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_photo_alternate_outlined,
                                  size: 26, color: AppColors.teal),
                              const SizedBox(height: 4),
                              Text('แตะเพื่อเพิ่มรูป (ไม่บังคับ)',
                                  style: AppText.hint
                                      .copyWith(color: AppColors.textMuted)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('ประเภท',
                    style:
                        AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final t in kTabs)
                      AppChip(
                        label: t,
                        selected: category == t,
                        onTap: () => setSheetState(() => category = t),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: nameCtrl,
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(
                    hintText: 'ชื่อรายการ เช่น ล่องเรือชมป่าโกงกาง',
                    errorText: nameError,
                    prefixIcon: const Icon(Icons.edit_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: noteCtrl,
                  style: AppText.bodyRegular,
                  decoration: const InputDecoration(
                    hintText: 'รายละเอียดสั้น ๆ เช่น 2 ชั่วโมง รวมไกด์',
                    prefixIcon: Icon(Icons.notes,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  style: AppText.bodyRegular,
                  decoration: const InputDecoration(
                    hintText: 'ราคาต่อคน (ใส่ 0 ถ้าฟรี)',
                    prefixIcon: Icon(Icons.payments_outlined,
                        size: 18, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('เลือกไอคอน',
                    style:
                        AppText.caption.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final e in iconChoices)
                      GestureDetector(
                        onTap: () => setSheetState(() => icon = e),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: icon == e
                                ? AppColors.aquaLight
                                : AppColors.bg,
                            borderRadius:
                                BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: icon == e
                                  ? AppColors.teal
                                  : const Color(0xFFE3EBEB),
                              width: 1.5,
                            ),
                          ),
                          child: Text(e,
                              style: const TextStyle(fontSize: 20)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'เพิ่มรายการ',
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      setSheetState(() => nameError = 'กรอกชื่อรายการ');
                      return;
                    }
                    await appState.addActivity(
                      communityId: c.id,
                      name: name,
                      category: category,
                      note: noteCtrl.text.trim().isEmpty
                          ? 'สอบถามรายละเอียดกับชุมชน'
                          : noteCtrl.text.trim(),
                      icon: icon,
                      price: int.tryParse(priceCtrl.text.trim()) ?? 0,
                      imageUrl: photoUrl,
                    );
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('ส่ง$name ให้ผู้ดูแลระบบตรวจแล้ว '
                            'จะแสดงในแอปเมื่อได้รับอนุมัติ'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}