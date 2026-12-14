// Bookmarks kept on the device (no login needed), like the web app's localStorage "saved" list.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedItem {
  final String key, title, subtitle, route;
  SavedItem(this.key, this.title, this.subtitle, this.route);
  Map<String, String> toJson() => {'key': key, 'title': title, 'subtitle': subtitle, 'route': route};
  factory SavedItem.fromJson(Map j) => SavedItem(j['key'], j['title'], j['subtitle'] ?? '', j['route']);
}

class Saved {
  static const _k = 'pathik.saved.v1';
  static final ValueNotifier<List<SavedItem>> items = ValueNotifier([]);

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    try {
      items.value = (jsonDecode(p.getString(_k) ?? '[]') as List).map((e) => SavedItem.fromJson(e)).toList();
    } catch (_) {}
  }

  static bool has(String key) => items.value.any((i) => i.key == key);

  static Future<void> toggle(SavedItem it) async {
    final l = [...items.value];
    final i = l.indexWhere((x) => x.key == it.key);
    i >= 0 ? l.removeAt(i) : l.insert(0, it);
    items.value = l;
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode(l.map((e) => e.toJson()).toList()));
  }
}
