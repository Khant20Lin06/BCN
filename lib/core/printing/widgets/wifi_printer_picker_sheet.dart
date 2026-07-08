import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../thermal_printer_config.dart';
import '../wifi_printer_config.dart';
import '../wifi_receipt_service.dart';

// ── IP address formatter ──────────────────────────────────────────────────
//
// Rule: digits only from user.  Dots are inserted automatically.
//   • Octet 1 & 2 : exactly 3 digits → auto-dot  (e.g. 192. 168.)
//   • Octet 3     : exactly 3 digits → auto-dot  (e.g. 1.)
//   • Octet 4     : exactly 3 digits → stop (no trailing dot)
//
// Example keystrokes: 1 9 2 1 6 8 1 1 0 0
//   → "1" → "19" → "192." → "192.1" → "192.16" → "192.168." →
//     "192.168.1" → "192.168.1." →  "192.168.1.10" → "192.168.1.100"
//
// No clamping — user sees exactly the digits they typed.

// ── IP octet formatter ────────────────────────────────────────────────────
// Fixed octet sizes: [3, 3, 1, 3]  →  XXX.XXX.X.XXX  (e.g. 192.168.1.100)
// Strategy: extract all digits, distribute into octets by max size.
// Auto-inserts dots. User-typed dots advance to the next octet early.
class _IpFormatter extends TextInputFormatter {
  static const List<int> _maxLen = <int>[3, 3, 1, 3];

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final bool isDeleting = newValue.text.length < oldValue.text.length;
    final String raw = newValue.text.replaceAll(RegExp(r'[^\d.]'), '');

    if (raw.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Split by user-typed dots first — respects manual dot presses.
    // Then for each segment distribute digits into octets by maxLen.
    final List<String> segments = raw.split('.');
    final List<String> octets = <String>[];

    for (int si = 0; si < segments.length && octets.length < 4; si++) {
      String remaining = segments[si];

      // Distribute digits of this segment into consecutive octets.
      while (remaining.isNotEmpty && octets.length < 4) {
        final int maxDigits = _maxLen[octets.length];
        final String take = remaining.length > maxDigits
            ? remaining.substring(0, maxDigits)
            : remaining;
        remaining = remaining.substring(take.length);
        octets.add(take);
      }
    }

    final StringBuffer buf = StringBuffer(octets.join('.'));

    // Auto-append dot when the last octet just became full (typing forward).
    if (!isDeleting && octets.isNotEmpty && octets.length < 4) {
      if (octets.last.length == _maxLen[octets.length - 1]) {
        buf.write('.');
      }
    }

    // Preserve trailing dot from user-typed dot (for single-digit octets).
    if (!isDeleting &&
        raw.endsWith('.') &&
        octets.length < 4 &&
        !buf.toString().endsWith('.')) {
      buf.write('.');
    }

    final String result = buf.toString();
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }
}

// ── IP validation helpers ─────────────────────────────────────────────────

/// Validates IPv4 format exactly as the reference spec:
/// 4 octets, each 0–255, non-empty.
bool _isValidIpv4(String ip) {
  final List<String> parts = ip.trim().split('.');
  if (parts.length != 4) return false;
  return parts.every((String p) {
    if (p.isEmpty) return false;
    final int? n = int.tryParse(p);
    return n != null && n >= 0 && n <= 255;
  });
}

/// Returns true for private / loopback ranges only — public IPs are rejected
/// because a local network printer cannot be on a public address.
bool _isPrivateOrLoopbackIp(String ip) {
  if (!_isValidIpv4(ip)) return false;
  final List<int> o = ip.trim().split('.').map(int.parse).toList();
  final int a = o[0];
  final int b = o[1];
  if (a == 10) return true;                          // 10.0.0.0/8
  if (a == 172 && b >= 16 && b <= 31) return true;  // 172.16.0.0/12
  if (a == 192 && b == 168) return true;             // 192.168.0.0/16
  if (a == 127) return true;                         // loopback
  return false;
}


Future<WifiPrinterConfig?> showWifiPrinterPickerSheet(
  BuildContext context, {
  WifiPrinterConfig? savedPrinter,
  ThermalPrinterPaperSize? initialPaperSize,
  WifiReceiptService? wifiReceiptService,
}) {
  return showModalBottomSheet<WifiPrinterConfig>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) => _WifiPrinterPickerSheet(
      savedPrinter: savedPrinter,
      initialPaperSize: initialPaperSize,
      wifiReceiptService: wifiReceiptService,
    ),
  );
}

class _WifiPrinterPickerSheet extends StatefulWidget {
  const _WifiPrinterPickerSheet({
    this.savedPrinter,
    this.initialPaperSize,
    this.wifiReceiptService,
  });

