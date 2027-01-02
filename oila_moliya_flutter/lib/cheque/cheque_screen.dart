import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../client.dart';
import '../telegram/telegram_web_app.dart';
import 'cheque.dart';

/// How the scan of one cheque ended.
class ChequeOutcome {
  const ChequeOutcome(this.qr, {this.details, this.later = false});

  final ChequeQr qr;

  /// Null when the page could not be read.
  final ChequeDetails? details;

  /// The cheque was kept to be filled in when there is internet.
  final bool later;
}

/// Lets the virtual-phone check stand in for the camera and the tax site.
class ChequeTestHooks {
  /// Returns what the camera "saw".
  static String? Function()? fakeScan;

  /// Returns the page's text, or null as if there were no internet.
  static Future<String?> Function(String url)? fakePageText;
}

/// Opens the camera to scan a cheque's QR code (or starts from [qr]), then
/// reads the cheque's page on the tax site. Pops a [ChequeOutcome], or null.
Future<ChequeOutcome?> scanCheque(BuildContext context, {ChequeQr? qr}) =>
    Navigator.of(context).push<ChequeOutcome>(
      MaterialPageRoute(builder: (_) => ChequeScreen(qr: qr)),
    );

enum _Phase { scanning, reading, failed }

class ChequeScreen extends StatefulWidget {
  const ChequeScreen({super.key, this.qr});

  final ChequeQr? qr;

  @override
  State<ChequeScreen> createState() => _ChequeScreenState();
}

class _ChequeScreenState extends State<ChequeScreen> {
  static const _timeout = Duration(seconds: 30);

