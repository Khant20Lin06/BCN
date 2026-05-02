import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../l10n/app_localizations.dart';

class ItemScanPage extends StatefulWidget {
  const ItemScanPage({super.key});

  @override
  State<ItemScanPage> createState() => _ItemScanPageState();
}

class _ItemScanPageState extends State<ItemScanPage>
    with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );

  bool _handled = false;
  bool _starting = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startScanner());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && !_handled) {
      unawaited(_restartScanner());
    }
  }

  Future<void> _startScanner() async {
    if (!mounted || _handled) {
      return;
    }
    setState(() {
      _starting = true;
    });
    try {
      await _controller.start();
    } catch (_) {
      // The widget's errorBuilder will render the scanner error state.
    } finally {
      if (mounted && !_handled) {
        setState(() {
          _starting = false;
        });
      }
    }
  }

  Future<void> _restartScanner() async {
    try {
      await _controller.stop();
    } catch (_) {
      // Ignore stop failures and try to start again.
    }
    await _startScanner();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) {
      return;
    }
    String? value;
    for (final Barcode barcode in capture.barcodes) {
      final String candidate = (barcode.rawValue ?? '').trim();
      if (candidate.isNotEmpty) {
        value = candidate;
        break;
      }
    }

    if (value == null || value.isEmpty) {
      return;
    }

    _handled = true;
    unawaited(_controller.stop());
    Navigator.of(context).pop<String>(value);
  }

  String _errorMessageFor(MobileScannerException error) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return l10n.cameraPermissionRequiredToScanBarcodesMessage;
      case MobileScannerErrorCode.unsupported:
        return l10n.deviceDoesNotSupportBarcodeScanningMessage;
      case MobileScannerErrorCode.controllerAlreadyInitialized:
      case MobileScannerErrorCode.controllerDisposed:
      case MobileScannerErrorCode.controllerUninitialized:
      case MobileScannerErrorCode.genericError:
        final String details = (error.errorDetails?.message ?? '').trim();
        if (details.isNotEmpty) {
          return details;
        }
        return l10n.unableToStartBarcodeScannerMessage;
    }
  }

  Widget _buildErrorState(
    BuildContext context,
    MobileScannerException error,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final bool canOpenSettings =
        error.errorCode == MobileScannerErrorCode.permissionDenied;

    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 42,
                  color: theme.colorScheme.onInverseSurface,
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.barcodeScannerUnavailableTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessageFor(error),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _restartScanner,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.tryAgainLabel),
                ),
                if (canOpenSettings) ...<Widget>[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      unawaited(openAppSettings());
                    },
                    icon: const Icon(Icons.settings_rounded),
                    label: Text(l10n.openSettingsLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text(
              l10n.startingCameraLabel,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.scanBarcodeQrTitle)),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              placeholderBuilder: (BuildContext context, Widget? child) {
                return _buildPlaceholder();
              },
              errorBuilder: (
                BuildContext context,
                MobileScannerException error,
                Widget? child,
              ) {
                return _buildErrorState(context, error);
              },
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black.withValues(alpha: 0.45),
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.pointCameraAtBarcodeOrQrMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
          if (_starting)
            Positioned(
              top: 16,
              right: 16,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.preparingScannerLabel,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
