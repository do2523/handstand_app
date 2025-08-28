import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

void main() => runApp(const HandstandApp());

class HandstandApp extends StatelessWidget {
  const HandstandApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Handstand',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with WidgetsBindingObserver {
  bool _isRunning = false;
  int _elapsedMs = 0;
  int _bestMs = 0;
  DateTime? _startedAt;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBest();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isRunning) return;
    if (state == AppLifecycleState.paused) {
      // app going background — store partial elapsed
      if (_startedAt != null) {
        _elapsedMs += DateTime.now().difference(_startedAt!).inMilliseconds;
        _startedAt = DateTime.now();
      }
    }
    if (state == AppLifecycleState.resumed) {
      // nothing special; ticker still handles UI
    }
  }

  Future<void> _loadBest() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _bestMs = p.getInt('best_ms') ?? 0);
  }

  Future<void> _saveBest() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('best_ms', _bestMs);
  }

  void _start() {
    _isRunning = true;
    _elapsedMs = 0;
    _startedAt = DateTime.now();
    WakelockPlus.enable();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      setState(() {}); // redraw time
    });
    setState(() {});
  }

  void _stop() {
    _isRunning = false;
    _ticker?.cancel();
    if (_startedAt != null) {
      _elapsedMs += DateTime.now().difference(_startedAt!).inMilliseconds;
    }
    WakelockPlus.disable();
    final total = _elapsedMs;
    if (total > _bestMs) {
      _bestMs = total;
      _saveBest();
    }
    setState(() {});
  }

  String _formatMs(int ms) {
    final totalSeconds = (ms / 1000).floor();
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  int get _currentMs {
    if (!_isRunning || _startedAt == null) return _elapsedMs;
    return _elapsedMs + DateTime.now().difference(_startedAt!).inMilliseconds;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Handstand'),
          bottom: const TabBar(tabs: [Tab(text: 'Timer'), Tab(text: 'Learn')]),
        ),
        body: TabBarView(
          children: [
            // Timer tab
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_formatMs(_currentMs), style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Text('Best: ${_formatMs(_bestMs)}', style: const TextStyle(fontSize: 18)),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isRunning ? _stop : _start,
                    child: Text(_isRunning ? 'Stop' : 'Start', style: const TextStyle(fontSize: 18)),
                  ),
                ],
              ),
            ),
            // Learn tab
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: const Text(
                'How to Practice a Handstand\n\n'
                '• Build core + shoulder strength (planks, hollow holds).\n'
                '• Practice kick-ups against a wall; stack wrists–shoulders–hips.\n'
                '• Fingers grip the floor to balance micro-shifts.\n'
                '• Start with short holds; rest between sets.\n\n'
                'Safety: Use a clear area and soft surface.',
                style: TextStyle(fontSize: 16, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
