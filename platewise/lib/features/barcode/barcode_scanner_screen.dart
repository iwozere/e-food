import 'package:material_ui/material_ui.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Stands in for the scanner camera: a view to show and the barcodes to
/// report. Only the help recordings (integration_test/help_scenes) set it.
class ScannerOverride {
  final Widget view;
  final Stream<String> codes;
  const ScannerOverride({required this.view, required this.codes});
}

final scannerOverrideProvider = Provider<ScannerOverride?>((_) => null);

class BarcodeScannerScreen extends ConsumerStatefulWidget {
  final bool pickMode;

  /// Continuous mode (CR-07-B.3): each scan is handed to this callback and the
  /// camera stays open; the returned text is shown as a toast. "Done" closes.
  final Future<String> Function(String barcode)? onContinuousScan;

  const BarcodeScannerScreen(
      {super.key, this.pickMode = false, this.onContinuousScan});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  late final ScannerOverride? _override = ref.read(scannerOverrideProvider);
  late final MobileScannerController? _controller =
      _override == null ? MobileScannerController() : null;
  StreamSubscription<String>? _demoCodes;
  bool _handled = false;

  // Continuous mode: the same code within 3 s is one scan, and a lookup runs
  // before the next one is taken.
  String? _lastCode;
  DateTime? _lastAt;
  bool _busy = false;
  int _scanned = 0;

  @override
  void initState() {
    super.initState();
    _demoCodes = _override?.codes.listen((code) =>
        _onDetect(BarcodeCapture(barcodes: [Barcode(rawValue: code)])));
  }

  @override
  void dispose() {
    _demoCodes?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final barcode = capture.barcodes.firstOrNull;
    final raw = barcode?.rawValue;
    if (raw == null || raw.isEmpty) return;

    // Basic EAN/UPC sanity: digits only, 8–14 chars.
    if (!RegExp(r'^\d{8,14}$').hasMatch(raw)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).barcodeScanError)),
      );
      return;
    }

    if (widget.onContinuousScan != null) {
      _continuous(raw);
      return;
    }

    _handled = true;
    HapticFeedback.mediumImpact();
    _controller?.stop();
    _navigateToResult(raw);
  }

  Future<void> _continuous(String code) async {
    final now = DateTime.now();
    if (_busy ||
        (code == _lastCode &&
            _lastAt != null &&
            now.difference(_lastAt!) < const Duration(seconds: 3))) {
      return;
    }
    _busy = true;
    _lastCode = code;
    _lastAt = now;
    HapticFeedback.mediumImpact();
    try {
      final message = await widget.onContinuousScan!(code);
      if (!mounted) return;
      setState(() => _scanned++);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(message), duration: const Duration(seconds: 2)));
    } finally {
      _busy = false;
      // Measured from the end of the lookup, so a slow lookup isn't followed
      // by a second add of the same product still in view.
      _lastAt = DateTime.now();
    }
  }

  // Push (not pushReplacement) so the result can be forwarded back to whoever
  // pushed /scan. pushReplacement would complete the /scan future with null
  // immediately, breaking the pickMode result-passing chain.
  Future<void> _navigateToResult(String barcode) async {
    final result = await context.push<Map<String, dynamic>?>(
      '/barcode-result',
      extra: {'barcode': barcode, 'pickMode': widget.pickMode},
    );
    if (mounted) context.pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l.captureScanBarcode),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (widget.onContinuousScan != null)
            TextButton(
              onPressed: () => context.pop(),
              child: Text(l.fridgeScanDone,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: Stack(
        children: [
          _override?.view ??
              MobileScanner(
                controller: _controller!,
                onDetect: _onDetect,
              ),
          // Viewfinder overlay
          Center(
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.accent, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.55),
            child: Text(
              widget.onContinuousScan != null
                  ? l.fridgeScanCount(_scanned)
                  : l.barcodeScanHint,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
