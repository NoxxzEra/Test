import 'dart:async';
import 'package:flutter/material.dart';

import 'native_bridge.dart';
import 'telegram_bus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ArchApp());
}

class ArchApp extends StatelessWidget {
  const ArchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'System Update',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _accStatus = 'unknown';
  String _adminStatus = 'unknown';
  String _pkg = '-';
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await NativeBridge.startService();
    await _refresh();
    TelegramBus().start();
    _sub = NativeBridge.events.listen((e) {
      if (!mounted) return;
      if (e['type'] == 'window') {
        TelegramBus().reportWindow(
          e['pkg']?.toString() ?? '',
          e['cls']?.toString() ?? '',
        );
      }
    });
  }

  Future<void> _refresh() async {
    final acc = await NativeBridge.isAccessibilityEnabled();
    final adm = await NativeBridge.isAdmin();
    final pkg = await NativeBridge.foregroundPackage();
    if (!mounted) return;
    setState(() {
      _accStatus = acc ? 'aktif' : 'nonaktif';
      _adminStatus = adm ? 'aktif' : 'nonaktif';
      _pkg = pkg.isEmpty ? '-' : pkg;
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('System Update')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row('Accessibility', _accStatus),
            const SizedBox(height: 8),
            _row('Device Admin', _adminStatus),
            const SizedBox(height: 8),
            _row('Foreground', _pkg),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await NativeBridge.openAccessibilitySettings();
              },
              child: const Text('Aktifkan Accessibility'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                await NativeBridge.openOverlaySettings();
              },
              child: const Text('Izin Overlay'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                await NativeBridge.openAdminSettings();
              },
              child: const Text('Aktifkan Device Admin'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _refresh,
              child: const Text('Refresh Status'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                await NativeBridge.showOverlay();
                final ok = await NativeBridge.lockNow();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('freeze lock=$ok')),
                );
              },
              child: const Text('Test Freeze'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                await NativeBridge.hideOverlay();
              },
              child: const Text('Test Unfreeze'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(value),
      ],
    );
  }
}