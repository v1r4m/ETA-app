import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/traccar_provider.dart';
import '../services/traccar_service.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  static const _intervals = {3: '빠르게', 5: '보통', 15: '절전'};

  void _editNickname(BuildContext context, String current) {
    final controller = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        title: const Text('공유 이름', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: '예: 아빠, OO이 차',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: const Color(0xFF2B2B3D),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              context.read<AuthProvider>().updateNickname(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('저장', style: TextStyle(color: Color(0xFF00E5FF))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final traccar = context.watch<TraccarProvider>();
    final logs = context.read<TraccarService>().historyLog;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E15),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('설정',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _section('공유'),
          GlassCard(
            onTap: () => _editNickname(context, auth.username),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('공유 이름',
                          style: TextStyle(color: Colors.white, fontSize: 15)),
                      SizedBox(height: 2),
                      Text('링크 받는 사람에게 보이는 이름',
                          style:
                              TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                Text(auth.username,
                    style: const TextStyle(
                        color: Color(0xFF00E5FF), fontSize: 15)),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, color: Colors.white38),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _section('위치 전송'),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('전송 간격',
                    style: TextStyle(color: Colors.white, fontSize: 15)),
                const SizedBox(height: 2),
                const Text(
                  '짧을수록 지도가 자주 갱신되고 배터리를 더 써요.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: _intervals.entries
                        .map((e) => ButtonSegment(
                            value: e.key,
                            label: Text('${e.value} · ${e.key}초')))
                        .toList(),
                    selected: {_nearestInterval(traccar.trackingInterval)},
                    onSelectionChanged: (s) =>
                        traccar.setTrackingInterval(s.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _section('문제 해결'),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  iconColor: Colors.white54,
                  collapsedIconColor: Colors.white54,
                  title: const Text('위치 전송 기록',
                      style: TextStyle(color: Colors.white, fontSize: 15)),
                  subtitle: Text(
                    traccar.isTracking
                        ? '전송 중 · 기기 ${traccar.deviceId}'
                        : '대기 중 · 기기 ${traccar.deviceId}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: logs.isEmpty
                      ? const [
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('아직 전송 기록이 없어요.',
                                style: TextStyle(color: Colors.white38)),
                          ),
                        ]
                      : logs.take(20).map((log) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(
                                  log.success
                                      ? Icons.check_circle_rounded
                                      : Icons.error_rounded,
                                  size: 16,
                                  color: log.success
                                      ? const Color(0xFF00E676)
                                      : const Color(0xFFFF3D00),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  DateFormat('HH:mm:ss').format(log.timestamp),
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'HTTP ${log.statusCode} · ${log.speedKmh.toInt()} km/h',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static int _nearestInterval(int sec) {
    return _intervals.keys
        .reduce((a, b) => (a - sec).abs() <= (b - sec).abs() ? a : b);
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(title,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white54)),
      );
}
