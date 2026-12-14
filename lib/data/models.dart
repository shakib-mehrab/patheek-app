// Typed views over the same JSON datasets the web app serves from /data/*.json.
import '../core/i18n.dart';

double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;
String? _s(dynamic v) => v as String?;
List<String> _ls(dynamic v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];

class Source {
  final String name, url;
  final String? license;
  Source(this.name, this.url, this.license);
  factory Source.fromJson(Map j) => Source(j['name'] ?? '', j['url'] ?? '', j['license']);
  static List<Source> list(dynamic v) => (v as List?)?.map((e) => Source.fromJson(e as Map)).toList() ?? const [];
}

class District {
  final String id, nameEn, nameBn, unseenUrl;
  final String? division;
  final double lat, lon;
  final int placeCount;
  District(this.id, this.nameEn, this.nameBn, this.division, this.lat, this.lon, this.unseenUrl, this.placeCount);
  factory District.fromJson(Map j) => District(j['id'], j['nameEn'], j['nameBn'], j['division'], _d((j['center'] as List)[0]), _d((j['center'] as List)[1]), j['unseenBangladeshUrl'] ?? '', j['placeCount'] ?? 0);
  String get name => pick(nameBn, nameEn);
}

class Place {
  final String id, nameEn, category, categoryBn, district;
  final String? nameBn, summary, shortDescription, image, imagePage, unseenUrl;
  final double lat, lon;
  final List<Source> sources;
  Place.fromJson(Map j)
      : id = j['id'],
        nameEn = j['nameEn'],
        nameBn = j['nameBn'],
        category = j['category'] ?? '',
        categoryBn = j['categoryBn'] ?? '',
        district = j['district'] ?? '',
        summary = j['summary'],
        shortDescription = j['shortDescription'],
        image = j['image'],
        imagePage = j['imagePage'],
        unseenUrl = j['unseenBangladeshUrl'],
        lat = _d(j['lat']),
        lon = _d(j['lon']),
        sources = Source.list(j['sources']);
  String get name => pick(nameBn, nameEn);
  String get categoryName => tx(categoryBn, _catEn[category] ?? category);
}

const _catEn = {'nature': 'Nature', 'heritage': 'Heritage', 'religious': 'Religious', 'museum': 'Museum', 'beach': 'Beach', 'park': 'Park', 'waterfall': 'Waterfall', 'island': 'Island', 'lake': 'Lake', 'hill': 'Hill', 'river': 'River', 'other': 'Other'};

class Train {
  final String id, number, nameBn, name, fromBn, from, toBn, to, departure, arrival, bookUrl, checkedAt;
  final bool overnight;
  final int durationMinutes;
  final String? offDay, image, imageCredit;
  final List<String> classes;
  final List<Source> sources;
  Train.fromJson(Map j)
      : id = j['id'],
        number = j['number'],
        nameBn = j['nameBn'],
        name = j['name'],
        fromBn = j['fromBn'],
        from = j['from'],
        toBn = j['toBn'],
        to = j['to'],
        departure = j['departure'],
        arrival = j['arrival'],
        overnight = j['overnight'] ?? false,
        durationMinutes = j['durationMinutes'] ?? 0,
        offDay = j['offDay'],
        image = j['image'],
        imageCredit = j['imageCredit'],
        classes = _ls(j['classes']),
        bookUrl = j['bookUrl'] ?? 'https://eticket.railway.gov.bd/',
        checkedAt = j['checkedAt'] ?? '',
        sources = Source.list(j['sources']);
  String get title => pick(nameBn, name);
  String get fromName => pick(fromBn, from);
  String get toName => pick(toBn, to);
}

const _kindNames = {
  'restaurant': ('রেস্টুরেন্ট', 'Restaurant'), 'fast_food': ('ফাস্ট ফুড', 'Fast food'), 'cafe': ('ক্যাফে', 'Café'),
  'hotel': ('হোটেল', 'Hotel'), 'guest_house': ('গেস্টহাউস', 'Guesthouse'), 'hostel': ('হোস্টেল', 'Hostel'), 'motel': ('মোটেল', 'Motel'),
  'bazaar': ('বাজার', 'Market'), 'mall': ('শপিং মল', 'Shopping mall'),
};

class Poi {
  /// OpenStreetMap type ("fast_food") as a readable label in the current language.
  String? get kindName => kind == null ? null : (_kindNames[kind] == null ? kind!.replaceAll('_', ' ') : tx(_kindNames[kind]!.$1, _kindNames[kind]!.$2));

  final String id, name;
  final String? nameBn, district, address, phone, website, openingHours, kind, operator, photo;
  final double lat, lon;
  final List<String> cuisine;
  final List<Source> sources;
  final String checkedAt;
  Poi.fromJson(Map j)
      : id = j['id'],
        name = j['name'] ?? '',
        nameBn = j['nameBn'],
        district = j['district'],
        address = j['address'],
        phone = j['phone'],
        website = j['website'],
        openingHours = j['openingHours'],
        kind = j['kind'],
        operator = j['operator'],
        photo = j['photo'],
        lat = _d(j['lat']),
        lon = _d(j['lon']),
        cuisine = _ls(j['cuisine']),
        sources = Source.list(j['sources']),
        checkedAt = j['checkedAt'] ?? '';
  String get title => pick(nameBn, name);
}

