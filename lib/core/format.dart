// Display + search helpers ported from the web app's src/data/catalog.ts.
import 'dart:math' as math;

import 'i18n.dart';

int toMin(String t) {
  final p = t.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

String time12(String t) {
  final p = t.split(':').map(int.parse).toList();
  final h = p[0], m = p[1];
  final hh = h % 12 == 0 ? 12 : h % 12;
  final mm = m.toString().padLeft(2, '0');
  if (I18n.isEn) return '$hh:$mm ${h < 12 ? 'AM' : 'PM'}';
  final part = h < 4
      ? 'রাত'
      : h < 12
          ? 'সকাল'
          : h < 15
              ? 'দুপুর'
              : h < 18
                  ? 'বিকেল'
                  : h < 20
                      ? 'সন্ধ্যা'
                      : 'রাত';
  return '$part ${bn(hh)}:${bn(mm)}';
}

String minToHHMM(int m) => '${(m ~/ 60 % 24).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

String duration(int min) => I18n.isEn
    ? '${min ~/ 60} h${min % 60 != 0 ? ' ${min % 60} min' : ''}'
    : '${bn(min ~/ 60)} ঘণ্টা${min % 60 != 0 ? ' ${bn(min % 60)} মিনিট' : ''}';

String distance(num m) {
  final r = m.round();
  return I18n.isEn
      ? (r < 1000 ? '$r m' : '${(r / 1000).toStringAsFixed(1)} km')
      : (r < 1000 ? '${bn(r)} মিটার' : '${bn((r / 1000).toStringAsFixed(1))} কিমি');
}

String km(double k) => tx('${bn(k.toStringAsFixed(1))} কি.মি.', '${k.toStringAsFixed(1)} km');

String taka(num v) => '৳${bn(v.round())}';

/// Normalise Bangla/English/Banglish text for forgiving search.
String norm(String? s) {
  var x = (s ?? '').toLowerCase();
  x = x.replaceAll(RegExp(r"[’'`.,()\-_/]"), ' ');
  x = x.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!); // "kacchi" ~ "kachi"
  return x.replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool matches(String query, List<String?> fields) {
  final q = norm(query);
  if (q.isEmpty) return true;
  final hay = norm(fields.whereType<String>().join(' '));
  return q.split(' ').every(hay.contains);
}

double haversineM(double lat1, double lon1, double lat2, double lon2) {
  double t(double x) => x * math.pi / 180;
  const r = 6371000.0;
  final dl = t(lat2 - lat1), dn = t(lon2 - lon1);
  final a = math.pow(math.sin(dl / 2), 2) + math.cos(t(lat1)) * math.cos(t(lat2)) * math.pow(math.sin(dn / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

const dayKeys = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// DateTime.weekday is 1=Mon..7=Sun; JS getDay() is 0=Sun..6=Sat.
int jsDay(DateTime d) => d.weekday % 7;
String todayKey([DateTime? d]) => dayKeys[jsDay(d ?? DateTime.now())];

String dayName(String key) => I18n.isEn
    ? const {'Sun': 'Sunday', 'Mon': 'Monday', 'Tue': 'Tuesday', 'Wed': 'Wednesday', 'Thu': 'Thursday', 'Fri': 'Friday', 'Sat': 'Saturday'}[key]!
    : const {'Sun': 'রবিবার', 'Mon': 'সোমবার', 'Tue': 'মঙ্গলবার', 'Wed': 'বুধবার', 'Thu': 'বৃহস্পতিবার', 'Fri': 'শুক্রবার', 'Sat': 'শনিবার'}[key]!;

String mapsUrl(double lat, double lon) => 'https://www.google.com/maps/search/?api=1&query=$lat,$lon';
String directionsUrl(double lat, double lon) => 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon';

/// Minimal OpenStreetMap opening_hours check (same subset as the web app). null = too complex to judge.
bool? openNow(String? rule, [DateTime? now]) {
  if (rule == null || rule.trim().isEmpty) return null;
  final r = rule.trim();
  if (r == '24/7') return true;
  final d = now ?? DateTime.now();
  const days = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
  final today = jsDay(d), mins = d.hour * 60 + d.minute;
  bool inDays(String spec) => spec.split(',').any((part) {
        final ab = part.trim().split('-');
        final ia = days.indexOf(ab[0]), ib = ab.length > 1 ? days.indexOf(ab[1]) : ia;
        if (ia < 0 || ib < 0) return false;
        return ia <= ib ? today >= ia && today <= ib : today >= ia || today <= ib;
      });
  bool inTime(String spec) => spec.split(',').any((rng) {
        final m = RegExp(r'^(\d{1,2}):(\d{2})-(\d{1,2}):(\d{2})$').firstMatch(rng.trim());
        if (m == null) throw const FormatException('complex');
        final s = int.parse(m[1]!) * 60 + int.parse(m[2]!);
        var e = int.parse(m[3]!) * 60 + int.parse(m[4]!);
        if (e <= s) e += 1440;
        return (mins >= s && mins < e) || (mins + 1440 >= s && mins + 1440 < e);
      });
  try {
    bool? verdict;
    for (final seg in r.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty)) {
      final m = RegExp(r'^((?:[A-Z][a-z](?:-[A-Z][a-z])?,?)+)\s+(.+)$').firstMatch(seg);
      if (m == null) {
        if (RegExp(r'^\d').hasMatch(seg)) {
          verdict = inTime(seg);
        } else {
          return null;
        }
        continue;
      }
      if (!inDays(m[1]!)) continue;
      verdict = (m[2] == 'off' || m[2] == 'closed') ? false : inTime(m[2]!);
    }
    return verdict ?? false;
  } catch (_) {
    return null;
  }
}

const _monthsBn = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "১২ মার্চ ২০২৬" / "12 Mar 2026".
String shortDate(DateTime d) => I18n.isEn ? '${d.day} ${_monthsEn[d.month - 1]} ${d.year}' : '${bn(d.day)} ${_monthsBn[d.month - 1]} ${bn(d.year)}';
