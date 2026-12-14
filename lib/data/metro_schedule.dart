// Estimated MRT-6 departures from the official DMTCL headway bands (port of src/data/metroSchedule.ts).
// Trains leave each terminal on the band's interval; arrival at an intermediate station is interpolated
// over an approximate 40-minute end-to-end run. Shown as "আনুমানিক", never as live data.
import '../core/format.dart';
import 'models.dart';

enum Dir { toMotijheel, toUttara }

String _dayKey(DateTime d) {
  final g = jsDay(d);
  return g == 5 ? 'friday' : g == 6 ? 'saturday' : 'weekday';
}

List<int> terminalDepartures(MetroData m, Dir dir, [DateTime? now]) {
  final d = now ?? DateTime.now();
  final bands = (m.timetable['bands'] as Map?)?[_dayKey(d)] as Map?;
  final list = bands?[dir == Dir.toMotijheel ? 'fromUttaraNorth' : 'fromMotijheel'] as List?;
  if (list == null || list.isEmpty) return [];
  final out = <int>[];
  var t = toMin(list[0][0]);
  for (final b in list) {
    final end = toMin(b[1]);
    final every = (b[2] as num).toInt();
    while (t <= end) {
      out.add(t);
      t += every;
    }
  }
  return out;
}

int _run(MetroData m) => (m.timetable['endToEndMinutes'] as num?)?.toInt() ?? 40;
List<MetroStation> _ops(MetroData m) => m.stations.where((s) => s.operational).toList();

double offsetAt(MetroData m, String id, Dir dir) {
  final st = _ops(m);
  final i = st.indexWhere((s) => s.id == id);
  final frac = i / (st.length - 1);
  return (dir == Dir.toMotijheel ? frac : 1 - frac) * _run(m);
}

/// Next N departures (minutes from now) at a station.
List<int> nextAt(MetroData m, String id, Dir dir, {int n = 3, DateTime? now}) {
  final d = now ?? DateTime.now();
  final nowMin = d.hour * 60 + d.minute + d.second / 60;
  final off = offsetAt(m, id, dir);
  return terminalDepartures(m, dir, d).map((t) => t + off - nowMin).where((x) => x >= -0.2).take(n).map((x) => x < 0 ? 0 : x.round()).toList();
}

/// Trains currently on the line: progress 0..1 from Uttara North (0) to Motijheel (1).
List<({Dir dir, double pos})> trainsOnLine(MetroData m, [DateTime? now]) {
  final d = now ?? DateTime.now();
  final nowMin = d.hour * 60 + d.minute + d.second / 60;
  final r = _run(m);
  final res = <({Dir dir, double pos})>[];
  for (final dir in Dir.values) {
    for (final t in terminalDepartures(m, dir, d)) {
      final p = (nowMin - t) / r;
      if (p >= 0 && p <= 1) res.add((dir: dir, pos: dir == Dir.toMotijheel ? p : 1 - p));
    }
  }
  return res;
}

Dir directionFor(MetroData m, String from, String to) {
  final st = _ops(m);
  return st.indexWhere((s) => s.id == to) > st.indexWhere((s) => s.id == from) ? Dir.toMotijheel : Dir.toUttara;
}

/// Intercity train progress 0..1 if it is running right now (port of NakshiMap.trainProgress).
double? trainProgress(Train t, [DateTime? now]) {
  final d = now ?? DateTime.now();
  final m = d.hour * 60 + d.minute;
  final dep = toMin(t.departure), dur = t.durationMinutes;
  for (final back in [0, 1]) {
    final day = dayKeys[(jsDay(d) - back + 7) % 7];
    if (t.offDay == day) continue;
    final elapsed = m + back * 1440 - dep;
    if (elapsed >= 0 && elapsed <= dur) return elapsed / dur;
  }
  return null;
}
