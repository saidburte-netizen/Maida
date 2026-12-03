import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    required this.locale,
    required this.languageChosen,
    required this.onboardingSeen,
  });

  final Locale locale;
  final bool languageChosen;
  final bool onboardingSeen;

  AppSettings copyWith({
    Locale? locale,
    bool? languageChosen,
    bool? onboardingSeen,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      languageChosen: languageChosen ?? this.languageChosen,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
    );
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
      SettingsController.new,
    );

class SettingsController extends AsyncNotifier<AppSettings> {
  static const _languageKey = 'settings.language';
  static const _languageChosenKey = 'settings.languageChosen';
  static const _onboardingKey = 'settings.onboardingSeen';

  SharedPreferences? _prefs;

  @override
  Future<AppSettings> build() async {
    _prefs = await SharedPreferences.getInstance();
    final code = _prefs!.getString(_languageKey);
    return AppSettings(
      locale: code == null ? const Locale('en') : Locale(code),
      languageChosen: _prefs!.getBool(_languageChosenKey) ?? false,
      onboardingSeen: _prefs!.getBool(_onboardingKey) ?? false,
    );
  }

  Future<void> setLanguage(Locale locale) async {
    final current =
        state.valueOrNull ??
        const AppSettings(
          locale: Locale('en'),
          languageChosen: false,
          onboardingSeen: false,
        );
    final next = current.copyWith(locale: locale, languageChosen: true);
    state = AsyncData(next);
    await _prefs?.setString(_languageKey, locale.languageCode);
    await _prefs?.setBool(_languageChosenKey, true);
  }

  Future<void> markOnboardingSeen() async {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(onboardingSeen: true));
    await _prefs?.setBool(_onboardingKey, true);
  }
}
