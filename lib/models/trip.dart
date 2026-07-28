import 'package:latlong2/latlong.dart';

class TripLocation {
  final double lat;
  final double lon;
  final double speed; // in knots
  final String? ts;

  TripLocation({
    required this.lat,
    required this.lon,
    this.speed = 0.0,
    this.ts,
  });

  factory TripLocation.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    return TripLocation(
      lat: parseDouble(json['lat']),
      lon: parseDouble(json['lon']),
      speed: parseDouble(json['speed']),
      ts: json['ts']?.toString(),
    );
  }

  LatLng toLatLng() => LatLng(lat, lon);
}

class TripDestination {
  final String name;
  final double lat;
  final double lon;
  final String? address;

  TripDestination({
    required this.name,
    required this.lat,
    required this.lon,
    this.address,
  });

  factory TripDestination.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    return TripDestination(
      name: json['name'] ?? '목적지',
      lat: parseDouble(json['lat']),
      lon: parseDouble(json['lon']),
      address: json['address'],
    );
  }

  LatLng toLatLng() => LatLng(lat, lon);
}

class TripState {
  final String token;
  final String deviceId;
  final String status; // 'active', 'arrived', 'ended'
  final TripDestination destination;
  final TripLocation? origin;
  final TripLocation? latest;
  final List<LatLng> polyline;
  final double totalDistance;
  final double fullDistance;
  final double remainingDistance;
  final double progress; // 0.0 to 1.0
  final double baselineEta; // in seconds
  final double liveEta; // in seconds
  final String viewUrl;

  TripState({
    required this.token,
    required this.deviceId,
    required this.status,
    required this.destination,
    this.origin,
    this.latest,
    required this.polyline,
    required this.totalDistance,
    required this.fullDistance,
    required this.remainingDistance,
    required this.progress,
    required this.baselineEta,
    required this.liveEta,
    required this.viewUrl,
  });

  factory TripState.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    // Parse polyline: list of [lat, lon]
    List<LatLng> points = [];
    if (json['polyline'] is List) {
      for (var pt in json['polyline']) {
        if (pt is List && pt.length >= 2) {
          points.add(LatLng(parseDouble(pt[0]), parseDouble(pt[1])));
        }
      }
    }

    return TripState(
      token: json['token'] ?? '',
      deviceId: json['device_id'] ?? json['deviceId'] ?? '',
      status: json['status'] ?? 'active',
      destination: TripDestination.fromJson(json['destination'] ?? {}),
      origin: json['origin'] != null ? TripLocation.fromJson(json['origin']) : null,
      latest: json['latest'] != null ? TripLocation.fromJson(json['latest']) : null,
      polyline: points,
      totalDistance: parseDouble(json['total_distance']),
      fullDistance: parseDouble(json['full_distance']),
      remainingDistance: parseDouble(json['remaining_distance']),
      progress: parseDouble(json['progress']),
      baselineEta: parseDouble(json['baseline_eta']),
      liveEta: parseDouble(json['live_eta']),
      viewUrl: json['view_url'] ?? '',
    );
  }

  bool get isActive => status == 'active';
  bool get isArrived => status == 'arrived';
  bool get isEnded => status == 'ended';

  String get formattedRemainingDistance {
    if (remainingDistance >= 1000) {
      return '${(remainingDistance / 1000).toStringAsFixed(1)} km';
    } else {
      return '${remainingDistance.toInt()} m';
    }
  }

  String get formattedLiveEta {
    final minutes = (liveEta / 60).round();
    if (minutes < 1) return '잠시 후 도착';
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return '$hours시간 $mins분';
    }
    return '$minutes분';
  }

  DateTime get estimatedArrivalTime {
    return DateTime.now().add(Duration(seconds: liveEta.toInt()));
  }
}
