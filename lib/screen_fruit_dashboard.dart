import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:middle02/api_config.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:fl_chart/fl_chart.dart';

// =============================================================================
// [Screen 2] 선택 과일 전용 대시보드 그래프 화면
// =============================================================================
class FruitDashboardScreen extends StatefulWidget {
  final String currentUserId;
  final String currentUserName;
  final String selectedFruitName;
  final String selectedFruitIcon;
  final String selectedFruitCode;

  const FruitDashboardScreen({
    super.key,
    required this.currentUserId,
    required this.currentUserName,
    required this.selectedFruitName,
    required this.selectedFruitIcon,
    required this.selectedFruitCode,
  });

  @override
  State<FruitDashboardScreen> createState() => _FruitDashboardScreenState();
}

class _FruitDashboardScreenState extends State<FruitDashboardScreen> {

  MqttServerClient? client;
  bool isConnected = false;
  List<FlSpot> chartPoints = [];
  int xCounter = 0;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _initMqtt();
  }

  /// REST GET: 선택 과일 데이터 백엔드 로드
  Future<void> _loadInitialData() async {
    try {
      // 과일 코드별 쿼리 파라미터 전달 가능
      final url = Uri.parse('${ApiConfig.dashboardLogsUrl}?fruit=${widget.selectedFruitCode}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        List<FlSpot> loadedSpots = [];

        for (int i = 0; i < data.length; i++) {
          double yValue = (data[i]['temperature'] ?? data[i]['y'] ?? 0.0).toDouble();
          loadedSpots.add(FlSpot(i.toDouble(), yValue));
        }

        setState(() {
          chartPoints = loadedSpots;
          xCounter = loadedSpots.length;
        });
      }
    } catch (e) {
      print('❌ DB 데이터 로드 실패: $e');
    }
  }

  /// MQTT 통신 연결 (과일별 구독 토픽 지정 가능)
  Future<void> _initMqtt() async {
    client = MqttServerClient(ApiConfig.serverIp, 'flutter_${DateTime.now().millisecondsSinceEpoch}');
    client!.port = ApiConfig.mqttPort;
    client!.keepAlivePeriod = 20;
    client!.logging(on: false);

    final connMess = MqttConnectMessage()
        .withClientIdentifier('flutter_${DateTime.now().millisecondsSinceEpoch}')
        .startClean();
    client!.connectionMessage = connMess;

    try {
      await client!.connect();
      setState(() => isConnected = true);

      // 과일별 구분 토픽 (예: ddalgi/env/log/strawberry)
      final String topic = 'ddalgi/env/log/${widget.selectedFruitCode}';
      client!.subscribe(topic, MqttQos.atMostOnce);

      client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
        final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
        final String pt = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);

        final Map<String, dynamic> sensorData = jsonDecode(pt);
        _parseAndUpdateGraph(sensorData);
      });
    } catch (e) {
      print('❌ MQTT 연결 실패: $e');
      client!.disconnect();
      setState(() => isConnected = false);
    }
  }

  void _parseAndUpdateGraph(Map<String, dynamic> data) {
    double value = (data['temperature'] ?? data['y'] ?? 0.0).toDouble();
    setState(() {
      chartPoints.add(FlSpot(xCounter.toDouble(), value));
      xCounter++;
      if (chartPoints.length > 20) chartPoints.removeAt(0);
    });
  }

  @override
  void dispose() {
    client?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.selectedFruitIcon} ${widget.selectedFruitName} 대시보드'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Icon(Icons.circle, size: 12, color: isConnected ? Colors.green : Colors.red),
                const SizedBox(width: 6),
                Text(isConnected ? 'MQTT 연결됨' : '연결 끊김', style: const TextStyle(fontSize: 12)),
              ],
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 과일 정보 헤더 카드
            Card(
              color: Colors.red.shade100,
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Text(widget.selectedFruitIcon, style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.selectedFruitName} 실시간 환경 모니터링',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '관수/환경 제어 구역: ${widget.selectedFruitCode}_zone',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 실시간 차트
            const Text('📊 실시간 분석결과..', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: chartPoints.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: const FlTitlesData(
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: chartPoints,
                      isCurved: true,
                      isStrokeCapRound: true,
                      color: Colors.redAccent,
                      barWidth: 4,
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}