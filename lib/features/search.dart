import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/common.dart';
import 'local_bus.dart' show busRouter;

class SearchPage extends StatefulWidget {
  final String q;
  const SearchPage({super.key, this.q = ''});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _ctl = TextEditingController(text: widget.q);
  late String q = widget.q;
  late final _f = Future.wait([Repo.metro(), Repo.trains(), Repo.places(), Repo.districts(), busRouter()]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextField(controller: _ctl, autofocus: widget.q.isEmpty, onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: tx('স্টেশন, ট্রেন, জায়গা, বাস স্টপেজ…', 'Station, train, place, bus stop…'), prefixIcon: const Icon(Icons.search))),
          ),
        ),
        body: Async<List<Object>>(
          future: _f,
          builder: (c, d) {
            if (norm(q).length < 2) return Empty(tx('অন্তত ২ অক্ষর লিখুন', 'Type at least 2 letters'));
            final m = d[0] as MetroData;
            final trains = (d[1] as List<Train>).where((t) => matches(q, [t.name, t.nameBn, t.number, t.from, t.fromBn, t.to, t.toBn])).take(8);
            final places = (d[2] as List<Place>).where((p) => matches(q, [p.nameEn, p.nameBn])).take(10);
            final ds = (d[3] as List<District>).where((x) => matches(q, [x.nameEn, x.nameBn])).take(6);
            final stations = m.stations.where((s) => matches(q, [s.nameEn, s.nameBn]));
            final r = d[4] as dynamic;
            final stops = (r.data.stops as List<BusStop>).where((s) => matches(q, [s.en, s.bnName])).take(8);
            final buses = (r.data.buses as List<Bus>).where((b) => matches(q, [b.en, b.bnName])).take(6);
            final sections = <(String, List<Widget>)>[
              (tx('বাস স্টপেজ', 'Bus stops'), [for (final s in stops) _tile(Icons.directions_bus, s.name, tx('এখান থেকে রুট খুঁজুন', 'Find a route from here'), () => context.push('/local-bus?from=${s.id}'))]),
              (tx('লোকাল বাস', 'Local buses'), [for (final b in buses) _tile(Icons.directions_bus_filled, b.name, b.typeName, () => context.push('/local-bus/bus/${b.id}'))]),
              (tx('মেট্রো স্টেশন', 'Metro stations'), [for (final s in stations) _tile(Icons.tram, s.name, 'MRT-6', () => context.push('/metro/${s.id}'))]),
              (tx('ট্রেন', 'Trains'), [for (final t in trains) _tile(Icons.train, '${t.title} (${bn(t.number)})', '${t.fromName} → ${t.toName}', () => context.push('/train/${t.id}'))]),
              (tx('জেলা', 'Districts'), [for (final x in ds) _tile(Icons.location_city, x.name, x.division ?? '', () => context.push('/district/${x.id}'))]),
              (tx('জায়গা', 'Places'), [for (final p in places) _tile(Icons.landscape, p.name, p.categoryName, () => context.push('/place/${p.id}'))]),
            ].where((s) => s.$2.isNotEmpty).toList();
            if (sections.isEmpty) return Empty(tx('কিছু পাওয়া যায়নি', 'Nothing found'));
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final (title, tiles) in sections) ...[SectionTitle(title), ...tiles],
            ]);
          },
        ),
      );

  Widget _tile(IconData i, String t, String s, VoidCallback onTap) => ListTile(contentPadding: EdgeInsets.zero, leading: Icon(i, color: C.primary), title: Text(t), subtitle: s.isEmpty ? null : Text(s), onTap: onTap);
}
