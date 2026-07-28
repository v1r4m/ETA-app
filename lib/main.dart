import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import 'services/storage_service.dart';
import 'services/api_service.dart';
import 'services/traccar_service.dart';
import 'services/background_location_service.dart';

import 'providers/auth_provider.dart';
import 'providers/device_provider.dart';
import 'providers/traccar_provider.dart';
import 'providers/trip_provider.dart';

import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set status bar styling for dark theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF14141F),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final storageService = await StorageService.init();
  final apiService = ApiService(storageService);
  final traccarService = TraccarService(storageService);
  final locationService = BackgroundLocationService(traccarService, storageService);

  runApp(
    MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storageService),
        Provider<ApiService>.value(value: apiService),
        Provider<TraccarService>.value(value: traccarService),
        Provider<BackgroundLocationService>.value(value: locationService),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(apiService, storageService),
        ),
        ChangeNotifierProvider<DeviceProvider>(
          create: (_) => DeviceProvider(apiService, storageService),
        ),
        ChangeNotifierProvider<TraccarProvider>(
          create: (_) => TraccarProvider(locationService, storageService),
        ),
        ChangeNotifierProvider<TripProvider>(
          create: (_) => TripProvider(apiService, storageService, locationService),
        ),
      ],
      child: const EtaApp(),
    ),
  );
}

class EtaApp extends StatelessWidget {
  const EtaApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ETA',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0E15),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFF6C5CE7),
          surface: Color(0xFF14141F),
          background: Color(0xFF0D0E15),
          error: Color(0xFFFF3D00),
        ),
        textTheme: GoogleFonts.outfitTextTheme(
          ThemeData.dark().textTheme,
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