  final WifiPrinterConfig? savedPrinter;
  final ThermalPrinterPaperSize? initialPaperSize;
  final WifiReceiptService? wifiReceiptService;

  @override
  State<_WifiPrinterPickerSheet> createState() =>
      _WifiPrinterPickerSheetState();
}

class _WifiPrinterPickerSheetState extends State<_WifiPrinterPickerSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late ThermalPrinterPaperSize _paperSize;
  bool _testing = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    final WifiPrinterConfig? saved = widget.savedPrinter;
    _paperSize =
        widget.initialPaperSize ??
        saved?.paperSize ??
        ThermalPrinterPaperSize.mm80;
    if (saved != null) {
      _nameController.text = saved.name;
      _ipController.text = saved.ipAddress;
      _portController.text = saved.port.toString();
    } else {
      _portController.text = '9100';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final String ip = _ipController.text.trim();
    final int port = int.tryParse(_portController.text.trim()) ?? 9100;

    setState(() {
      _testing = true;
      _testResult = null;
      _testSuccess = false;
    });

    final WifiReceiptService service =
        widget.wifiReceiptService ?? WifiReceiptService(null);
    String? error;
    try {
      error = await service.testConnection(ip, port);
    } catch (_) {
      error = 'Connection test failed.';
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _testing = false;
      _testSuccess = error == null;
      _testResult = error ?? 'Connected successfully.';
    });
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final String ip = _ipController.text.trim();
    final int port = int.tryParse(_portController.text.trim()) ?? 9100;
    final String name = _nameController.text.trim();
    Navigator.of(context).pop(
      WifiPrinterConfig(
        name: name,
        ipAddress: ip,
        port: port,
        paperSize: _paperSize,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // ── Hero card ──────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.wifi_rounded,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.chooseWifiPrinterTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.wifiPrinterPickerDescription,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Name (optional) ────────────────────────
                  Text(
                    l10n.printerNameLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: l10n.printerNameHint,
                      prefixIcon: const Icon(Icons.label_outline_rounded),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),

                  // ── IP address ─────────────────────────────
                  Text(
                    l10n.ipAddressLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _ipController,
                    decoration: InputDecoration(
                      hintText: l10n.ipAddressHint,
                      prefixIcon: const Icon(Icons.router_outlined),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: <TextInputFormatter>[
                      _IpFormatter(),
                    ],
                    validator: (String? value) {
                      final String ip = (value ?? '').trim();
                      if (ip.isEmpty) {
                        return l10n.ipAddressRequiredMessage;
                      }
                      if (!_isValidIpv4(ip)) {
                        return l10n.ipAddressInvalidMessage;
                      }
                      if (!_isPrivateOrLoopbackIp(ip)) {
                        return l10n.ipAddressNotPrivateMessage;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Port ───────────────────────────────────
                  Text(
                    l10n.portLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _portController,
                    decoration: InputDecoration(
                      hintText: '9100',
                      prefixIcon: const Icon(Icons.settings_ethernet_rounded),
                      helperText: l10n.wifiPrinterPortHelper,
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (String? value) {
                      final int? port = int.tryParse(value?.trim() ?? '');
                      if (port == null || port < 1 || port > 65535) {
                        return l10n.portInvalidMessage;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Paper size ─────────────────────────────
                  Text(
                    l10n.paperSizeLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ThermalPrinterPaperSize.values.map(
                      (ThermalPrinterPaperSize size) {
                        return ChoiceChip(
                          label: Text(size.label),
                          selected: _paperSize == size,
                          onSelected: (_) =>
                              setState(() => _paperSize = size),
                        );
                      },
                    ).toList(growable: false),
                  ),
                  const SizedBox(height: 20),

                  // ── Test connection ────────────────────────
                  if (_testResult != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _testSuccess
                              ? theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.4)
                              : theme.colorScheme.errorContainer
                                  .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _testSuccess
                                ? theme.colorScheme.primary.withValues(
                                    alpha: 0.4,
                                  )
                                : theme.colorScheme.error.withValues(
                                    alpha: 0.4,
                                  ),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              _testSuccess
                                  ? Icons.check_circle_rounded
                                  : Icons.error_outline_rounded,
                              color: _testSuccess
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _testResult!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // ── Action buttons ─────────────────────────
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _testing ? null : _testConnection,
                          icon: _testing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.network_check_rounded),
                          label: Text(
                            _testing
                                ? l10n.testingConnectionLabel
                                : l10n.testConnectionLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _confirm,
                          icon: const Icon(Icons.save_rounded),
                          label: Text(l10n.savePrinterLabel),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
