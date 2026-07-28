import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/place.dart';
import '../models/device.dart';
import '../models/trip.dart';
import '../providers/device_provider.dart';
import '../providers/trip_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/interactive_map.dart';

class CreateTripScreen extends StatefulWidget {
  final Place destination;
  final Device selectedDevice;

  const CreateTripScreen({
    Key? key,
    required this.destination,
    required this.selectedDevice,
  }) : super(key: key);

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  late Device _device;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _device = widget.selectedDevice;
  }

  Future<void> _startTrip() async {
    setState(() {
      _isCreating = true;
    });

    final tripProvider = context.read<TripProvider>();
    final trip = await tripProvider.createTrip(_device.deviceId, widget.destination);

    setState(() {
      _isCreating = false;
    });

    if (trip != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('트립이 시작되었습니다! 위치 링크를 공유해보세요.')),
      );
      Navigator.of(context).pop();
    } else if (mounted) {
      final errorMsg = tripProvider.error ?? '트립 생성에 실패했습니다.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = context.watch<DeviceProvider>().devices;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('출발 확인', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Map preview of destination
          Expanded(
            child: InteractiveMapWidget(
              destination: TripDestination(
                name: widget.destination.placeName,
                lat: widget.destination.lat,
                lon: widget.destination.lon,
              ),
              showControls: false,
            ),
          ),
          // Bottom confirmation card
          GlassCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF3D00),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.flag_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.destination.placeName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.destination.roadAddressName.isNotEmpty
                                ? widget.destination.roadAddressName
                                : widget.destination.addressName,
                            style: const TextStyle(color: Colors.white60, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  '위치를 전송할 기기 선택',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E2C),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Device>(
                      value: _device,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF1E1E2C),
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      items: devices.map((d) {
                        return DropdownMenuItem<Device>(
                          value: d,
                          child: Text('${d.label} (${d.deviceId})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _device = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isCreating ? null : _startTrip,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                    ),
                    child: _isCreating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                          )
                        : const Text(
                            '트립 생성 및 출발',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
