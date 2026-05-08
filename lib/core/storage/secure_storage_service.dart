import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../printing/thermal_printer_config.dart';
import '../printing/printer_interface.dart';
import '../printing/usb_printer_config.dart';
import '../../app/theme/theme_customization.dart';
import '../permissions/permission_flags.dart';
import '../../features/auth/domain/entities/session_entity.dart';

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return const SecureStorageService(FlutterSecureStorage());
});

class SecureStorageService {
  const SecureStorageService(this._storage);

  static const String _sessionKey = 'session_payload';
  static const String _preferredBaseUrlKey = 'preferred_base_url';
  static const String _themeCustomizationKey = 'theme_customization';
  static const String _preferredThermalPrinterKey = 'preferred_thermal_printer';
  static const String _preferredThermalPrintFormatKey =
      'preferred_thermal_print_format';
  static const String _preferredUsbPrinterKey = 'preferred_usb_printer';
  static const String _preferredUsbPrintFormatKey =
      'preferred_usb_print_format';
  static const String _preferredPrinterInterfaceKey =
      'preferred_printer_interface';
  static const String _preferredEscPosImageFallbackKey =
      'preferred_esc_pos_image_fallback';
  static const String _preferredAppLocaleKey = 'preferred_app_locale';
  static const String _preferredDateFormatKey = 'preferred_date_format';
  static const String _preferredAvailableBatchDateKey =
      'preferred_available_batch_date';
  static const String _preferredAvailableBatchFiltersKey =
      'preferred_available_batch_filters';
  static const String _showStandaloneReceiptFormKey =
      'show_standalone_receipt_form';
  static const String _showStandaloneReceiptFormInitializedKey =
      'show_standalone_receipt_form_initialized';
  static const String _showStandaloneReceiptFormDefaultOffMigrationKey =
      'show_standalone_receipt_form_default_off_migrated';

  final FlutterSecureStorage _storage;

  Future<void> saveSession(SessionEntity session) async {
    final String normalizedBaseUrl = _normalizeBaseUrl(session.baseUrl);
    await _storage.write(
      key: _sessionKey,
      value: jsonEncode(<String, Object?>{
        'baseUrl': normalizedBaseUrl,
        'username': session.username,
        'cookieHeader': session.cookieHeader,
        'roles': session.roles,
        'hasDeskAccess': session.hasDeskAccess,
        'permissions': session.permissions.map(
          (String key, PermissionFlags value) =>
              MapEntry<String, Object?>(key, value.toJson()),
        ),
      }),
    );
    await savePreferredBaseUrl(normalizedBaseUrl);
  }

