import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../community/engagement.dart';
import '../community/trust.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../data/saved.dart';
import '../widgets/common.dart';

enum DirKind {
  food('restaurants', 'restaurants'),
  stay('hotels', 'stays'),
  market('markets', 'markets');

  /// Firestore collection for likes / reviews, and the item type / dataset name the website uses.
  final String coll, type;
  const DirKind(this.coll, this.type);
}

class DirectoryPage extends StatefulWidget {
  final DirKind kind;
  const DirectoryPage({super.key, required this.kind});
  @override
  State<DirectoryPage> createState() => _DirectoryPageState();
}

class _DirectoryPageState extends State<DirectoryPage> {
  String q = '';
  String district = 'dhaka';
  int shown = 30;
  Position? me;
  bool locating = false;
  late final Future<List<Object>> _f = Future.wait([
    switch (widget.kind) { DirKind.food => Repo.restaurants(), DirKind.stay => Repo.stays(), DirKind.market => Repo.markets() },
    Repo.districts(),
  ]);

  Future<void> _nearMe() async {
    setState(() => locating = true);
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) throw Exception();
      final pos = await Geolocator.getCurrentPosition();
      setState(() { me = pos; district = ''; shown = 30; });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tx('লোকেশন পাওয়া যায়নি', 'Couldn\'t get your location'))));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, sub, icon, tone) = switch (widget.kind) {
      DirKind.food => (tx('খাই দাই', 'Food'), tx('রেস্টুরেন্ট, ক্যাফে, ফাস্টফুড — OpenStreetMap থেকে', 'Restaurants, cafés, fast food — from OpenStreetMap'), Icons.restaurant, Tone.food),
      DirKind.stay => (tx('থাকার জায়গা', 'Places to stay'), tx('হোটেল, গেস্টহাউস, রিসোর্ট', 'Hotels, guesthouses, resorts'), Icons.apartment, Tone.hotels),
      DirKind.market => (tx('বাজার ও শপিং', 'Markets & shopping'), tx('বাজার, মার্কেট, শপিং মল', 'Bazaars, markets, malls'), Icons.shopping_bag, Tone.travel),
    };
    return Scaffold(
      body: Async<List<Object>>(
        future: _f,
        builder: (c, d) {
          final all = d[0] as List<Poi>;
          final ds = (d[1] as List<District>)..sort((a, b) => a.name.compareTo(b.name));
          final counts = <String, int>{};
          for (final p in all) {
            counts[p.district ?? ''] = (counts[p.district ?? ''] ?? 0) + 1;
          }
          var list = all.where((p) => (district.isEmpty || p.district == district) && matches(q, [p.name, p.nameBn, p.address, p.kind, p.kindName, ...p.cuisine])).toList();
          if (me != null) {
            list.sort((a, b) => haversineM(me!.latitude, me!.longitude, a.lat, a.lon).compareTo(haversineM(me!.latitude, me!.longitude, b.lat, b.lon)));
          }
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(child: PageHeader(title: title, subtitle: sub, icon: icon, tone: tone)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              sliver: SliverList.list(children: [
                SearchBox(hint: tx('নাম, এলাকা বা ধরন', 'Name, area or type'), onChanged: (v) => setState(() { q = v; shown = 30; })),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: district,
                      isExpanded: true,
                      decoration: InputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.border))),
                      items: [
                        DropdownMenuItem(value: '', child: Text(tx('সব জেলা', 'All districts'))),
                        for (final x in ds) if ((counts[x.id] ?? 0) > 0) DropdownMenuItem(value: x.id, child: Text('${x.name} (${bn(counts[x.id]!)})')),
                      ],
                      onChanged: (v) => setState(() { district = v ?? ''; shown = 30; }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(onPressed: locating ? null : _nearMe, icon: locating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.near_me, size: 16), label: Text(tx('কাছে', 'Near me'))),
                ]),
                const SizedBox(height: 6),
                Text('${bn(list.length)} ${tx('টি পাওয়া গেছে', 'found')}', style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
              ]),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              sliver: SliverList.separated(
                itemCount: list.length < shown ? list.length : shown,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _PoiCard(p: list[i], me: me, kind: widget.kind),
              ),
            ),
            if (list.length > shown) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: OutlinedButton(onPressed: () => setState(() => shown += 30), child: Text(tx('আরও দেখুন', 'Show more'))))),
            SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(16), child: Text('© OpenStreetMap contributors (ODbL)', style: TextStyle(fontSize: 12, color: C.mutedFg)))),
          ]);
        },
      ),
    );
  }
}

class _PoiCard extends StatelessWidget {
  final Poi p;
  final Position? me;
  final DirKind kind;
  const _PoiCard({required this.p, required this.me, required this.kind});

  void _reviews(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          builder: (ctx, sc) => ListView(
            controller: sc,
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
            children: [
              Text(p.title, style: Theme.of(ctx).textTheme.titleLarge),
              if (p.address != null) Text(p.address!, style: TextStyle(fontSize: 13, color: C.mutedFg)),
              const SizedBox(height: 12),
              EngagementSection(coll: kind.coll, id: p.id),
              const Divider(height: 24),
              TrustFooter(itemKey: itemKeyOf(kind.type, p.id), itemType: kind.type, itemName: p.title),
            ],
          ),
        ),
      );
  @override
  Widget build(BuildContext context) {
    final open = openNow(p.openingHours);
    final key = '${kind.name}:${p.id}';
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
              Text([p.kindName, if (p.cuisine.isNotEmpty) p.cuisine.take(3).join(', '), p.address].whereType<String>().where((s) => s.isNotEmpty).join(' · '), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
            ]),
          ),
          ValueListenableBuilder(valueListenable: Saved.items, builder: (_, _, _) => IconButton(visualDensity: VisualDensity.compact, onPressed: () => Saved.toggle(SavedItem(key, p.title, p.address ?? '', mapsUrl(p.lat, p.lon))), icon: Icon(Saved.has(key) ? Icons.bookmark : Icons.bookmark_border, color: C.primary))),
        ]),
        Wrap(spacing: 6, runSpacing: 4, children: [
          if (open != null) Pill(open ? tx('এখন খোলা', 'Open now') : tx('এখন বন্ধ', 'Closed now'), bg: open ? C.secondary : C.destructive.withValues(alpha: 0.12), fg: open ? C.primary : C.destructive),
          if (me != null) Pill(distance(haversineM(me!.latitude, me!.longitude, p.lat, p.lon)), icon: Icons.near_me),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          MapButtons(p.lat, p.lon),
          if (p.phone != null) OutlinedButton.icon(onPressed: () => openUrl('tel:${p.phone!.split(';').first.trim()}'), icon: const Icon(Icons.call, size: 16), label: Text(tx('কল', 'Call'))),
          if (p.website != null) IconButton(onPressed: () => openUrl(p.website!), icon: Icon(Icons.language, color: C.primary)),
          TextButton.icon(onPressed: () => _reviews(context), icon: const Icon(Icons.forum_outlined, size: 18), label: Text(tx('রিভিউ', 'Reviews'))),
        ]),
      ]),
    );
  }
}
