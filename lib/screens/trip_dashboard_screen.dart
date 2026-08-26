import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/trip.dart';
import '../providers/auth_provider.dart';
import '../providers/device_provider.dart';
import '../providers/trip_provider.dart';
import '../providers/traccar_provider.dart';
import '../models/place.dart';
import '../models/device.dart';
import '../widgets/glass_card.dart';
import '../widgets/eta_progress_bar.dart';
import '../widgets/place_search_sheet.dart';
import 'create_trip_screen.dart';

class TripDashboardScreen extends StatelessWidget {
  const TripDashboardScreen({Key? key}) : super(key: key);

  void _openSearchSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PlaceSearchSheet(
        onPlaceSelected: (Place place) {
          final deviceProvider = context.read<DeviceProvider>();
          final device = deviceProvider.selectedDevice ??
              Device(
                deviceId: deviceProvider.currentLocalDeviceId,
                label: deviceProvider.currentLocalDeviceLabel,
              );

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CreateTripScreen(
                destination: place,
                selectedDevice: device,
              ),
            ),
          );
        },
      ),
    );
  }

  void _shareTripLink(BuildContext context, TripState trip) async {
    final serverUrl = context.read<TraccarProvider>().serverUrl;
    final driverName = context.read<AuthProvider>().username;
    final path = trip.viewUrl.isNotEmpty ? trip.viewUrl : '/t/${trip.token}';
    final fullUrl = '$serverUrl$path';

    // 1. Copy to clipboard
    await Clipboard.setData(ClipboardData(text: fullUrl));

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('위치 공유 링크가 클립보드에 복사되었습니다!\n$fullUrl'),
          action: SnackBarAction(
            label: '링크 열기',
            textColor: const Color(0xFF00E5FF),
            onPressed: () {
              launchUrl(Uri.parse(fullUrl), mode: LaunchMode.externalApplication);
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }

    // 2. Open native share sheet with valid non-zero sharePositionOrigin
    try {
      final box = context.findRenderObject() as RenderBox?;
      Rect? sharePositionOrigin;
      if (box != null && box.hasSize && box.size.width > 0 && box.size.height > 0) {
        sharePositionOrigin = box.localToGlobal(Offset.zero) & box.size;
      } else {
        final size = MediaQuery.of(context).size;
        sharePositionOrigin = Rect.fromLTWH(0, 0, size.width, size.height / 2);
      }

      await Share.share(
        '$driverName님이 출발했어요! 도착 예상시간을 실시간으로 확인해보세요.\n$fullUrl',
        subject: 'ETA 실시간 위치 공유',
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      debugPrint('Share error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final deviceProvider = context.watch<DeviceProvider>();
    final tripProvider = context.watch<TripProvider>();
    final traccarProvider = context.watch<TraccarProvider>();

    final currentTrip = tripProvider.currentTrip;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '안녕하세요, ${auth.username}님 👋',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: traccarProvider.isTracking ? const Color(0xFF00E676) : Colors.grey,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  traccarProvider.isTracking ? '실시간 위치 전송 중' : '위치 전송 대기',
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () {
              tripProvider.fetchActiveTrips();
              deviceProvider.fetchDevices();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search destination banner
            InkWell(
              onTap: () => _openSearchSheet(context),
              borderRadius: BorderRadius.circular(20),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: Color(0xFF00E5FF), size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            '어디로 떠나시나요?',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '목적지를 검색해 실시간 ETA 공유를 시작하세요',
                            style: TextStyle(fontSize: 12, color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white38, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Active Trip Card
            if (currentTrip != null && currentTrip.isActive) ...[
              const Text(
                '진행 중인 트립',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 12),
              GlassCard(
                borderColor: const Color(0xFF00E5FF).withOpacity(0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF00E5FF), width: 1),
                          ),
                          child: const Text(
                            'LIVE ETA',
                            style: TextStyle(color: Color(0xFF00E5FF), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          '남은 거리: ${currentTrip.formattedRemainingDistance}',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      currentTrip.destination.name,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '예상 도착: ${currentTrip.formattedLiveEta} 후',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF00E5FF)),
                    ),
                    const SizedBox(height: 16),
                    EtaProgressBar(
                      progress: currentTrip.progress,
                      originName: '출발지',
                      destinationName: currentTrip.destination.name,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: const Text('링크 공유'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C5CE7),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _shareTripLink(context, currentTrip),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.stop_circle_rounded, color: Color(0xFFFF3D00), size: 18),
                          label: const Text('주행 종료', style: TextStyle(color: Color(0xFFFF3D00))),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFFF3D00)),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: const Color(0xFF1E1E2C),
                                title: const Text('주행 종료', style: TextStyle(color: Colors.white)),
                                content: const Text('트립을 종료하고 위치 공유를 중단할까요?', style: TextStyle(color: Colors.white70)),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('취소', style: TextStyle(color: Colors.white54)),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('종료', style: TextStyle(color: Color(0xFFFF3D00))),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              await tripProvider.endTrip(currentTrip.token);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...[
              // No Active Trip placeholder
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      const Icon(Icons.map_outlined, size: 64, color: Colors.white24),
                      const SizedBox(height: 16),
                      const Text(
                        '진행 중인 트립이 없습니다.',
                        style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '위의 목적지 검색으로 새 트립을 시작해 공유해보세요!',
                        style: TextStyle(color: Colors.white38, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add_location_alt_rounded),
                        label: const Text('목적지 선택 후 출발'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _openSearchSheet(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 30),

            // Devices Quick Selection Status
            const Text(
              '선택된 연결 기기',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF2B2B3D),
                    child: Icon(Icons.phone_iphone_rounded, color: Color(0xFF00E5FF)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deviceProvider.selectedDevice?.label ?? deviceProvider.currentLocalDeviceLabel,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          'Device ID: ${deviceProvider.selectedDevice?.deviceId ?? deviceProvider.currentLocalDeviceId}',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