  Future<SessionEntity?> getSession() async {
    final String? raw = await _readSafely(_sessionKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final Map<String, dynamic>? map = _decodeJsonMap(raw, _sessionKey);
    if (map == null) {
      return null;
    }
    final List<dynamic> rawRoles =
        (map['roles'] as List<dynamic>?) ?? const <dynamic>[];
    final List<String> roles = rawRoles
        .whereType<String>()
        .map((String role) => role.trim())
        .where((String role) => role.isNotEmpty)
        .toList(growable: false);
    final Map<String, dynamic> rawPermissions =
        (map['permissions'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final Map<String, PermissionFlags> permissions =
        <String, PermissionFlags>{};
    rawPermissions.forEach((String key, dynamic value) {
      if (value is Map<String, dynamic>) {
        permissions[key] = PermissionFlags.fromJson(value);
      } else if (value is Map) {
        permissions[key] = PermissionFlags.fromJson(
          Map<String, dynamic>.from(value),
        );
      }
    });

    return SessionEntity(
      baseUrl: _normalizeBaseUrl(map['baseUrl'] as String? ?? ''),
      username: map['username'] as String,
      cookieHeader: map['cookieHeader'] as String,
      roles: roles,
      hasDeskAccess: map['hasDeskAccess'] as bool? ?? false,
      permissions: permissions,
    );
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _sessionKey);
  }

  Future<void> savePreferredBaseUrl(String baseUrl) async {
    await _storage.write(
      key: _preferredBaseUrlKey,
      value: _normalizeBaseUrl(baseUrl),
    );
  }

  Future<String?> getPreferredBaseUrl() async {
    final String? raw = await _readSafely(_preferredBaseUrlKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return _normalizeBaseUrl(raw);
  }

  Future<void> clearPreferredBaseUrl() async {
    await _storage.delete(key: _preferredBaseUrlKey);
  }

  Future<void> clearServerConfiguration() async {
    await clearSession();
    await clearPreferredBaseUrl();
    await clearPreferredDateFormat();
    await clearPreferredAvailableBatchDate();
    await clearPreferredAvailableBatchFilters();
  }

  Future<void> saveThemeCustomization(ThemeCustomization customization) async {
    await _storage.write(
      key: _themeCustomizationKey,
      value: jsonEncode(customization.toJson()),
    );
  }

  Future<ThemeCustomization?> getThemeCustomization() async {
    final String? raw = await _readSafely(_themeCustomizationKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final Map<String, dynamic>? map = _decodeJsonMap(
      raw,
      _themeCustomizationKey,
    );
    if (map == null) {
      return null;
    }
    return ThemeCustomization.fromJson(map);
  }

  Future<void> savePreferredThermalPrinter(ThermalPrinterConfig printer) async {
    await _storage.write(
      key: _preferredThermalPrinterKey,
      value: jsonEncode(printer.toJson()),
    );
  }

  Future<ThermalPrinterConfig?> getPreferredThermalPrinter() async {
    final String? raw = await _readSafely(_preferredThermalPrinterKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final Map<String, dynamic>? map = _decodeJsonMap(
      raw,
      _preferredThermalPrinterKey,
    );
    if (map == null) {
      return null;
    }
    return ThermalPrinterConfig.fromJson(map);
  }

  Future<void> clearPreferredThermalPrinter() async {
    await _storage.delete(key: _preferredThermalPrinterKey);
  }

  Future<void> savePreferredThermalPrintFormat(String? printFormat) async {
    final String normalized = (printFormat ?? '').trim();
    await _storage.write(
      key: _preferredThermalPrintFormatKey,
      value: normalized,
    );
  }

  Future<String?> getPreferredThermalPrintFormat() async {
    final String? raw = await _readSafely(_preferredThermalPrintFormatKey);
    if (raw == null) {
      return null;
    }
    final String normalized = raw.trim();
    return normalized.isEmpty ? null : normalized;
  }

  Future<void> clearPreferredThermalPrintFormat() async {
    await _storage.delete(key: _preferredThermalPrintFormatKey);
  }

  Future<void> savePreferredUsbPrinter(UsbPrinterConfig printer) async {
    await _storage.write(
      key: _preferredUsbPrinterKey,
      value: jsonEncode(printer.toJson()),
    );
  }

  Future<UsbPrinterConfig?> getPreferredUsbPrinter() async {
    final String? raw = await _readSafely(_preferredUsbPrinterKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final Map<String, dynamic>? map = _decodeJsonMap(
      raw,
      _preferredUsbPrinterKey,
    );
    if (map == null) {
      return null;
    }
    return UsbPrinterConfig.fromJson(map);
  }

  Future<void> clearPreferredUsbPrinter() async {
    await _storage.delete(key: _preferredUsbPrinterKey);
  }

  Future<void> savePreferredUsbPrintFormat(String? printFormat) async {
    final String normalized = (printFormat ?? '').trim();
    await _storage.write(key: _preferredUsbPrintFormatKey, value: normalized);
  }

  Future<String?> getPreferredUsbPrintFormat() async {
    final String? raw = await _readSafely(_preferredUsbPrintFormatKey);
    if (raw == null) {
      return null;
    }
    final String normalized = raw.trim();
    return normalized.isEmpty ? null : normalized;
  }

  Future<void> clearPreferredUsbPrintFormat() async {
    await _storage.delete(key: _preferredUsbPrintFormatKey);
  }

  Future<void> savePreferredPrinterInterface(PrinterInterface value) async {
    await _storage.write(key: _preferredPrinterInterfaceKey, value: value.name);
  }

  Future<PrinterInterface?> getPreferredPrinterInterface() async {
    final String? raw = await _readSafely(_preferredPrinterInterfaceKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return PrinterInterface.fromJson(raw);
  }

  Future<void> clearPreferredPrinterInterface() async {
    await _storage.delete(key: _preferredPrinterInterfaceKey);
  }

  Future<void> savePreferredEscPosImageFallbackEnabled(bool enabled) async {
    await _storage.write(
      key: _preferredEscPosImageFallbackKey,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<bool?> getPreferredEscPosImageFallbackEnabled() async {
    final String? raw = await _readSafely(_preferredEscPosImageFallbackKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final String normalized = raw.trim().toLowerCase();
    if (normalized == 'true') {
      return true;
    }
    if (normalized == 'false') {
      return false;
    }
    return null;
  }

  Future<void> clearPreferredEscPosImageFallbackEnabled() async {
    await _storage.delete(key: _preferredEscPosImageFallbackKey);
  }

  Future<void> savePreferredAppLocaleCode(String languageCode) async {
    await _storage.write(
      key: _preferredAppLocaleKey,
      value: languageCode.trim().toLowerCase(),
    );
  }

  Future<String?> getPreferredAppLocaleCode() async {
    final String? raw = await _readSafely(_preferredAppLocaleKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final String normalized = raw.trim().toLowerCase();
    if (normalized == 'en' || normalized == 'my') {
      return normalized;
    }
    return null;
  }

  Future<void> clearPreferredAppLocaleCode() async {
    await _storage.delete(key: _preferredAppLocaleKey);
  }

  Future<void> savePreferredDateFormat(String dateFormat) async {
    await _storage.write(
      key: _preferredDateFormatKey,
      value: dateFormat.trim(),
    );
  }

  Future<String?> getPreferredDateFormat() async {
    final String? raw = await _readSafely(_preferredDateFormatKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return raw.trim();
  }

  Future<void> clearPreferredDateFormat() async {
    await _storage.delete(key: _preferredDateFormatKey);
  }

  Future<void> savePreferredAvailableBatchDate(String serverDate) async {
    await _storage.write(
      key: _preferredAvailableBatchDateKey,
      value: serverDate.trim(),
    );
  }

  Future<String?> getPreferredAvailableBatchDate() async {
    final String? raw = await _readSafely(_preferredAvailableBatchDateKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return raw.trim();
  }

  Future<void> clearPreferredAvailableBatchDate() async {
    await _storage.delete(key: _preferredAvailableBatchDateKey);
  }

  Future<void> savePreferredAvailableBatchFilters(
    Map<String, dynamic> filters,
  ) async {
    await _storage.write(
      key: _preferredAvailableBatchFiltersKey,
      value: jsonEncode(filters),
    );
  }

  Future<Map<String, dynamic>?> getPreferredAvailableBatchFilters() async {
    final String? raw = await _readSafely(_preferredAvailableBatchFiltersKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return _decodeJsonMap(raw, _preferredAvailableBatchFiltersKey);
  }

  Future<void> saveShowStandaloneReceiptForm(bool visible) async {
    await _storage.write(
      key: _showStandaloneReceiptFormKey,
      value: visible ? 'true' : 'false',
    );
    await _storage.write(
      key: _showStandaloneReceiptFormInitializedKey,
      value: 'true',
    );
    await _storage.write(
      key: _showStandaloneReceiptFormDefaultOffMigrationKey,
      value: 'true',
    );
  }

  Future<bool?> getShowStandaloneReceiptForm() async {
    final String? migrated = await _readSafely(
      _showStandaloneReceiptFormDefaultOffMigrationKey,
    );
    if (migrated?.trim().toLowerCase() != 'true') {
      await saveShowStandaloneReceiptForm(false);
      return false;
    }
    final String? initialized = await _readSafely(
      _showStandaloneReceiptFormInitializedKey,
    );
    if (initialized?.trim().toLowerCase() != 'true') {
      await saveShowStandaloneReceiptForm(false);
      return false;
    }
    final String? raw = await _readSafely(_showStandaloneReceiptFormKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final String normalized = raw.trim().toLowerCase();
    if (normalized == 'true') {
      return true;
    }
    if (normalized == 'false') {
      return false;
    }
    return null;
  }

  Future<void> clearShowStandaloneReceiptForm() async {
    await _storage.delete(key: _showStandaloneReceiptFormKey);
    await _storage.delete(key: _showStandaloneReceiptFormInitializedKey);
    await _storage.delete(
      key: _showStandaloneReceiptFormDefaultOffMigrationKey,
    );
  }

  Future<String?> _readSafely(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException {
      await _deleteQuietly(key);
      return null;
    }
  }

  Map<String, dynamic>? _decodeJsonMap(String raw, String key) {
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      _deleteQuietly(key);
    }
    return null;
  }

  Future<void> _deleteQuietly(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Best-effort cleanup for unreadable or malformed secure storage values.
    }
  }

  Future<void> clearPreferredAvailableBatchFilters() async {
    await _storage.delete(key: _preferredAvailableBatchFiltersKey);
  }

  String _normalizeBaseUrl(String baseUrl) {
    final String trimmed = _stripUnsafeUrlChars(baseUrl).trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  String _stripUnsafeUrlChars(String value) {
    final StringBuffer buffer = StringBuffer();
    for (final int rune in value.runes) {
      if (rune < 0x20 || rune == 0x7f) {
        continue;
      }
      buffer.writeCharCode(rune);
    }
    return buffer.toString();
  }
}
