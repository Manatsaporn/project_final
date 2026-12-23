import 'package:flutter/material.dart';
import '../services/app_language.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';

/// แผ่นกระเบื้องแผนที่จาก OpenStreetMap ใช้ฟรี ไม่ต้องขอ API key
TileLayer buildTileLayer() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.pukgo',
      maxZoom: 19,
    );

/// หมุดชุมชนบนแผนที่
Marker communityMarker(Community c, {VoidCallback? onTap}) => Marker(
      point: LatLng(c.lat, c.lng),
      width: 46,
      height: 56,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Text('🏘️', style: TextStyle(fontSize: 16)),
              ),
            ),
            const Icon(Icons.arrow_drop_down,
                color: AppColors.teal, size: 18),
          ],
        ),
      ),
    );

/// หมุดตำแหน่งปัจจุบันของผู้ใช้
Marker myLocationMarker(LatLng point) => Marker(
      point: point,
      width: 26,
      height: 26,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.info,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: AppColors.info.withValues(alpha: .4),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );

/// ป้ายเครดิต OpenStreetMap ต้องแสดงตามเงื่อนไขการใช้งาน
Widget mapAttribution() => Align(
      alignment: Alignment.bottomRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        color: Colors.white70,
        child: Text('© OpenStreetMap',
            style: AppText.hint.copyWith(fontSize: 9)),
      ),
    );

/// เปิดแอปแผนที่ของเครื่องเพื่อนำทางไปยังชุมชน
Future<void> openNavigation(Community c) async {
  final url = Uri.parse(
    'https://www.google.com/maps/dir/?api=1'
    '&destination=${c.lat},${c.lng}'
    '&travelmode=driving',
  );
  await launchUrl(url, mode: LaunchMode.externalApplication);
}

/// การ์ดแผนที่ขนาดย่อ ใช้ในหน้ารายละเอียดชุมชน
/// แตะที่แผนที่เพื่อเปิดแบบเต็มจอ กดปุ่มเพื่อนำทาง
class CommunityMapCard extends StatelessWidget {
  final Community community;
  final VoidCallback? onExpand;

  const CommunityMapCard({
    super.key,
    required this.community,
    this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    final point = LatLng(community.lat, community.lng);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('🗺️ ${tr('map.section')}', style: AppText.h3),
            const Spacer(),
            TextButton(
              onPressed: onExpand,
              child: Text(tr('map.fullscreen'),
                  style: AppText.hint.copyWith(color: AppColors.teal)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 180,
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: 14,
                    // ปิดการเลื่อนในการ์ดเล็ก กันไปชนกับการเลื่อนหน้าจอ
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                    onTap: (_, __) => onExpand?.call(),
                  ),
                  children: [
                    buildTileLayer(),
                    MarkerLayer(markers: [communityMarker(community)]),
                    mapAttribution(),
                  ],
                ),
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: onExpand,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Icon(Icons.place_outlined,
                size: 16, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '${community.displayDistrict} · ${community.lat.toStringAsFixed(4)}, '
                '${community.lng.toStringAsFixed(4)}',
                style: AppText.hint.copyWith(color: AppColors.textMuted),
              ),
            ),
            TextButton.icon(
              onPressed: () => openNavigation(community),
              icon: const Icon(Icons.navigation_outlined,
                  size: 16, color: AppColors.teal),
              label: Text(tr('map.navigate'),
                  style: AppText.caption.copyWith(
                      color: AppColors.teal, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }
}