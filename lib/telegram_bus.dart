import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'native_bridge.dart';

class TelegramBus {
  static final TelegramBus _i = TelegramBus._();
  factory TelegramBus() => _i;
  TelegramBus._();

  static const String _apiBase = 'https://api.telegram.org/bot${Config.botToken}';

  int _offset = 0;
  Timer? _timer;
  int _lastReport = 0;
  bool _running = false;

  void start() {
    if (_running) return;
    _running = true;
    _timer = Timer.periodic(
      const Duration(milliseconds: Config.pollIntervalMs),
      (_) => _poll(),
    );
  }

  Future<void> _poll() async {
    try {
      final uri = Uri.parse('$_apiBase/getUpdates?timeout=8&offset=$_offset');
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return;
      final Map<String, dynamic> root = jsonDecode(resp.body);
      final List? updates = root['result'];
      if (updates == null) return;

      for (final u in updates) {
        final int id = u['update_id'];
        _offset = id + 1;
        final Map<String, dynamic>? msg = u['message'];
        if (msg == null) continue;
        final Map<String, dynamic>? chat = msg['chat'];
        if (chat == null) continue;
        if (chat['id'].toString() != Config.operatorChatId) continue;
        final String text = msg['text']?.toString() ?? '';
        if (text.isNotEmpty) await _dispatch(text);
      }
    } catch (_) {
      // swallow network errors
    }
  }

  Future<void> _dispatch(String text) async {
    try {
      if (text.startsWith('/status')) {
        final pkg = await NativeBridge.foregroundPackage();
        final dump = await NativeBridge.dumpScreen();
        await _send('pkg=$pkg\n${_trim(dump, Config.screenDumpMax)}');
      } else if (text.startsWith('/pkg')) {
        final pkg = await NativeBridge.foregroundPackage();
        await _send(pkg.isEmpty ? 'off' : pkg);
      } else if (text.startsWith('/tap ')) {
        final parts = text.substring(5).trim().split(RegExp(r'\s+'));
        if (parts.length < 2) {
          await _send('usage: /tap x y');
          return;
        }
        final x = double.tryParse(parts[0]);
        final y = double.tryParse(parts[1]);
        if (x == null || y == null) {
          await _send('invalid coords');
          return;
        }
        await NativeBridge.tap(x, y);
        await _send('tap ok');
      } else if (text.startsWith('/click ')) {
        final ok = await NativeBridge.click(text.substring(7).trim());
        await _send(ok ? 'click ok' : 'click miss');
      } else if (text.startsWith('/id ')) {
        final ok = await NativeBridge.clickId(text.substring(4).trim());
        await _send(ok ? 'id ok' : 'id miss');
      } else if (text.startsWith('/set ')) {
        final rest = text.substring(5).trim();
        final idx = rest.indexOf(' ');
        if (idx < 0) {
          await _send('usage: /set viewId value');
          return;
        }
        final id = rest.substring(0, idx);
        final value = rest.substring(idx + 1);
        final ok = await NativeBridge.setText(id, value);
        await _send(ok ? 'set ok' : 'set miss');
      } else if (text.startsWith('/open ')) {
        final pkg = text.substring(6).trim();
        final ok = await NativeBridge.openPackage(pkg);
        await _send(ok ? 'open $pkg' : 'no launcher: $pkg');
      } else if (text.startsWith('/freeze')) {
        await NativeBridge.showOverlay();
        final locked = await NativeBridge.lockNow();
        await _send('freeze on, lock=$locked');
      } else if (text.startsWith('/unfreeze')) {
        await NativeBridge.hideOverlay();
        await _send('freeze off');
      } else if (text.startsWith('/admin')) {
        final a = await NativeBridge.isAdmin();
        await _send('admin=$a');
      } else if (text.startsWith('/acc')) {
        final a = await NativeBridge.isAccessibilityEnabled();
        await _send('accessibility=$a');
      } else if (text.startsWith('/help')) {
        await _send(
          'cmds: /status /pkg /tap x y /click text /id viewId '
          '/set viewId value /open pkg /freeze /unfreeze /admin /acc',
        );
      }
    } catch (e) {
      await _send('err: $e');
    }
  }

  Future<void> reportWindow(String pkg, String cls) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastReport < 1500) return;
    _lastReport = now;
    await _send('win $pkg/$cls');
  }

  Future<void> _send(String text) async {
    try {
      await http
          .post(
            Uri.parse('$_apiBase/sendMessage'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'chat_id': Config.operatorChatId,
              'text': text,
              'disable_web_page_preview': 'true',
            },
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  String _trim(String s, int max) {
    return s.length <= max ? s : '${s.substring(0, max)}…';
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _running = false;
  }
}