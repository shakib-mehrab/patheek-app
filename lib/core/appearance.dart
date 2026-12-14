// Light / dark / follow-the-phone. Stored like the language, and the app rebuilds when it changes.
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Appearance {
  static const _key = 'pathik.theme.v1';
  static final mode = ValueNotifier<ThemeMode>(ThemeMode.system);
  static final _platform = ValueNotifier<Brightness>(SchedulerBinding.instance.platformDispatcher.platformBrightness);

  /// Fires when either the chosen mode or the phone's own setting changes.
  static final Listenable changes = Listenable.merge([mode, _platform]);

  static Brightness get brightness => switch (mode.value) {
        ThemeMode.light => Brightness.light,
        ThemeMode.dark => Brightness.dark,
        ThemeMode.system => _platform.value,
      };

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    mode.value = ThemeMode.values.firstWhere((m) => m.name == p.getString(_key), orElse: () => ThemeMode.system);
    final d = SchedulerBinding.instance.platformDispatcher;
    d.onPlatformBrightnessChanged = () => _platform.value = d.platformBrightness;
  }

  static Future<void> set(ThemeMode m) async {
    mode.value = m;
    (await SharedPreferences.getInstance()).setString(_key, m.name);
  }
}
