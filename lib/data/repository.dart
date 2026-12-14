// Loads the static datasets. Order of preference:
//   1. a fresher copy downloaded earlier from the live web app (pathik-db6ee.web.app/data/*.json),
//   2. the copy bundled into the app (assets/data/*.json) — always works offline.
// After serving, it refreshes from the web in the background (at most once a day per dataset),
// so data fixes reach users without a new app release.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'overlay.dart';

const webBase = 'https://pathik-db6ee.web.app/data';

class Repo {
  static final Map<String, Future<dynamic>> _raw = {};
  static final Map<String, Future<Object>> _typed = {};

  static Future<dynamic> raw(String name) => _raw[name] ??= _withOverlays(name).catchError((e) {
        _raw.remove(name);
        throw e;
      });

  static Future<dynamic> _withOverlays(String name) async {
    if (!overlaid.contains(name)) return _load(name);
    final r = await Future.wait([_load(name), fetchOverlays(name)]);
    return applyToDataset(name, r[0], r[1] as List<Map>);
  }

  static Future<T> _t<T extends Object>(String name, T Function(dynamic) parse) =>
      (_typed[name] ??= raw(name).then((j) => compute(_parseWrap, _ParseJob(j, parse)))).then((v) => v as T);

  static Future<List<Train>> trains() => _t('trains', (j) => (j as List).map((e) => Train.fromJson(e)).toList());
  static Future<MetroData> metro() => _t('metro', (j) => MetroData.fromJson(j));
  static Future<List<Place>> places() => _t('places', (j) => (j as List).map((e) => Place.fromJson(e)).toList());
  static Future<List<District>> districts() => _t('districts', (j) => (j as List).map((e) => District.fromJson(e)).toList());
  static Future<List<Poi>> restaurants() => _t('restaurants', _pois);
  static Future<List<Poi>> stays() => _t('stays', _pois);
  static Future<List<Poi>> markets() => _t('markets', _pois);
  static Future<List<Poi>> busTerminals() => _t('busTerminals', _pois);
  static Future<List<FamousItem>> famous() => _t('famous', (j) => (j as List).map((e) => FamousItem.fromJson(e)).toList());
  static Future<BusData> dhakaBus() => _t('dhakaBus', (j) => BusData.fromJson(j));

  static List<Poi> _pois(dynamic j) => (j as List).map((e) => Poi.fromJson(e)).toList();

  static Future<Map<String, String>> districtNames() async {
    final ds = await districts();
    return {for (final d in ds) d.id: d.name};
  }

  static Future<dynamic> _load(String name) async {
    String? text;
    File? cached;
    if (!kIsWeb) {
      try {
        final dir = await getApplicationSupportDirectory();
        cached = File('${dir.path}/data/$name.json');
        if (await cached.exists()) text = await cached.readAsString();
      } catch (_) {}
    }
    text ??= await rootBundle.loadString('assets/data/$name.json');
    final data = await compute(jsonDecode, text);
    if (!kIsWeb && cached != null) _refresh(name, cached); // fire and forget
    return data;
  }

  static Future<void> _refresh(String name, File target) async {
    try {
      final p = await SharedPreferences.getInstance();
      final key = 'data.fetched.$name';
      final last = p.getInt(key) ?? 0;
      if (DateTime.now().millisecondsSinceEpoch - last < const Duration(hours: 20).inMilliseconds) return;
      final res = await http.get(Uri.parse('$webBase/$name.json')).timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) return;
      final body = utf8.decode(res.bodyBytes);
      jsonDecode(body); // validate before saving
      await target.parent.create(recursive: true);
      await target.writeAsString(body);
      await p.setInt(key, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {/* offline or dataset not on the web yet: keep what we have */}
  }
}

class _ParseJob {
  final dynamic json;
  final Object Function(dynamic) parse;
  _ParseJob(this.json, this.parse);
}

Object _parseWrap(_ParseJob j) => j.parse(j.json);
