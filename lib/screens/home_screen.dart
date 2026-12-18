import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/place.dart';
import '../models/trip.dart';
import '../providers/auth_provider.dart';
import '../providers/trip_provider.dart';
import '../services/storage_service.dart';
import '../widgets/eta_progress_bar.dart';
import '../widgets/glass_card.dart';
import '../widgets/interactive_map.dart';
import '../widgets/place_search_sheet.dart';
import 'create_trip_screen.dart';
import 'settings_screen.dart';

/// The app's only main screen: search a destination when idle, and show the
/// live trip (map, ETA, share, end) while driving.
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TripProvider>().fetchActiveTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripProvider>().currentTrip;
    final hasTrip = trip != null && trip.isActive;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      body: hasTrip ? _ActiveTripView(trip: trip) : const _IdleView(),
    );
  }
}

void _openSettings(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
}

Widget _settingsButton(BuildContext context) {
  return IconButton(
    icon: const Icon(Icons.settings_rounded, color: Colors.white70),
    tooltip: '설정',
    onPressed: () => _openSettings(context),
  );
}

void _openSearch(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PlaceSearchSheet(
      onPlaceSelected: (Place place) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CreateTripScreen(destination: place)),
        );
      },
    ),
  );
}

Future<void> _shareTripLink(BuildContext context, TripState trip) async {
  final driverName = context.read<AuthProvider>().username;
  final path = trip.viewUrl.isNotEmpty ? trip.viewUrl : '/t/${trip.token}';
  final fullUrl = '${StorageService.serverUrl}$path';

  await Clipboard.setData(ClipboardData(text: fullUrl));

  if (!context.mounted) return;
  try {
    final box = context.findRenderObject() as RenderBox?;
    final origin = (box != null && box.hasSize)
        ? box.localToGlobal(Offset.zero) & box.size
        : Rect.fromLTWH(0, 0, MediaQuery.of(context).size.width, 1);
    await Share.share(
      '$driverName님이 출발했어요! 도착 예상시간을 실시간으로 확인해보세요.\n$fullUrl',
      subject: 'ETA 실시간 위치 공유',
      sharePositionOrigin: origin,
    );
  } catch (e) {
    debugPrint('Share error: $e');
  }
}

Future<void> _confirmEndTrip(BuildContext context, TripState trip) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1E1E2C),
      title: const Text('주행 종료', style: TextStyle(color: Colors.white)),
      content: const Text('위치 공유를 끝낼까요?', style: TextStyle(color: Colors.white70)),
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
  if (confirm == true && context.mounted) {
    await context.read<TripProvider>().endTrip(trip.token);
  }
}

class _IdleView extends StatelessWidget {
  const _IdleView();

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().username;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'ETA',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                _settingsButton(context),
              ],
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$name님,\n어디로 가세요?',
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.3,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '목적지를 정하면 도착 예정 시간을 링크로 공유할 수 있어요.',
                    style: TextStyle(fontSize: 14, color: Colors.white60),
                  ),
                  const SizedBox(height: 28),
                  InkWell(
                    onTap: () => _openSearch(context),
                    borderRadius: BorderRadius.circular(20),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      borderColor: const Color(0xFF00E5FF).withOpacity(0.4),
                      child: const Row(
                        children: [
                          Icon(Icons.search_rounded, color: Color(0xFF00E5FF), size: 26),
                          SizedBox(width: 14),
                          Text(
                            '목적지 검색',
                            style: TextStyle(fontSize: 17, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }
}

// Cards over the map must stay readable on light map tiles.
const _mapCardColor = Color(0xE614141F);

class _ActiveTripView extends StatelessWidget {
  final TripState trip;

  const _ActiveTripView({required this.trip});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        InteractiveMapWidget(
          polylinePoints: trip.polyline,
          currentLocation: trip.latest?.toLatLng() ?? trip.origin?.toLatLng(),
          destination: trip.destination,
          originLocation: trip.origin?.toLatLng(),
          showControls: true,
          // Keep the recenter button above the bottom card.
          controlsBottom: 230 + MediaQuery.of(context).padding.bottom,
        ),

        // Darken behind the status bar so it stays readable over the map.
        Container(
          height: MediaQuery.of(context).padding.top + 40,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xCC0D0E15), Color(0x000D0E15)],
            ),
          ),
        ),

        // Top: destination + ETA
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: GlassCard(
              backgroundColor: _mapCardColor,
              padding: const EdgeInsets.fromLTRB(18, 12, 4, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          trip.destination.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '남은 거리 ${trip.formattedRemainingDistance}',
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
                        trip.formattedLiveEta,
                        style: const TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('남은 시간', style: TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                  _settingsButton(context),
                ],
              ),
            ),
          ),
        ),

        // Bottom: progress + actions
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: SafeArea(
            top: false,
            child: GlassCard(
              backgroundColor: _mapCardColor,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EtaProgressBar(
                    progress: trip.progress,
                    originName: '출발지',
                    destinationName: trip.destination.name,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: const Text('링크 공유'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6C5CE7),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _shareTripLink(context, trip),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFF3D00)),
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => _confirmEndTrip(context, trip),
                        child: const Text('종료', style: TextStyle(color: Color(0xFFFF3D00))),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
