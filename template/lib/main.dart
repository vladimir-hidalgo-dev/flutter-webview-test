import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MeetWebViewStressApp());
}

class MeetWebViewStressApp extends StatelessWidget {
  const MeetWebViewStressApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meet WebView Stress',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // CPU
  double _cpuSecondsBeforeOpen = 3;
  bool _cpuDuringWebView = false;

  // Memory hog (optional)
  double _memoryReserveMb = 0;
  bool _keepMemoryWhileWebViewOpen = false;

  bool _isWorking = false;
  String? _status;

  @override
  Widget build(BuildContext context) {
    final reservedMb = MemoryHog.reservedBytes / (1024 * 1024);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meet WebView Stress'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const Text(
              'Objetivo: abrir un WebView que contiene un enlace a Google Meet y, opcionalmente, estresar CPU/memoria para observar comportamiento en dispositivos con poca RAM (ej. Redmi 9A).',
            ),
            const SizedBox(height: 16),

            // CPU before open
            Text('Carga CPU antes de abrir WebView: ${_cpuSecondsBeforeOpen.toStringAsFixed(0)} s'),
            Slider(
              value: _cpuSecondsBeforeOpen,
              min: 0,
              max: 30,
              divisions: 30,
              label: '${_cpuSecondsBeforeOpen.toStringAsFixed(0)}s',
              onChanged: _isWorking
                  ? null
                  : (v) {
                      setState(() => _cpuSecondsBeforeOpen = v);
                    },
            ),
            SwitchListTile(
              title: const Text('Mantener carga CPU mientras WebView está abierta'),
              value: _cpuDuringWebView,
              onChanged: _isWorking
                  ? null
                  : (v) {
                      setState(() => _cpuDuringWebView = v);
                    },
            ),

            const Divider(height: 24),

