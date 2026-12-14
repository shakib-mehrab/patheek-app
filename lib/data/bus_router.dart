// Dhaka local bus route finder.
//
// Buses run both ways along their stop list. For a trip A → B we look for:
//   • direct buses: board at A (or a stop within a short walk of A), get off at B (or near B);
//   • one change: bus 1 to some stop X, walk ≤ 350 m (often 0) to stop Y, bus 2 to B.
// Distance between consecutive stops = straight line × road factor (stops are geocoded from
// OpenStreetMap). Fare = BRTA rule: ৳2.70 per km, rounded to the nearest taka, never below ৳10 —
// always labelled as an estimate, because the per-sheet BRTA chart is not imported yet.
import 'dart:math' as math;

import '../core/format.dart';
import 'models.dart';

const roadFactor = 1.12; // calibrated: Mirpur 10 → Motijheel on Bahon is 15.0 km in the BRTA chart
const walkNear = 700.0; // m, to reach a bus from where you are / where you're going
const walkTransfer = 350.0; // m, between two buses

class Leg {
  final Bus bus;
  final List<String> stops; // in travel order, board → alight
  final double km;
  final int fare;
  Leg(this.bus, this.stops, this.km, this.fare);
  String get board => stops.first;
  String get alight => stops.last;
}

class Journey {
  final List<Leg> legs;
  final double walkStartM, walkEndM, walkTransferM;
  Journey(this.legs, {this.walkStartM = 0, this.walkEndM = 0, this.walkTransferM = 0});
  int get fare => legs.fold(0, (a, l) => a + l.fare);
  double get rideKm => legs.fold(0.0, (a, l) => a + l.km);
  double get walkM => walkStartM + walkEndM + walkTransferM;
  int get stopCount => legs.fold(0, (a, l) => a + l.stops.length - 1);
  // ranking cost: km on the bus + walking weighs 3× + each change costs like 3 km
  double get cost => rideKm + walkM / 1000 * 3 + (legs.length - 1) * 3;
}

class BusRouter {
  final BusData data;
  late final Map<String, List<(BusStop, double)>> _near = {};
  late final Map<String, List<int>> _busesAt = {};
  final Map<String, double> _segKm = {};

  BusRouter(this.data) {
    for (var i = 0; i < data.buses.length; i++) {
      for (final s in data.buses[i].stops.toSet()) {
        (_busesAt[s] ??= []).add(i);
      }
    }
  }

  BusStop stop(String id) => data.stopById[id]!;

  double segKm(String a, String b) {
    final k = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
    return _segKm[k] ??= () {
      final x = stop(a), y = stop(b);
      return haversineM(x.lat, x.lon, y.lat, y.lon) / 1000 * roadFactor;
    }();
  }

  /// Stops within [radius] m of a stop (including itself, distance 0), nearest first.
  List<(BusStop, double)> near(String id, double radius) {
    final key = '$id@$radius';
    return _near[key] ??= () {
      final o = stop(id);
      final out = <(BusStop, double)>[];
      for (final s in data.stops) {
        final d = s.id == id ? 0.0 : haversineM(o.lat, o.lon, s.lat, s.lon);
        if (d <= radius) out.add((s, d));
      }
      out.sort((a, b) => a.$2.compareTo(b.$2));
      return out;
    }();
  }

  /// Nearest stops to a coordinate (for "use my location").
  List<(BusStop, double)> nearestTo(double lat, double lon, {int n = 5}) {
    final l = data.stops.map((s) => (s, haversineM(lat, lon, s.lat, s.lon))).toList()..sort((a, b) => a.$2.compareTo(b.$2));
    return l.take(n).toList();
  }

  int fareFor(double km) => math.max(data.minFare, (km * data.perKm).roundToDouble()).round();

  Leg? _leg(Bus bus, String from, String to) {
    final i = bus.stops.indexOf(from), j = bus.stops.indexOf(to);
    if (i < 0 || j < 0 || i == j) return null;
    final seq = i < j ? bus.stops.sublist(i, j + 1) : bus.stops.sublist(j, i + 1).reversed.toList();
    var k = 0.0;
    for (var x = 0; x + 1 < seq.length; x++) {
      k += segKm(seq[x], seq[x + 1]);
    }
    return Leg(bus, seq, k, fareFor(k));
  }

