import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/device_provider.dart';
import '../widgets/glass_card.dart';

class DeviceManageScreen extends StatefulWidget {
  const DeviceManageScreen({Key? key}) : super(key: key);

  @override
  State<DeviceManageScreen> createState() => _DeviceManageScreenState();
}

class _DeviceManageScreenState extends State<DeviceManageScreen> {
  final _idController = TextEditingController();
  final _labelController = TextEditingController();

  @override
  void dispose() {
    _idController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  void _showAddDeviceDialog() {
    _idController.clear();
    _labelController.clear();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        title: const Text('기기 추가', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _idController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: '기기 식별 ID (Device ID)',
                labelStyle: TextStyle(color: Colors.white60),
                hintText: '예: ETA-PHONE-01',
                hintStyle: TextStyle(color: Colors.white24),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _labelController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: '기기 별명 (선택)',
                labelStyle: TextStyle(color: Colors.white60),
                hintText: '예: 내 아이폰 / 우닝이 차',
                hintStyle: TextStyle(color: Colors.white24),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E5FF),
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              final id = _idController.text.trim();
              final label = _labelController.text.trim();
              if (id.isEmpty) return;

              final provider = context.read<DeviceProvider>();
              final success = await provider.addDevice(id, label.isEmpty ? id : label);
              if (mounted) {
                Navigator.pop(ctx);
                if (!success && provider.error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(provider.error!)),
                  );
                }
              }
            },
            child: const Text('추가'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeviceProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('기기 관리', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: Color(0xFF00E5FF)),
            onPressed: _showAddDeviceDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFF00E5FF)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '현재 앱의 고유 Device ID는 [ ${provider.currentLocalDeviceId} ] 입니다.',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '등록된 기기 목록',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 12),
            if (provider.devices.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text('등록된 기기가 없습니다. 우측 상단 + 버튼으로 기기를 등록하세요.', style: TextStyle(color: Colors.white38)),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: provider.devices.length,
                itemBuilder: (context, index) {
                  final device = provider.devices[index];
                  final isSelected = provider.selectedDevice?.deviceId == device.deviceId;
                  final isCurrentLocal = device.deviceId == provider.currentLocalDeviceId;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      borderColor: isSelected ? const Color(0xFF00E5FF) : const Color(0x33FFFFFF),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Icon(
                            isCurrentLocal ? Icons.phone_iphone_rounded : Icons.sensors_rounded,
                            color: isSelected ? const Color(0xFF00E5FF) : Colors.white54,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      device.label,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    if (isCurrentLocal) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF00E5FF).withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text('이 기기', style: TextStyle(color: Color(0xFF00E5FF), fontSize: 10)),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  'ID: ${device.deviceId}',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38),
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: const Color(0xFF1E1E2C),
                                  title: const Text('기기 삭제', style: TextStyle(color: Colors.white)),
                                  content: Text('${device.label} 기기를 삭제하시겠습니까?', style: const TextStyle(color: Colors.white70)),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('취소', style: TextStyle(color: Colors.white54)),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('삭제', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                provider.removeDevice(device.deviceId);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
