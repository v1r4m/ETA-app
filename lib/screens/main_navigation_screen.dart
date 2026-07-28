import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/device_provider.dart';
import '../providers/trip_provider.dart';
import 'trip_dashboard_screen.dart';
import 'traccar_status_screen.dart';
import 'active_trip_screen.dart';
import 'settings_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DeviceProvider>().fetchDevices();
      context.read<TripProvider>().fetchActiveTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const TripDashboardScreen(),
      const TraccarStatusScreen(),
      const ActiveTripScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF14141F),
          border: Border(
            top: BorderSide(color: Colors.white10, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF00E5FF),
          unselectedItemColor: Colors.white38,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.navigation_rounded),
              label: '트립 공유',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.satellite_alt_rounded),
              label: '위치 전송 엔진',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.map_rounded),
              label: '실시간 지도',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_rounded),
              label: '설정 & 기기',
            ),
          ],
        ),
      ),
    );
  }
}