  /// Total km a bus covers along its whole stop list.
  double busKm(Bus b) {
    var k = 0.0;
    for (var x = 0; x + 1 < b.stops.length; x++) {
      k += segKm(b.stops[x], b.stops[x + 1]);
    }
    return k;
  }

  ({List<Journey> direct, List<Journey> transfer}) find(String from, String to) {
    if (from == to) return (direct: <Journey>[], transfer: <Journey>[]);
    final starts = near(from, walkNear), ends = near(to, walkNear);
    final endDist = {for (final e in ends) e.$1.id: e.$2};

    // ---- direct ----
    final bestDirect = <String, Journey>{};
    for (final (s, ws) in starts) {
      for (final bi in _busesAt[s.id] ?? const <int>[]) {
        final bus = data.buses[bi];
        for (final t in bus.stops) {
          final we = endDist[t];
          if (we == null || t == s.id) continue;
          final leg = _leg(bus, s.id, t);
          if (leg == null) continue;
          final j = Journey([leg], walkStartM: ws, walkEndM: we);
          final prev = bestDirect[bus.id];
          if (prev == null || j.cost < prev.cost) bestDirect[bus.id] = j;
        }
      }
    }
    final direct = bestDirect.values.toList()..sort((a, b) => a.cost.compareTo(b.cost));

    // ---- one change ----
    // Buses that can reach (near) the destination, with the best alight stop for each of their stops.
    final finishers = <int>{};
    for (final (e, _) in ends) {
      finishers.addAll(_busesAt[e.id] ?? const []);
    }
    final directIds = bestDirect.keys.toSet();
    final bestPair = <String, Journey>{};
    final tail = <String, (Leg, double)?>{}; // "bus2|y" → best second leg + walk at the end
    (Leg, double)? bestTail(int b2, String y) => tail.putIfAbsent('$b2|$y', () {
          final bus2 = data.buses[b2];
          (Leg, double)? best;
          for (final (e, we) in ends) {
            if (e.id == y) continue;
            final l2 = _leg(bus2, y, e.id);
            if (l2 == null) continue;
            if (best == null || l2.km + we / 1000 * 3 < best.$1.km + best.$2 / 1000 * 3) best = (l2, we);
          }
          return best;
        });
    for (final (s, ws) in starts) {
      for (final b1 in _busesAt[s.id] ?? const <int>[]) {
        final bus1 = data.buses[b1];
        if (directIds.contains(bus1.id)) continue;
        for (final x in bus1.stops) {
          if (x == s.id) continue;
          Leg? l1;
          for (final (y, wt) in near(x, walkTransfer)) {
            for (final b2 in _busesAt[y.id] ?? const <int>[]) {
              if (b2 == b1 || !finishers.contains(b2)) continue;
              final bus2 = data.buses[b2];
              if (directIds.contains(bus2.id)) continue;
              final t2 = bestTail(b2, y.id);
              if (t2 == null) continue;
              l1 ??= _leg(bus1, s.id, x);
              if (l1 == null) continue;
              final best = Journey([l1, t2.$1], walkStartM: ws, walkEndM: t2.$2, walkTransferM: wt);
              final key = '${bus1.id}>${bus2.id}';
              final prev = bestPair[key];
              if (prev == null || best.cost < prev.cost) bestPair[key] = best;
            }
          }
        }
      }
    }
    final transfer = bestPair.values.toList()..sort((a, b) => a.cost.compareTo(b.cost));
    // A change is only worth showing when it isn't a huge detour compared with the best option.
    final ref = direct.isNotEmpty ? direct.first.cost : (transfer.isNotEmpty ? transfer.first.cost : 0);
    return (direct: direct, transfer: transfer.where((j) => j.cost <= ref * 1.8 + 2).take(12).toList());
  }
}
