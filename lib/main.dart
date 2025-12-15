import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const SpeedTestApp());
}

class SpeedTestApp extends StatelessWidget {
  const SpeedTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SpeedTestScreen(),
    );
  }
}

class SpeedTestScreen extends StatefulWidget {
  const SpeedTestScreen({super.key});

  @override
  State<SpeedTestScreen> createState() => _SpeedTestScreenState();
}

class _SpeedTestScreenState extends State<SpeedTestScreen> {
  double downloadSpeed = 0.0;
  double uploadSpeed = 0.0;
  int ping = 0;
  bool testing = false;

  // ✅ Stable Cloudflare endpoints (NO SSL ISSUE)
  final String pingUrl = 'https://www.cloudflare.com';
  final String downloadUrl =
      'https://speed.cloudflare.com/__down?bytes=50000000';
  final String uploadUrl = 'https://speed.cloudflare.com/__up';

  Future<void> startTest() async {
    setState(() {
      testing = true;
      downloadSpeed = 0;
      uploadSpeed = 0;
      ping = 0;
    });

    try {
      await testPing();
      await testDownload();
      await testUpload();
    } catch (e) {
      debugPrint('Speed test error: $e');
    }

    setState(() {
      testing = false;
    });
  }

  Future<void> testPing() async {
    final stopwatch = Stopwatch()..start();
    await http.get(Uri.parse(pingUrl));
    stopwatch.stop();

    ping = stopwatch.elapsedMilliseconds;
    setState(() {});
  }

  Future<void> testDownload() async {
    final stopwatch = Stopwatch()..start();

    final request = http.Request('GET', Uri.parse(downloadUrl));
    final response = await http.Client().send(request);

    int totalBytes = 0;
    await for (final chunk in response.stream) {
      totalBytes += chunk.length;
    }

    stopwatch.stop();

    final seconds = stopwatch.elapsedMilliseconds / 1000;
    final mbits = (totalBytes * 8) / (1024 * 1024);

    downloadSpeed = mbits / seconds;
    setState(() {});
  }

  Future<void> testUpload() async {
    final random = Random();
    final data = Uint8List.fromList(
      List.generate(5 * 1024 * 1024, (_) => random.nextInt(256)),
    );

    final stopwatch = Stopwatch()..start();
    await http.post(Uri.parse(uploadUrl), body: data);
    stopwatch.stop();

    final seconds = stopwatch.elapsedMilliseconds / 1000;
    final mbits = (data.length * 8) / (1024 * 1024);

    uploadSpeed = mbits / seconds;
    setState(() {});
  }

  Widget infoTile(String title, String value) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontSize: 16, color: Colors.grey)),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Speed Test'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            infoTile('Ping', '$ping ms'),
            const SizedBox(height: 30),
            infoTile('Download', '${downloadSpeed.toStringAsFixed(2)} Mbps'),
            const SizedBox(height: 30),
            infoTile('Upload', '${uploadSpeed.toStringAsFixed(2)} Mbps'),
            const SizedBox(height: 50),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: testing ? null : startTest,
                child: Text(testing ? 'Testing...' : 'Start Test'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
