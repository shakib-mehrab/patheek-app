import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../community/trust.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../data/saved.dart';
import '../widgets/common.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  String q = '';
  String? division;
  late final _f = Future.wait([Repo.districts(), Repo.places()]);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Object>>(
          future: _f,
          builder: (c, d) {
            final ds = (d[0] as List<District>)..sort((a, b) => a.name.compareTo(b.name));
            final places = d[1] as List<Place>;
            final divisions = ds.map((x) => x.division).whereType<String>().toSet().toList()..sort();
            final list = ds.where((x) => (division == null || x.division == division) && matches(q, [x.nameEn, x.nameBn, x.division])).toList();
            final placeHits = q.length < 2 ? <Place>[] : places.where((p) => matches(q, [p.nameEn, p.nameBn])).take(10).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: tx('ঘুরে দেখি', 'Explore'), subtitle: tx('৬৪ জেলা, ৫৭৬টি দর্শনীয় স্থান', '64 districts, 576 places to visit'), icon: Icons.explore, tone: Tone.travel)),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  SearchBox(hint: tx('জেলা বা জায়গার নাম', 'District or place name'), onChanged: (v) => setState(() => q = v)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      ChoiceChip(label: Text(tx('সব বিভাগ', 'All divisions')), selected: division == null, onSelected: (_) => setState(() => division = null)),
                      for (final v in divisions) Padding(padding: const EdgeInsets.only(left: 6), child: ChoiceChip(label: Text(v), selected: division == v, onSelected: (_) => setState(() => division = v))),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  AppCard(onTap: () => context.push('/famous'), color: C.secondary, borderColor: C.secondary, child: Row(children: [Icon(Icons.card_giftcard, color: C.primary), const SizedBox(width: 10), Expanded(child: Text(tx('জেলার বিখ্যাত পণ্য (জিআই)', 'Famous district products (GI)'), style: const TextStyle(fontWeight: FontWeight.w600))), const Icon(Icons.chevron_right)])),
                  if (placeHits.isNotEmpty) ...[
                    SectionTitle(tx('জায়গা', 'Places')),
                    for (final p in placeHits) ListTile(contentPadding: EdgeInsets.zero, title: Text(p.name), subtitle: Text(p.categoryName), onTap: () => context.push('/place/${p.id}')),
                  ],
                  SectionTitle(tx('জেলা', 'Districts')),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 2.3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: [
                      for (final x in list)
                        AppCard(
                          onTap: () => context.push('/district/${x.id}'),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(x.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
                            Text('${bn(x.placeCount)} ${tx('টি জায়গা', 'places')}', style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                          ]),
                        ),
                    ],
                  ),
                ]),
              ),
            ]);
          },
        ),
      );
}

class DistrictPage extends StatelessWidget {
  final String id;
  const DistrictPage({super.key, required this.id});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Object>>(
          future: Future.wait([Repo.districts(), Repo.places(), Repo.famous()]),
          builder: (c, d) {
            final dist = (d[0] as List<District>).firstWhere((x) => x.id == id, orElse: () => (d[0] as List<District>).first);
            final places = (d[1] as List<Place>).where((p) => p.district == id).toList();
            final famous = (d[2] as List<FamousItem>).where((f) => f.districts.contains(id)).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: dist.name, subtitle: '${dist.division ?? ''} · ${bn(places.length)} ${tx('টি জায়গা', 'places')}', icon: Icons.location_city, tone: Tone.travel)),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  Wrap(spacing: 8, children: [
                    if (dist.unseenUrl.isNotEmpty) OutlinedButton.icon(onPressed: () => openUrl(dist.unseenUrl), icon: const Icon(Icons.menu_book, size: 16), label: Text(tx('ভ্রমণ গাইড (Unseen Bangladesh)', 'Travel guide (Unseen Bangladesh)'))),
                    OutlinedButton.icon(onPressed: () => openUrl(mapsUrl(dist.lat, dist.lon)), icon: const Icon(Icons.map_outlined, size: 16), label: Text(tx('ম্যাপ', 'Map'))),
                  ]),
                  if (famous.isNotEmpty) ...[
                    SectionTitle(tx('বিখ্যাত', 'Famous for')),
                    Wrap(spacing: 6, runSpacing: 6, children: [for (final f in famous) Pill(f.nameBn, bg: C.secondary, fg: C.secondaryFg)]),
                  ],
                  SectionTitle(tx('দর্শনীয় স্থান', 'Places to visit')),
                  if (places.isEmpty) Empty(tx('এই জেলার কোনো জায়গা এখনো যোগ হয়নি', 'No places added for this district yet')),
                  for (final p in places)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(10),
                        onTap: () => context.push('/place/${p.id}'),
                        child: Row(children: [
                          if (p.image != null) NetImage(p.image!.replaceAll('width=800', 'width=240'), width: 72, height: 72, radius: BorderRadius.circular(12)) else Container(width: 72, height: 72, decoration: BoxDecoration(color: C.muted, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.landscape, color: C.mutedFg)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(p.categoryName, style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                              if (p.shortDescription != null) Text(p.shortDescription!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ),
            ]);
          },
        ),
      );
}

