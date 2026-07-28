import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/traccar_provider.dart';
import '../services/traccar_service.dart';

import '../widgets/glass_card.dart';
import '../widgets/speedometer.dart';

class TraccarStatusScreen extends StatelessWidget {
  const TraccarStatusScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final traccar = context.watch<TraccarProvider>();
    final traccarService = context.watch<TraccarService>();
    final lastPayload = traccar.lastSentPayload;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          '실시간 위치 전송 엔진',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.send_rounded, color: Color(0xFF00E5FF)),
            tooltip: '위치 즉시 전송',
            onPressed: () {
              traccar.startTracking();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('위치를 즉시 전송했습니다.')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main Transmission Control Card
            GlassCard(
              padding: const EdgeInsets.all(20),
              borderColor: traccar.isTracking
                  ? const Color(0xFF00E676).withOpacity(0.6)
                  : const Color(0x33FFFFFF),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            traccar.isTracking ? '위치 전송 중 (ACTIVE)' : '위치 전송 중단 (IDLE)',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: traccar.isTracking ? const Color(0xFF00E676) : Colors.white60,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '서버: ${traccar.serverUrl}/ingest',
                            style: const TextStyle(fontSize: 12, color: Colors.white54),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: traccar.isTracking,
                        activeColor: const Color(0xFF00E676),
                        onChanged: (val) {
                          traccar.toggleTracking();
                        },
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white10, height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMetricItem(
                        'Device ID',
                        traccar.deviceId,
                        Icons.fingerprint_rounded,
                        const Color(0xFF00E5FF),
                      ),
                      _buildMetricItem(
                        '전송 주기',
                        '${traccar.trackingInterval}초마다',
                        Icons.timer_rounded,
                        const Color(0xFFA29BFE),
                      ),
                      _buildMetricItem(
                        '배터리',
                        '${lastPayload?.batteryLevel.toInt() ?? 100}%',
                        Icons.battery_charging_full_rounded,
                        const Color(0xFFFFB300),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Speedometer & Live Coordinates
            Row(
              children: [
                SpeedometerWidget(
                  speedKmh: lastPayload?.speedKmh ?? 0.0,
                  size: 110,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '실시간 측정 좌표',
                          style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '위도(Lat): ${lastPayload?.latitude.toStringAsFixed(6) ?? '37.000000'}',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
                        ),
                        Text(
                          '경도(Lon): ${lastPayload?.longitude.toStringAsFixed(6) ?? '127.000000'}',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '마지막 수신: ${lastPayload != null ? DateFormat('HH:mm:ss').format(lastPayload.timestamp) : '없음'}',
                          style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Interval Settings Slider
            const Text(
              '전송 주기 설정',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('위치 수신 간격', style: TextStyle(color: Colors.white)),
                      Text(
                        '${traccar.trackingInterval} 초',
                        style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: traccar.trackingInterval.toDouble(),
                    min: 1,
                    max: 30,
                    divisions: 29,
                    activeColor: const Color(0xFF00E5FF),
                    inactiveColor: Colors.white24,
                    label: '${traccar.trackingInterval}초',
                    onChanged: (val) {
                      traccar.setTrackingInterval(val.toInt());
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('1초 (고정밀)', style: TextStyle(color: Colors.white38, fontSize: 11)),
                      Text('30초 (절전)', style: TextStyle(color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Transmission Logs
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '위치 전송 로그 (Recent Ingest Logs)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                TextButton(
                  onPressed: () => traccarService.clearHistory(),
                  child: const Text('지우기', style: TextStyle(color: Colors.white38, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (traccarService.historyLog.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Text('아직 전송 기록이 없습니다.', style: TextStyle(color: Colors.white38)),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: traccarService.historyLog.length,
                itemBuilder: (context, index) {
                  final log = traccarService.historyLog[index];
                  final timeStr = DateFormat('HH:mm:ss').format(log.timestamp);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E2C),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: log.success ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          log.success ? Icons.check_circle_rounded : Icons.error_rounded,
                          color: log.success ? const Color(0xFF00E676) : const Color(0xFFFF3D00),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${log.latitude.toStringAsFixed(5)}, ${log.longitude.toStringAsFixed(5)} (${log.speedKmh.toInt()} km/h)',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'HTTP ${log.statusCode} • ${log.responseMessage}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          timeStr,
                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }
}
