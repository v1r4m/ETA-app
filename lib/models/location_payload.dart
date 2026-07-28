class LocationPayload {
  final String deviceId;
  final double latitude;
  final double longitude;
  final double speedKnots;
  final double speedKmh;
  final double bearing;
  final double altitude;
  final double accuracy;
  final double batteryLevel;
  final DateTime timestamp;
  final bool success;
  final String? responseMessage;
  final int? statusCode;

  LocationPayload({
    required this.deviceId,
    required this.latitude,
    required this.longitude,
    required this.speedKnots,
    required this.speedKmh,
    this.bearing = 0.0,
    this.altitude = 0.0,
    this.accuracy = 0.0,
    this.batteryLevel = 100.0,
    required this.timestamp,
    this.success = true,
    this.responseMessage,
    this.statusCode,
  });

  Map<String, String> toQueryParams() {
    return {
      'id': deviceId,
      'lat': latitude.toStringAsFixed(6),
      'lon': longitude.toStringAsFixed(6),
      'speed': speedKnots.toStringAsFixed(2),
      'bearing': bearing.toStringAsFixed(1),
      'altitude': altitude.toStringAsFixed(1),
      'accuracy': accuracy.toStringAsFixed(1),
      'batt': batteryLevel.toStringAsFixed(0),
      'timestamp': (timestamp.millisecondsSinceEpoch ~/ 1000).toString(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'device_id': deviceId,
      'latitude': latitude,
      'longitude': longitude,
      'speed_knots': speedKnots,
      'speed_kmh': speedKmh,
      'bearing': bearing,
      'altitude': altitude,
      'accuracy': accuracy,
      'battery': batteryLevel,
      'timestamp': timestamp.toIso8601String(),
      'success': success,
      'response_message': responseMessage,
      'status_code': statusCode,
    };
  }
}