class PlacePage extends StatelessWidget {
  final String id;
  const PlacePage({super.key, required this.id});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Object>>(
          future: Future.wait([Repo.places(), Repo.districtNames()]),
          builder: (c, d) {
            final p = (d[0] as List<Place>).firstWhere((x) => x.id == id, orElse: () => (d[0] as List<Place>).first);
            final dn = d[1] as Map<String, String>;
            final key = 'place:${p.id}';
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: PageHeader(title: p.name, subtitle: '${p.categoryName} · ${dn[p.district] ?? ''}', icon: Icons.landscape, tone: Tone.travel, actions: [
                  ValueListenableBuilder(valueListenable: Saved.items, builder: (_, _, _) => IconButton(onPressed: () => Saved.toggle(SavedItem(key, p.name, '${p.categoryName} · ${dn[p.district] ?? ''}', '/place/${p.id}')), icon: Icon(Saved.has(key) ? Icons.bookmark : Icons.bookmark_border, color: Colors.white))),
                ]),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  if (p.image != null) ...[
                    NetImage(p.image!, height: 220, width: double.infinity),
                    if (p.imagePage != null) TextButton(onPressed: () => openUrl(p.imagePage!), child: Text(tx('ছবি: Wikimedia Commons (লেখক ও লাইসেন্স)', 'Photo: Wikimedia Commons (author & licence)'), style: const TextStyle(fontSize: 12))),
                  ],
                  if (p.summary != null) Text(p.summary!, style: const TextStyle(fontSize: 15.5, height: 1.6)),
                  const SizedBox(height: 12),
                  MapButtons(p.lat, p.lon),
                  if (p.unseenUrl != null) Padding(padding: const EdgeInsets.only(top: 8), child: FilledButton.tonalIcon(onPressed: () => openUrl(p.unseenUrl!), icon: const Icon(Icons.menu_book), label: Text(tx('কীভাবে যাবেন, খরচ — Unseen Bangladesh', 'How to get there, costs — Unseen Bangladesh')))),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () => context.push('/district/${p.district}'), child: Text('${dn[p.district] ?? ''} ${tx('জেলার আরও জায়গা', '— more places in the district')}')),
                  SourcesFooter(p.sources),
                  TrustFooter(itemKey: itemKeyOf('place', p.id), itemType: 'place', itemName: p.name),
                ]),
              ),
            ]);
          },
        ),
      );
}

class FamousPage extends StatefulWidget {
  const FamousPage({super.key});
  @override
  State<FamousPage> createState() => _FamousPageState();
}

class _FamousPageState extends State<FamousPage> {
  String q = '';
  late final _f = Future.wait([Repo.famous(), Repo.districtNames()]);
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Object>>(
          future: _f,
          builder: (c, d) {
            final dn = d[1] as Map<String, String>;
            final list = (d[0] as List<FamousItem>).where((f) => matches(q, [f.nameBn, f.typeBn, ...f.districts.map((x) => dn[x])])).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: tx('বিখ্যাত পণ্য', 'Famous products'), subtitle: tx('বাংলাদেশের নিবন্ধিত ভৌগোলিক নির্দেশক (জিআই) পণ্য', 'Bangladesh\'s registered geographical indication (GI) products'), icon: Icons.card_giftcard, tone: Tone.travel)),
              SliverPadding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), sliver: SliverToBoxAdapter(child: SearchBox(hint: tx('পণ্য বা জেলা', 'Product or district'), onChanged: (v) => setState(() => q = v)))),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final f = list[i];
                    return AppCard(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (f.image != null) ...[NetImage(f.image!, width: 64, height: 64, radius: BorderRadius.circular(12)), const SizedBox(width: 12)],
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(f.nameBn, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
                            Text('${f.typeBn} · ${f.nationwide ? tx('সারাদেশ', 'Nationwide') : f.districts.map((x) => dn[x] ?? x).join(', ')}', style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                            if (f.summary != null) Text(f.summary!, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                          ]),
                        ),
                      ]),
                    );
                  },
                ),
              ),
            ]);
          },
        ),
      );
}