  _Phase _phase = _Phase.scanning;
  ChequeQr? _qr;
  String? _scanProblem;
  MobileScannerController? _camera;
  WebViewController? _web;
  Timer? _poll;
  DateTime _startedAt = DateTime.now();
  bool _pageFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.qr != null) {
      _startReading(widget.qr!);
    } else if (ChequeTestHooks.fakeScan != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onCode(ChequeTestHooks.fakeScan!()),
      );
    } else if (kIsWeb) {
      // The Telegram Mini App: Telegram's own scanner, opened at once.
      WidgetsBinding.instance.addPostFrameCallback((_) => _scanInTelegram());
    } else {
      _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  /// Telegram's scanner stays open until it sees a tax cheque's code.
  Future<void> _scanInTelegram() async {
    if (!TelegramWebApp.canScanQr) {
      setState(
        () => _scanProblem =
            'Bu Telegram’da QR skaner yoʻq. Chekni telefondagi Telegram’da '
            'skanerlang yoki summani oʻzingiz yozing.',
      );
      return;
    }
    final text = await TelegramWebApp.scanQr(
      'Chekning pastidagi QR kodni koʻrsating',
      accept: (t) => ChequeQr.parse(t) != null,
    );
    if (!mounted || _phase != _Phase.scanning) return;
    if (text == null) {
      // Closed without a code: back to where the scan started.
      Navigator.pop(context);
      return;
    }
    _onCode(text);
  }

  void _onCode(String? raw) {
    if (_phase != _Phase.scanning) return;
    final qr = ChequeQr.parse(raw);
    if (qr == null) {
      setState(
        () => _scanProblem =
            'Bu soliq cheki QR kodi emas. Chekning pastidagi QR kodni '
            'koʻrsating.',
      );
      return;
    }
    _camera?.stop();
    _startReading(qr);
  }

  void _startReading(ChequeQr qr) {
    _poll?.cancel();
    setState(() {
      _qr = qr;
      _phase = _Phase.reading;
      _pageFailed = false;
      _startedAt = DateTime.now();
    });
    final fake = ChequeTestHooks.fakePageText;
    if (fake != null) {
      fake(qr.url).then((text) {
        if (!mounted) return;
        final details = text == null ? null : parseChequeText(text);
        if (details == null) {
          setState(() => _phase = _Phase.failed);
        } else {
          Navigator.pop(context, ChequeOutcome(qr, details: details));
        }
      });
      return;
    }
    if (kIsWeb) {
      // A browser page cannot open the tax site; the server reads it.
      client.cheque
          .pageText(qr.url)
          .timeout(_timeout)
          .then<String?>((t) => t, onError: (Object _) => null)
          .then((text) {
            if (!mounted || _phase != _Phase.reading || _qr != qr) return;
            final details = text == null ? null : parseChequeText(text);
            if (details == null) {
              setState(() => _phase = _Phase.failed);
            } else {
              Navigator.pop(context, ChequeOutcome(qr, details: details));
            }
          });
      return;
    }
    final web = _web ??= WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted);
    web.setNavigationDelegate(
      NavigationDelegate(
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) _pageFailed = true;
        },
      ),
    );
    web.loadRequest(Uri.parse(qr.url));
    _poll = Timer.periodic(const Duration(milliseconds: 800), (_) => _check());
  }

  Future<void> _check() async {
    final qr = _qr;
    final web = _web;
    if (qr == null || web == null || _phase != _Phase.reading) return;
    if (_pageFailed || DateTime.now().difference(_startedAt) > _timeout) {
      _poll?.cancel();
      if (mounted) setState(() => _phase = _Phase.failed);
      return;
    }
    try {
      final result = await web.runJavaScriptReturningResult(
        'document.body ? document.body.innerText : ""',
      );
      var text = '$result';
      if (text.startsWith('"')) text = jsonDecode(text) as String;
      final details = parseChequeText(text);
      if (details != null && mounted && _phase == _Phase.reading) {
        _poll?.cancel();
        Navigator.pop(context, ChequeOutcome(qr, details: details));
      }
    } catch (_) {
      // The page is still loading.
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _phase == _Phase.scanning ? 'Chekni skanerlash' : 'Chek',
        ),
      ),
      body: switch (_phase) {
        _Phase.scanning => _scanner(scheme),
        _Phase.reading => _reading(scheme),
        _Phase.failed => _failed(scheme),
      },
    );
  }

  Widget _scanner(ColorScheme scheme) {
    if (kIsWeb) return _telegramScanner(scheme);
    final camera = _camera;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (camera != null)
          MobileScanner(
            controller: camera,
            onDetect: (capture) {
              for (final b in capture.barcodes) {
                if (b.rawValue != null) {
                  _onCode(b.rawValue);
                  return;
                }
              }
            },
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? 'Kameraga ruxsat berilmadi. Telefon sozlamalarida '
                            '“Oila moliyasi” ilovasiga kamera ruxsatini bering.'
                      : 'Kamerani ochib boʻlmadi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 32,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _scanProblem ??
                    'Chekdagi QR kodni ramkaga toʻgʻrilang. Summa va doʻkon '
                        'nomi soliq saytidagi chekdan olinadi.',
                key: const Key('cheque-scan-hint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _scanProblem == null ? null : scheme.error,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// In the Mini App the scanner is Telegram's own window over this one.
  Widget _telegramScanner(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.qr_code_scanner_rounded, size: 56, color: scheme.primary),
          const SizedBox(height: 16),
          Text(
            _scanProblem ??
                'Chekdagi QR kodni Telegram skaneriga koʻrsating. Summa va '
                    'doʻkon nomi soliq saytidagi chekdan olinadi.',
            key: const Key('cheque-scan-hint'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _scanProblem == null ? null : scheme.error,
            ),
          ),
          const SizedBox(height: 24),
          if (TelegramWebApp.canScanQr)
            FilledButton.icon(
              onPressed: _scanInTelegram,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Skanerni ochish'),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Orqaga'),
          ),
        ],
      ),
    );
  }

  Widget _reading(ColorScheme scheme) {
    final web = _web;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (web != null) WebViewWidget(controller: web),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: Text('Chek oʻqilmoqda…')),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Bekor qilish'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _failed(ColorScheme scheme) {
    final qr = _qr!;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.wifi_off_rounded, size: 48, color: scheme.outline),
          const SizedBox(height: 16),
          const Text(
            'Chekni soliq saytidan oʻqib boʻlmadi. Internet yoʻq boʻlishi '
            'yoki sayt javob bermayotgan boʻlishi mumkin.',
            key: Key('cheque-failed'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('cheque-later'),
            onPressed: () =>
                Navigator.pop(context, ChequeOutcome(qr, later: true)),
            child: const Text('Keyinroq toʻldirish'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _startReading(qr),
            child: const Text('Qayta urinish'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context, ChequeOutcome(qr)),
            child: const Text('Summani oʻzim yozaman'),
          ),
        ],
      ),
    );
  }
}
