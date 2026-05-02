import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/secure_storage_service.dart';

final appLocaleControllerProvider =
    StateNotifierProvider<AppLocaleController, Locale>((Ref ref) {
      return AppLocaleController(ref.watch(secureStorageServiceProvider));
    });

class AppLocaleController extends StateNotifier<Locale> {
  AppLocaleController(this._storage) : super(english) {
    _load();
  }

  static const Locale english = Locale('en');
  static const Locale myanmar = Locale('my');
  static const List<Locale> supportedLocales = <Locale>[english, myanmar];

  final SecureStorageService _storage;

  Future<void> _load() async {
    final String? savedCode = await _storage.getPreferredAppLocaleCode();
    if (savedCode == null) {
      return;
    }
    state = _localeFromCode(savedCode);
  }

  Future<void> setLocale(Locale locale) async {
    final Locale normalized = _localeFromCode(locale.languageCode);
    if (state == normalized) {
      return;
    }
    state = normalized;
    await _storage.savePreferredAppLocaleCode(normalized.languageCode);
  }

  Future<void> useEnglish() => setLocale(english);

  Future<void> useMyanmar() => setLocale(myanmar);

  Locale _localeFromCode(String languageCode) {
    switch (languageCode.trim().toLowerCase()) {
      case 'my':
        return myanmar;
      case 'en':
      default:
        return english;
    }
  }
}
