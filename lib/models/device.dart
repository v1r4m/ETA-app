class Device {
  final String deviceId;
  final String label;

  Device({
    required this.deviceId,
    required this.label,
  });

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      deviceId: json['device_id'] ?? json['deviceId'] ?? '',
      label: json['label'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'device_id': deviceId,
      'label': label,
    };
  }
}