            // Memory reserve
            Text('Reservar memoria (aprox.): ${_memoryReserveMb.toStringAsFixed(0)} MB'),
            Slider(
              value: _memoryReserveMb,
              min: 0,
              max: 800,
              divisions: 80,
              label: '${_memoryReserveMb.toStringAsFixed(0)}MB',
              onChanged: _isWorking
                  ? null
                  : (v) {
                      setState(() => _memoryReserveMb = v);
                    },
            ),
            SwitchListTile(
              title: const Text('Mantener memoria reservada mientras WebView está abierta'),
              subtitle: Text('Actualmente reservado: ${reservedMb.toStringAsFixed(0)} MB'),
              value: _keepMemoryWhileWebViewOpen,
              onChanged: _isWorking
                  ? null
                  : (v) {
                      setState(() => _keepMemoryWhileWebViewOpen = v);
                    },
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isWorking
                        ? null
                        : () {
                            setState(() {
                              MemoryHog.clear();
                            });
                          },
                    child: const Text('Liberar memoria reservada'),
                  ),
                ),
              ],
            ),

            const Divider(height: 24),

            if (_status != null) ...[
              Text(
                _status!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_isWorking) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],

            FilledButton.icon(
              icon: const Icon(Icons.open_in_browser),
              label: const Text('Abrir WebView'),
              onPressed: _isWorking ? null : _openWebView,
            ),

            const SizedBox(height: 12),
            const Text(
              'Nota: el WebView carga una pagina HTML local con un enlace a meet.google.com. Al hacer clic, la app intenta abrir Google Meet (o el navegador) usando un intent externo.',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWebView() async {
    setState(() {
      _isWorking = true;
      _status = 'Preparando carga...';
    });

    // 1) Optional memory reserve
    final targetMb = _memoryReserveMb.round();
    if (targetMb > 0) {
      setState(() => _status = 'Reservando ~${targetMb}MB...');
      final ok = await MemoryHog.tryReserveMb(targetMb);
      if (!ok) {
        setState(() {
          _status = 'No se pudo reservar toda la memoria solicitada. Continuando...';
        });
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
    }

    // 2) Optional CPU stress before open
    final seconds = _cpuSecondsBeforeOpen.round();
    if (seconds > 0) {
      setState(() => _status = 'Simulando carga CPU por ${seconds}s...');
      await CpuBurner.runFor(Duration(seconds: seconds));
    }

    setState(() {
      _isWorking = false;
      _status = null;
    });

    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WebViewScreen(
          cpuDuringWebView: _cpuDuringWebView,
          keepMemoryWhileOpen: _keepMemoryWhileWebViewOpen,
        ),
      ),
    );

    // If user chose not to keep memory reserved, release on return.
    if (!_keepMemoryWhileWebViewOpen) {
      setState(() {
        MemoryHog.clear();
      });
    }
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({
    super.key,
    required this.cpuDuringWebView,
    required this.keepMemoryWhileOpen,
  });

  final bool cpuDuringWebView;
  final bool keepMemoryWhileOpen;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  CpuBurnerHandle? _burnerHandle;

  static const String _meetUrl = 'https://meet.google.com/uqm-gtge-tcr';

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
          },
          onNavigationRequest: (request) async {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.navigate;

            // If user clicks meet.google.com link, launch externally (Meet app or browser)
            if (uri.host == 'meet.google.com') {
              await _launchExternal(uri);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadHtmlString(_buildHtml());

    if (widget.cpuDuringWebView) {
      CpuBurner.startIndefinitely().then((h) {
        _burnerHandle = h;
      });
    }
  }

  @override
  void dispose() {
    _burnerHandle?.stop();
    _burnerHandle = null;

    if (!widget.keepMemoryWhileOpen) {
      MemoryHog.clear();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WebView'),
        actions: [
          IconButton(
            tooltip: 'Abrir Meet externo',
            onPressed: () => _launchExternal(Uri.parse(_meetUrl)),
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Align(
              alignment: Alignment.topCenter,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }

  static String _buildHtml() {
    return '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Meet Link</title>
</head>
<body style="font-family: sans-serif; padding: 24px;">
  <h2>Prueba de Google Meet</h2>
  <p>Haz clic en el enlace para intentar abrir Google Meet (app o navegador):</p>
  <p style="margin-top: 18px;">
    <a href="$_meetUrl" style="font-size: 20px;">Abrir Meet: uqm-gtge-tcr</a>
  </p>
  <p style="margin-top: 28px; color: #444;">
    Si el dispositivo tiene poca memoria, este flujo puede ayudar a observar cierres del WebView,
    re-inicios de Activity o fallos al lanzar la app externa.
  </p>
</body>
</html>
''';
  }

  Future<void> _launchExternal(Uri uri) async {
    // Try to launch in external application (Meet app if installed; otherwise browser)
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir externamente.')),
      );
    }
  }
}

/// Holds onto allocated byte buffers to simulate memory pressure.
class MemoryHog {
  static final List<Uint8List> _blocks = <Uint8List>[];

  static int get reservedBytes {
    var total = 0;
    for (final b in _blocks) {
      total += b.lengthInBytes;
    }
    return total;
  }

  static void clear() {
    _blocks.clear();
  }

  /// Tries to reserve approximately [mb] megabytes of memory.
  /// Returns false if it could not allocate the full requested amount.
  static Future<bool> tryReserveMb(int mb) async {
    if (mb <= 0) return true;

    // Allocate in 1MB chunks.
    final targetBytes = mb * 1024 * 1024;
    final currentBytes = reservedBytes;
    if (currentBytes >= targetBytes) return true;

    final toAllocate = targetBytes - currentBytes;
    final chunks = (toAllocate / (1024 * 1024)).ceil();

    try {
      for (var i = 0; i < chunks; i++) {
        _blocks.add(Uint8List(1024 * 1024));
        // Small async yield so UI doesn't fully lock up.
        if (i % 8 == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// CPU burner based on isolate. Useful for stressing the device while keeping the UI responsive.
class CpuBurner {
  static Future<void> runFor(Duration duration) async {
    final h = await startIndefinitely();
    await Future<void>.delayed(duration);
    await h.stop();
  }

  static Future<CpuBurnerHandle> startIndefinitely() async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(_entryPoint, ready.sendPort);
    final sendPort = await ready.first as SendPort;
    return CpuBurnerHandle._(isolate, sendPort);
  }

  static void _entryPoint(SendPort mainSendPort) {
    final control = ReceivePort();
    mainSendPort.send(control.sendPort);

    var stop = false;
    control.listen((msg) {
      if (msg == 'stop') {
        stop = true;
      }
    });

    // Busy loop with cheap math operations.
    final rnd = Random(42);
    var acc = 0;

    while (!stop) {
      for (var i = 0; i < 200000; i++) {
        // Linear congruential + xor to keep CPU busy.
        acc = (acc * 1664525 + 1013904223) & 0x7fffffff;
        acc ^= rnd.nextInt(1 << 30);
      }
      // Prevent the compiler from optimizing away.
      if (acc == -1) {
        // no-op
      }
    }

    control.close();
  }
}

class CpuBurnerHandle {
  CpuBurnerHandle._(this._isolate, this._sendPort);

  final Isolate _isolate;
  final SendPort _sendPort;

  Future<void> stop() async {
    try {
      _sendPort.send('stop');
    } catch (_) {
      // ignore
    }

    // Give the isolate a moment to exit its loop.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    _isolate.kill(priority: Isolate.immediate);
  }
}
