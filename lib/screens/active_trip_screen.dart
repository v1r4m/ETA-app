import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/trip.dart';
import '../providers/auth_provider.dart';
import '../providers/trip_provider.dart';
import '../providers/traccar_provider.dart';
import '../widgets/interactive_map.dart';
import '../widgets/speedometer.dart';
import '../widgets/eta_progress_bar.dart';
import '../widgets/glass_card.dart';

class ActiveTripScreen extends StatelessWidget {
  const ActiveTripScreen({Key? key}) : super(key: key);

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
    final tripProvider = context.watch<TripProvider>();
    final currentTrip = tripProvider.currentTrip;

    if (currentTrip == null || !currentTrip.isActive) {
      return Scaffold(
        backgroundColor: const Color(0xFF0D0E15),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('실시간 지도', style: TextStyle(color: Colors.white)),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.map_outlined, size: 72, color: Colors.white24),
              SizedBox(height: 16),
              Text(
                '현재 활성화된 트립이 없습니다.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                '트립을 생성하면 실시간 경로와 마커가 여기에 표시됩니다.',
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      body: Stack(
        children: [
          // Fullscreen Interactive Map
          InteractiveMapWidget(
            polylinePoints: currentTrip.polyline,
            currentLocation: currentTrip.latest?.toLatLng() ?? currentTrip.origin?.toLatLng(),
            destination: currentTrip.destination,
            originLocation: currentTrip.origin?.toLatLng(),
            showControls: true,
          ),

          // Top Header Overlay
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFF00E5FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.navigation_rounded, color: Colors.black, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            currentTrip.destination.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '남은 거리: ${currentTrip.formattedRemainingDistance}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          currentTrip.formattedLiveEta,
                          style: const TextStyle(
                            color: Color(0xFF00E5FF),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text('남은 시간', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Speedometer Float (Top-Left under header)
          Positioned(
            left: 20,
            top: 130,
            child: SpeedometerWidget(
              speedKmh: (currentTrip.latest?.speed ?? 0.0) * 1.852,
              size: 85,
            ),
          ),

          // Bottom Controls & Progress Card
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: GlassCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EtaProgressBar(
                    progress: currentTrip.progress,
                    originName: '출발지',
                    destinationName: currentTrip.destination.name,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: const Text('위치 링크 공유'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6C5CE7),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _shareTripLink(context, currentTrip),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.stop_circle_rounded, color: Color(0xFFFF3D00), size: 18),
                        label: const Text('종료', style: TextStyle(color: Color(0xFFFF3D00))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFF3D00)),
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: const Color(0xFF1E1E2C),
                              title: const Text('주행 종료', style: TextStyle(color: Colors.white)),
                              content: const Text('트립을 종료할까요?', style: TextStyle(color: Colors.white70)),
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
          ),
        ],
      ),
    );
  }
}
