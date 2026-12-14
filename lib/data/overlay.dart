// Moderator-approved community corrections (Firestore `overlays/{dataset}__{itemId}`), applied on top of the
// static data exactly like src/data/overlay.ts on the website. Read with Firestore's public REST API, so data
// pages don't wait on the Firestore SDK; the last good copy is kept for offline use.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

const overlaid = {'restaurants', 'stays', 'markets', 'trains', 'metro', 'places', 'busTerminals'};
const communitySource = {'name': 'পথিক কমিউনিটি (মডারেটর যাচাই করেছেন)', 'url': 'https://pathik-db6ee.web.app/sources#community'};

dynamic _decode(Map v) {
  if (v.containsKey('stringValue')) return v['stringValue'];
  if (v.containsKey('integerValue')) return num.parse('${v['integerValue']}');
  if (v.containsKey('doubleValue')) return v['doubleValue'];
  if (v.containsKey('booleanValue')) return v['booleanValue'];
  if (v.containsKey('timestampValue')) return v['timestampValue'];
  if (v.containsKey('mapValue')) return {for (final e in ((v['mapValue']['fields'] as Map?) ?? {}).entries) e.key: _decode(e.value)};
  if (v.containsKey('arrayValue')) return [for (final x in ((v['arrayValue']['values'] as List?) ?? [])) _decode(x)];
  return null;
}

/// Uses the saved copy straight away when there is one (and refreshes it in the background), so data pages
/// never wait on the network; the first run waits up to 4 s.
Future<List<Map>> fetchOverlays(String dataset) async {
  final p = await SharedPreferences.getInstance();
  final cached = p.getString('overlays.$dataset');
  if (cached != null) {
    _download(dataset, p).ignore();
    return (jsonDecode(cached) as List).cast<Map>();
  }
  return _download(dataset, p);
}

Future<List<Map>> _download(String dataset, SharedPreferences p) async {
  final key = 'overlays.$dataset';
  try {
    final o = DefaultFirebaseOptions.android;
    final body = {
      'structuredQuery': {
        'from': [{'collectionId': 'overlays'}],
        'where': {'fieldFilter': {'field': {'fieldPath': 'dataset'}, 'op': 'EQUAL', 'value': {'stringValue': dataset}}},
        'limit': 2000,
      }
    };
    final res = await http
        .post(Uri.parse('https://firestore.googleapis.com/v1/projects/${o.projectId}/databases/(default)/documents:runQuery'),
            headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 4));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final rows = (jsonDecode(utf8.decode(res.bodyBytes)) as List).where((r) => r['document'] != null);
    final list = [for (final r in rows) _decode({'mapValue': {'fields': r['document']['fields']}}) as Map];
    await p.setString(key, jsonEncode(list));
    return list;
  } catch (_) {
    final cached = p.getString(key);
    return cached == null ? [] : (jsonDecode(cached) as List).cast<Map>();
  }
}

Map _stamp(Map x, Map o) => {
      ...x,
      'sources': [...((x['sources'] as List?) ?? []).where((s) => s is Map && s['url'] != communitySource['url']), communitySource],
      'verification': 'community-verified',
      'communityUpdatedAt': o['updatedAt'],
    };

/// Same rules as applyOverlays on the web: set = shallow merge, push = append to arrays, hidden = drop, item = new.
List applyOverlays(List items, List<Map> overlays) {
  if (overlays.isEmpty) return items;
  final by = {for (final o in overlays) '${o['itemId']}': o};
  final out = [];
  for (final it in items) {
    final o = by.remove('${(it as Map)['id']}');
    if (o == null) {
      out.add(it);
      continue;
    }
    if (o['hidden'] == true) continue;
    final x = {...it, ...((o['set'] as Map?) ?? {})};
    for (final e in ((o['push'] as Map?) ?? {}).entries) {
      x[e.key] = [...((x[e.key] as List?) ?? []), ...(e.value as List)];
    }
    out.add(_stamp(x, o));
  }
  for (final o in by.values) {
    if (o['item'] is Map && o['hidden'] != true) out.add(_stamp({...(o['item'] as Map), 'id': o['itemId']}, o));
  }
  return out;
}

dynamic applyToDataset(String name, dynamic data, List<Map> o) =>
    name == 'metro' ? {...(data as Map), 'stations': applyOverlays(data['stations'] as List, o)} : applyOverlays(data as List, o);
