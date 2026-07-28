class Place {
  final String id;
  final String placeName;
  final String addressName;
  final String roadAddressName;
  final double lat;
  final double lon;
  final String phone;
  final String categoryName;

  Place({
    required this.id,
    required this.placeName,
    required this.addressName,
    required this.roadAddressName,
    required this.lat,
    required this.lon,
    this.phone = '',
    this.categoryName = '',
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic val) {
      if (val is double) return val;
      if (val is int) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    final name = json['name'] ?? json['place_name'] ?? '목적지';
    final addr = json['address'] ?? json['road_address_name'] ?? json['address_name'] ?? '';

    return Place(
      id: json['id']?.toString() ?? '',
      placeName: name,
      addressName: addr,
      roadAddressName: addr,
      lat: parseDouble(json['lat'] ?? json['y']),
      lon: parseDouble(json['lon'] ?? json['x']),
      phone: json['phone'] ?? '',
      categoryName: json['category_name'] ?? '',
    );
  }

  Map<String, dynamic> toDestinationJson() {
    return {
      'name': placeName,
      'lat': lat,
      'lon': lon,
      'address': roadAddressName.isNotEmpty ? roadAddressName : addressName,
    };
  }
}