class FamousItem {
  final String id, nameBn, type, typeBn;
  final List<String> districts;
  final bool nationwide;
  final String? summary, image, registeredOn;
  FamousItem.fromJson(Map j)
      : id = j['id'],
        nameBn = j['nameBn'],
        type = j['type'] ?? '',
        typeBn = j['typeBn'] ?? '',
        districts = _ls(j['districts']),
        nationwide = j['nationwide'] ?? false,
        summary = j['summary'],
        image = j['image'],
        registeredOn = j['registeredOn'];
}

class MetroNearby {
  final String name, kindBn, kind, directionBn;
  final String? nameBn;
  final int distanceM;
  MetroNearby.fromJson(Map j)
      : name = j['name'] ?? '',
        nameBn = j['nameBn'],
        kind = j['kind'] ?? '',
        kindBn = j['kindBn'] ?? '',
        directionBn = j['directionBn'] ?? '',
        distanceM = (j['distanceM'] as num?)?.round() ?? 0;
}

class MetroGate {
  final String name, exitTo;
  final List<String> landmarks;
  MetroGate.fromJson(Map j)
      : name = j['name'] ?? '',
        exitTo = j['exitTo'] ?? '',
        landmarks = _ls(j['landmarks']);
}

class MetroStation {
  final String id, nameEn, nameBn;
  final int order;
  final bool operational;
  final double lat, lon;
  final List<MetroNearby> nearby;
  final List<MetroGate> gates;
  MetroStation.fromJson(Map j)
      : id = j['id'],
        nameEn = j['nameEn'],
        nameBn = j['nameBn'],
        order = j['order'] ?? 0,
        operational = j['operational'] ?? true,
        lat = _d(j['lat']),
        lon = _d(j['lon']),
        nearby = ((j['nearby'] as List?) ?? []).map((e) => MetroNearby.fromJson(e)).toList(),
        gates = ((j['gates'] as List?) ?? []).map((e) => MetroGate.fromJson(e)).toList();
  String get name => pick(nameBn, nameEn);
}

class MetroData {
  final List<MetroStation> stations;
  final List<String> fareIds;
  final List<List<int>> fares;
  final List<List<bool>> exact;
  final int cardDiscountPct;
  final String fareNote, peakBn, checkedAt;
  final Map timetable;
  final Map rules;
  final List<Source> sources;
  MetroData.fromJson(Map j)
      : stations = ((j['stations'] as List)).map((e) => MetroStation.fromJson(e)).toList(),
        fareIds = _ls(j['fares']['stationIds']),
        fares = (j['fares']['single'] as List).map((r) => (r as List).map((v) => (v as num).round()).toList()).toList(),
        exact = (j['fares']['exact'] as List).map((r) => (r as List).map((v) => v == true).toList()).toList(),
        cardDiscountPct = j['fares']['cardDiscountPct'] ?? 10,
        fareNote = j['fares']['note'] ?? '',
        timetable = j['timetable'] as Map,
        peakBn = j['timetable']['peakBn'] ?? '',
        rules = j['rules'] as Map,
        checkedAt = j['checkedAt'] ?? '',
        sources = Source.list(j['sources']);

  int fare(String a, String b) => fares[fareIds.indexOf(a)][fareIds.indexOf(b)];
  bool fareExact(String a, String b) => exact[fareIds.indexOf(a)][fareIds.indexOf(b)];
}

// ---------- Dhaka local bus (new) ----------
class BusStop {
  final String id, en, bnName;
  final double lat, lon;
  final bool approx;
  BusStop.fromJson(Map j)
      : id = j['id'],
        en = j['en'],
        bnName = j['bn'] ?? '',
        lat = _d(j['lat']),
        lon = _d(j['lon']),
        approx = j['approx'] == true;
  String get name => pick(bnName, en);
}

class Bus {
  final String id, en, bnName, type;
  final String? start, end;
  final List<String> stops;
  Bus.fromJson(Map j)
      : id = j['id'],
        en = j['en'],
        bnName = j['bn'] ?? '',
        type = j['type'] ?? 'semi',
        start = _s(j['start']),
        end = _s(j['end']),
        stops = _ls(j['stops']);
  String get name => pick(bnName, en);
  String get typeName => type == 'seating' ? tx('সিটিং', 'Seating') : tx('সেমি-সিটিং', 'Semi-seating');
}

class BusData {
  final List<BusStop> stops;
  final List<Bus> buses;
  final double perKm, minFare;
  final String checkedAt;
  final List<Source> sources;
  late final Map<String, BusStop> stopById = {for (final s in stops) s.id: s};
  BusData.fromJson(Map j)
      : stops = (j['stops'] as List).map((e) => BusStop.fromJson(e)).toList(),
        buses = (j['buses'] as List).map((e) => Bus.fromJson(e)).toList(),
        perKm = _d(j['fare']['perKm']),
        minFare = _d(j['fare']['min']),
        checkedAt = j['checkedAt'] ?? '',
        sources = Source.list(j['sources']);
}
