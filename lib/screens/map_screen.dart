import 'package:flutter/material.dart';
import '../services/app_language.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/community_map.dart';
import 'community_detail_screen.dart';

/// แผนที่เต็มจอ แสดงหมุดชุมชนทั้งหมดและตำแหน่งปัจจุบันของผู้ใช้
/// ส่ง [focus] มาถ้าต้องการซูมไปที่ชุมชนใดชุมชนหนึ่ง
class MapScreen extends StatefulWidget {
  final Community? focus;
  const MapScreen({super.key, this.focus});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapController = MapController();

  Community? _selected;
  LatLng? _myLocation;
  bool _locating = false;
  String? _locationMessage;

  @override
  void initState() {
    super.initState();
    _selected = widget.focus;
    // ขอตำแหน่งทันทีที่เปิดหน้า ถ้าผู้ใช้ไม่อนุญาตก็ยังใช้แผนที่ได้ตามปกติ
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate(silent: true));
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  /// ขอตำแหน่งปัจจุบันจากเครื่อง
  Future<void> _locate({bool silent = false}) async {
    setState(() {
      _locating = true;
      _locationMessage = null;
    });

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw tr('map.errService');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw tr('map.errPermission');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      final here = LatLng(position.latitude, position.longitude);
      setState(() {
        _myLocation = here;
        _locating = false;
      });
      if (!silent) _mapController.move(here, 14);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationMessage = silent ? null : e.toString();
      });
      if (!silent && _locationMessage != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_locationMessage!)));
      }
    }
  }

  /// ระยะทางเส้นตรงจากตำแหน่งเราไปยังชุมชน
  String? _distanceTo(Community c) {
    final me = _myLocation;
    if (me == null) return null;
    final meters = Geolocator.distanceBetween(
        me.latitude, me.longitude, c.lat, c.lng);
    return meters < 1000
        ? tr('map.distanceM').replaceAll('{n}', '${meters.round()}')
        : tr('map.distanceKm')
            .replaceAll('{n}', (meters / 1000).toStringAsFixed(1));
  }

  @override
  Widget build(BuildContext context) {
    final focus = widget.focus;
    final center = focus != null
        ? LatLng(focus.lat, focus.lng)
        : LatLng(kPhuketCenter.$1, kPhuketCenter.$2);

    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) => Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: focus != null ? 14 : 11,
                minZoom: 8,
                maxZoom: 18,
                onTap: (_, __) => setState(() => _selected = null),
              ),
              children: [
                buildTileLayer(),
                MarkerLayer(
                  markers: [
                    for (final c in appState.communities)
                      communityMarker(c,
                          onTap: () => setState(() => _selected = c)),
                    if (_myLocation != null) myLocationMarker(_myLocation!),
                  ],
                ),
                mapAttribution(),
              ],
            ),

            // ---------- ปุ่มย้อนกลับ ----------
            Positioned(
              top: MediaQuery.of(context).padding.top + AppSpacing.sm,
              left: AppSpacing.md,
              child: _roundButton(
                icon: Icons.arrow_back,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),

            // ---------- หัวเรื่อง ----------
            Positioned(
              top: MediaQuery.of(context).padding.top + AppSpacing.sm,
              left: 64,
              right: AppSpacing.md,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: .1), blurRadius: 8),
                  ],
                ),
                child: Text(
                  focus?.displayName ??
                      tr('map.allCommunities')
                          .replaceAll('{n}', '${appState.communities.length}'),
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            // ---------- ปุ่มไปตำแหน่งฉัน ----------
            Positioned(
              right: AppSpacing.md,
              bottom: _selected == null ? AppSpacing.xl : 220,
              child: _roundButton(
                icon: _locating ? Icons.hourglass_empty : Icons.my_location,
                onTap: _locating ? null : () => _locate(),
              ),
            ),

            // ---------- การ์ดข้อมูลชุมชนที่เลือก ----------
            if (_selected != null)
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.md,
                child: _infoCard(_selected!),
              ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton({required IconData icon, VoidCallback? onTap}) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: AppColors.teal, size: 22),
        ),
      ),
    );
  }

  Widget _infoCard(Community c) {
    final distance = _distanceTo(c);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientCover(
                gradient: c.cover,
                imageUrl: c.imageUrl,
                width: 44,
                height: 44,
                radius: AppRadius.md,
                child: const Center(
                    child: Text('🏘️', style: TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.displayName, style: AppText.h3),
                    Text(
                      distance ?? '📍 ${c.displayDistrict}',
                      style:
                          AppText.hint.copyWith(color: AppColors.textLight),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close,
                    size: 18, color: AppColors.textMuted),
                onPressed: () => setState(() => _selected = null),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            c.displayDescription,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.hint.copyWith(color: AppColors.textLight),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: tr('map.details'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => CommunityDetailScreen(community: c)),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: PrimaryButton(
                  label: tr('map.navigate'),
                  icon: Icons.navigation_outlined,
                  onPressed: () => openNavigation(c),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}