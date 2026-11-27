import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'en_strings.dart';

/// App UI language. Arabic is the source language; on iOS/Android English
/// follows the device language by default. Either can be picked from the menu.
class AppLanguage {
  static const _prefKey = 'app_language';
  static final ValueNotifier<bool> english = ValueNotifier(false);

  static bool get isEnglish => english.value;
  static TextDirection get dir => isEnglish ? TextDirection.ltr : TextDirection.rtl;
  static Locale get locale => Locale(isEnglish ? 'en' : 'ar');

  static Future<void> init() async {
    final saved = (await SharedPreferences.getInstance()).getString(_prefKey);
    english.value = saved != null
        ? saved == 'en'
        // The website stays Arabic by default; the apps follow the device.
        : !kIsWeb && PlatformDispatcher.instance.locale.languageCode != 'ar';
  }

  static Future<void> setEnglish(bool value) async {
    english.value = value;
    await (await SharedPreferences.getInstance()).setString(_prefKey, value ? 'en' : 'ar');
  }
}

extension Tr on String {
  /// This Arabic UI text in the current app language.
  String get tr => AppLanguage.isEnglish ? (kEnglish[this] ?? this) : this;

  /// Like [tr] for text with `{placeholders}`.
  String trf(Map<String, Object?> args) {
    var s = tr;
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}
