// ঢাকার লোকাল বাস — "কোন বাস কোথায় যায়, ভাড়া কত".
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../community/trust.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/bus_router.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../data/saved.dart';
import '../widgets/common.dart';

BusRouter? _router;
Future<BusRouter> busRouter() async => _router ??= BusRouter(await Repo.dhakaBus());

class LocalBusPage extends StatefulWidget {
  final String? from, to;
  const LocalBusPage({super.key, this.from, this.to});
  @override
  State<LocalBusPage> createState() => _LocalBusPageState();
}

class _LocalBusPageState extends State<LocalBusPage> with SingleTickerProviderStateMixin {
  late final _f = busRouter();
  String? from, to;
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<(String, String)> recent = [];

  @override
  void initState() {
    super.initState();
    from = widget.from;
    to = widget.to;
    SharedPreferences.getInstance().then((p) {
      final r = p.getStringList('bus.recent') ?? [];
      setState(() => recent = r.map((s) => s.split('|')).where((x) => x.length == 2).map((x) => (x[0], x[1])).toList());
    });
  }

  Future<void> _remember() async {
    if (from == null || to == null || from == to) return;
    final p = await SharedPreferences.getInstance();
    final l = [(from!, to!), ...recent.where((r) => !(r.$1 == from && r.$2 == to))].take(6).toList();
    setState(() => recent = l);
    await p.setStringList('bus.recent', l.map((r) => '${r.$1}|${r.$2}').toList());
  }

  Future<void> _pick(BusRouter r, bool isFrom) async {
    final id = await showModalBottomSheet<String>(context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true, builder: (_) => _StopPicker(router: r, allowLocation: isFrom, title: isFrom ? tx('কোথা থেকে', 'From') : tx('কোথায়', 'To')));
    if (id == null) return;
    setState(() => isFrom ? from = id : to = id);
    _remember();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<BusRouter>(
          future: _f,
          builder: (c, r) {
            final res = (from != null && to != null) ? r.find(from!, to!) : null;
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: PageHeader(
                  title: tx('ঢাকার লোকাল বাস', 'Dhaka local buses'),
                  subtitle: tx('কোন বাস কোথায় যায়, ভাড়া কত', 'Which bus goes where, and what it costs'),
                  icon: Icons.directions_bus,
                  tone: Tone.transport,
                  actions: [TextButton(onPressed: () => context.push('/local-bus/all'), child: Text(tx('সব বাস', 'All buses'), style: const TextStyle(color: Colors.white)))],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverList.list(children: [
                  AppCard(
                    child: Row(children: [
                      Expanded(
                        child: Column(children: [
                          _Field(icon: Icons.trip_origin, label: tx('কোথা থেকে', 'From'), value: from == null ? null : r.stop(from!).name, onTap: () => _pick(r, true)),
                          const Divider(height: 1),
                          _Field(icon: Icons.place, label: tx('কোথায়', 'To'), value: to == null ? null : r.stop(to!).name, onTap: () => _pick(r, false)),
                        ]),
                      ),
                      IconButton(tooltip: tx('অদলবদল', 'Swap'), onPressed: () => setState(() { final x = from; from = to; to = x; }), icon: Icon(Icons.swap_vert, color: C.primary)),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  if (res == null) ..._intro(r) else ..._summary(r, res),
                ]),
              ),
              if (res != null) ...[
                SliverToBoxAdapter(
                  child: TabBar(controller: _tabs, labelColor: C.primary, indicatorColor: C.primary, tabs: [
                    Tab(text: '${tx('সরাসরি বাস', 'Direct')} (${bn(res.direct.length)})'),
                    Tab(text: '${tx('একবার বাস বদলে', 'One change')} (${bn(res.transfer.length)})'),
                  ], onTap: (_) => setState(() {})),
                ),
                _results(r, _tabs.index == 0 ? res.direct : res.transfer, _tabs.index == 0),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ]);
          },
        ),
      );

  List<Widget> _intro(BusRouter r) {
    final examples = [('mirpur-10', 'motijheel'), ('abdullahpur', 'farmgate'), ('gabtoli', 'gulistan'), ('mohammadpur', 'motijheel'), ('jatrabari', 'farmgate'), ('savar', 'shahbag')]
        .where((e) => r.data.stopById.containsKey(e.$1) && r.data.stopById.containsKey(e.$2))
        .toList();
    return [
      if (recent.isNotEmpty) ...[
        Text(tx('সাম্প্রতিক', 'Recent'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (a, b) in recent)
            if (r.data.stopById.containsKey(a) && r.data.stopById.containsKey(b)) ActionChip(avatar: const Icon(Icons.history, size: 16), label: Text('${r.stop(a).name} → ${r.stop(b).name}'), onPressed: () => setState(() { from = a; to = b; })),
        ]),
        const SizedBox(height: 10),
      ],
      Text(tx('যেমন', 'For example'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
      const SizedBox(height: 4),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final (a, b) in examples) ActionChip(label: Text('${r.stop(a).name} → ${r.stop(b).name}'), onPressed: () { setState(() { from = a; to = b; }); _remember(); }),
      ]),
      const SizedBox(height: 14),
      _FareRuleCard(r: r),
      const SizedBox(height: 10),
      AppCard(
        color: C.warnBg,
        borderColor: C.warnBorder,
        child: Text(
          tx('রুট, স্টপেজ আর সময় বদলায়, আর বাস সবসময় তালিকার প্রতিটি স্টপেজে থামে না। উঠার আগে কন্ডাক্টরকে জিজ্ঞেস করে নিন।', 'Routes, stops and times change, and buses don\'t always stop at every listed stop. Ask the conductor before you get on.'),
          style: TextStyle(fontSize: 13.5, color: C.warnFg),
        ),
      ),
      const SizedBox(height: 8),
      Text('${bn(r.data.buses.length)} ${tx('টি বাস', 'buses')} · ${bn(r.data.stops.length)} ${tx('টি স্টপেজ', 'stops')}', style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
      SourcesFooter(r.data.sources, checkedAt: r.data.checkedAt),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => showReportSheet(context, itemKey: itemKeyOf('local-bus', 'new-route'), itemType: 'local-bus', itemName: tx('নতুন বাস / রুট', 'New bus / route'), kind: 'suggestion',
            hint: tx('বাসের নাম, কোথা থেকে কোথায়, কোন কোন স্টপেজ দিয়ে যায়, ভাড়া কত', 'Bus name, from where to where, which stops it passes, and the fare')),
        icon: const Icon(Icons.add_road),
        label: Text(tx('কোনো বাস/রুট নেই? জানান', 'Missing a bus or route? Tell us')),
      ),
    ];
  }

  List<Widget> _summary(BusRouter r, ({List<Journey> direct, List<Journey> transfer}) res) {
    final best = res.direct.isNotEmpty ? res.direct.first : (res.transfer.isNotEmpty ? res.transfer.first : null);
    final a = r.stop(from!), b = r.stop(to!);
    final crow = haversineM(a.lat, a.lon, b.lat, b.lon) / 1000 * roadFactor;
    return [
      if (best == null)
        AppCard(child: Text(tx('এই দুই জায়গার মধ্যে সরাসরি বা একবার বদলে যাওয়ার কোনো বাস আমাদের তালিকায় নেই। কাছের অন্য স্টপেজ দিয়ে চেষ্টা করুন।', 'We have no bus between these two, direct or with one change. Try a nearby stop.')))
      else
        AppCard(
          color: C.secondary,
          borderColor: C.secondary,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${a.name} → ${b.name}', style: TextStyle(fontWeight: FontWeight.w600, color: C.secondaryFg)),
                const SizedBox(height: 2),
                Text(
                  res.direct.isNotEmpty
                      ? tx('${bn(res.direct.length)}টি বাস সরাসরি যায় · প্রায় ${km(best.rideKm)}', '${res.direct.length} buses go direct · about ${km(best.rideKm)}')
                      : tx('সরাসরি বাস নেই — একবার বদলে যেতে হবে', 'No direct bus — you\'ll need one change'),
                  style: TextStyle(fontSize: 13, color: C.secondaryFg),
                ),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(taka(best.fare), style: TextStyle(fontFamily: display, fontSize: 32, fontWeight: FontWeight.w700, color: C.primary, height: 1.1)),
              Text(tx('আনুমানিক ভাড়া', 'estimated fare'), style: TextStyle(fontSize: 11.5, color: C.secondaryFg)),
            ]),
          ]),
        ),
      if (best == null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${tx('সোজা দূরত্ব হিসাবে বিআরটিএ হারে ভাড়া হতো প্রায়', 'At the BRTA rate, the straight-line distance would cost about')} ${taka(r.fareFor(crow))}', style: TextStyle(fontSize: 13, color: C.mutedFg))),
      const SizedBox(height: 4),
      Row(children: [
        TextButton.icon(onPressed: () => setState(() { from = null; to = null; }), icon: const Icon(Icons.close, size: 16), label: Text(tx('নতুন খোঁজ', 'New search'))),
        const Spacer(),
        ValueListenableBuilder(
          valueListenable: Saved.items,
          builder: (_, _, _) {
            final key = 'bus-trip:$from>$to';
            return TextButton.icon(onPressed: () => Saved.toggle(SavedItem(key, '${a.name} → ${b.name}', tx('লোকাল বাস রুট', 'Local bus route'), '/local-bus?from=$from&to=$to')), icon: Icon(Saved.has(key) ? Icons.bookmark : Icons.bookmark_border, size: 18), label: Text(tx('সেভ', 'Save')));
          },
        ),
      ]),
    ];
  }

  Widget _results(BusRouter r, List<Journey> list, bool direct) {
    if (list.isEmpty) {
      return SliverToBoxAdapter(child: Empty(direct ? tx('সরাসরি কোনো বাস পাওয়া যায়নি — "একবার বাস বদলে" দেখুন।', 'No direct bus — see "One change".') : tx('একবার বদলে যাওয়ার কোনো ভালো উপায় পাওয়া যায়নি।', 'No good option with one change.')));
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      sliver: SliverList.separated(
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _JourneyCard(r: r, j: list[i], rank: i, from: from!, to: to!),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;
  const _Field({required this.icon, required this.label, required this.value, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Icon(icon, color: C.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: 12, color: C.mutedFg)),
                Text(value ?? tx('স্টপেজ বা এলাকা বেছে নিন', 'Choose a stop or area'), style: TextStyle(fontSize: 16, fontWeight: value == null ? FontWeight.w400 : FontWeight.w600, color: value == null ? C.mutedFg : C.foreground)),
              ]),
            ),
          ]),
        ),
      );
}

class _StopPicker extends StatefulWidget {
  final BusRouter router;
  final bool allowLocation;
  final String title;
  const _StopPicker({required this.router, required this.allowLocation, required this.title});
  @override
  State<_StopPicker> createState() => _StopPickerState();
}

class _StopPickerState extends State<_StopPicker> {
  String q = '';
  bool locating = false;
  String? locError;
  List<(BusStop, double)>? nearMe;

  Future<void> _locate() async {
    setState(() { locating = true; locError = null; });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw Exception('denied');
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
      setState(() => nearMe = widget.router.nearestTo(p.latitude, p.longitude));
    } catch (_) {
      setState(() => locError = tx('লোকেশন পাওয়া যায়নি। লোকেশন চালু আছে কিনা দেখুন।', 'Couldn\'t get your location. Check that location is on.'));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stops = widget.router.data.stops.where((s) => matches(q, [s.en, s.bnName])).toList()..sort((a, b) => a.name.compareTo(b.name));
    // how many buses stop here — helps pick the "main" stop among similar names
    final count = <String, int>{};
    for (final b in widget.router.data.buses) {
      for (final s in b.stops) {
        count[s] = (count[s] ?? 0) + 1;
      }
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            SearchBox(hint: tx('স্টপেজ বা এলাকার নাম (বাংলা/English)', 'Stop or area name (Bangla/English)'), onChanged: (v) => setState(() => q = v)),
          ]),
        ),
        Expanded(
          child: ListView(children: [
            if (widget.allowLocation && q.isEmpty) ...[
              ListTile(
                leading: locating ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.my_location, color: C.primary),
                title: Text(tx('আমার কাছের স্টপেজ', 'Stops near me')),
                subtitle: locError != null ? Text(locError!, style: TextStyle(color: C.destructive)) : null,
                onTap: locating ? null : _locate,
              ),
              if (nearMe != null)
                for (final (s, d) in nearMe!)
                  ListTile(contentPadding: const EdgeInsets.only(left: 56, right: 16), title: Text(s.name), trailing: Text(distance(d), style: TextStyle(color: C.mutedFg)), onTap: () => Navigator.pop(context, s.id)),
              const Divider(),
            ],
            for (final s in stops)
              ListTile(
                title: Text(s.name),
                subtitle: Text(I18n.isEn ? s.bnName : s.en, style: const TextStyle(fontSize: 12.5)),
                trailing: Text('${bn(count[s.id] ?? 0)} ${tx('বাস', 'buses')}', style: TextStyle(fontSize: 12, color: C.mutedFg)),
                onTap: () => Navigator.pop(context, s.id),
              ),
            if (stops.isEmpty) Empty(tx('এই নামে কোনো স্টপেজ নেই', 'No stop with that name')),
          ]),
        ),
      ]),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  final BusRouter r;
  final Journey j;
  final int rank;
  final String from, to;
  const _JourneyCard({required this.r, required this.j, required this.rank, required this.from, required this.to});

  Widget _walk(double m, String where) => m < 30
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [Icon(Icons.directions_walk, size: 16, color: C.mutedFg), const SizedBox(width: 6), Expanded(child: Text(where, style: TextStyle(fontSize: 13, color: C.mutedFg)))]),
        );

  @override
  Widget build(BuildContext context) => AppCard(
        borderColor: rank == 0 ? C.primary : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (rank == 0) Padding(padding: const EdgeInsets.only(bottom: 6), child: Pill(tx('সবচেয়ে উপযুক্ত', 'Best match'), bg: C.secondary, fg: C.primary, icon: Icons.star)),
          _walk(j.walkStartM, tx('${r.stop(j.legs.first.board).name} স্টপেজ পর্যন্ত ${distance(j.walkStartM)} হাঁটুন', 'Walk ${distance(j.walkStartM)} to ${r.stop(j.legs.first.board).name}')),
          for (var i = 0; i < j.legs.length; i++) ...[
            if (i > 0) _walk(j.walkTransferM, tx('বাস বদলান: ${r.stop(j.legs[i].board).name}${j.walkTransferM >= 30 ? ' (${distance(j.walkTransferM)} হেঁটে)' : ''}', 'Change at ${r.stop(j.legs[i].board).name}${j.walkTransferM >= 30 ? ' (walk ${distance(j.walkTransferM)})' : ''}')),
            if (i > 0 && j.walkTransferM < 30) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Icon(Icons.sync_alt, size: 16, color: C.warn), const SizedBox(width: 6), Text(tx('${r.stop(j.legs[i].board).name}-এ বাস বদলান', 'Change at ${r.stop(j.legs[i].board).name}'), style: TextStyle(fontSize: 13, color: C.warnFg))])),
            _LegView(r: r, leg: j.legs[i]),
          ],
          _walk(j.walkEndM, tx('তারপর গন্তব্য পর্যন্ত ${distance(j.walkEndM)} হাঁটুন', 'Then walk ${distance(j.walkEndM)} to your destination')),
          if (j.legs.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${tx('মোট', 'Total')} ${taka(j.fare)} · ${km(j.rideKm)} · ${tx('প্রতিটি বাসে আলাদা ভাড়া', 'pay each bus separately')}', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
        ]),
      );
}

class _LegView extends StatelessWidget {
  final BusRouter r;
  final Leg leg;
  const _LegView({required this.r, required this.leg});
  @override
  Widget build(BuildContext context) {
    final b = leg.bus;
    return InkWell(
      onTap: () => context.push('/local-bus/bus/${b.id}?from=${leg.board}&to=${leg.alight}'),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(color: C.transportTint, borderRadius: BorderRadius.circular(10)), child: Icon(Icons.directions_bus, color: C.transport, size: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(I18n.isEn ? b.bnName : b.en, style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(taka(leg.fare), style: TextStyle(fontFamily: display, fontSize: 22, fontWeight: FontWeight.w700, color: C.primary)),
              Pill(tx('আনুমানিক', 'Estimated'), bg: C.warnBg, fg: C.warnFg),
            ]),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 4, children: [
            Pill(b.typeName),
            Pill(tx('কন্ডাক্টরকে ভাড়া', 'Pay the conductor')),
            if (b.start != null && b.end != null) Pill('${time12(b.start!)} – ${time12(b.end!)}', icon: Icons.schedule),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.trip_origin, size: 14, color: C.primary),
            const SizedBox(width: 6),
            Expanded(child: Text('${tx('উঠুন', 'Board')}: ${r.stop(leg.board).name}', style: const TextStyle(fontSize: 13.5))),
          ]),
          Row(children: [
            Icon(Icons.place, size: 14, color: C.destructive),
            const SizedBox(width: 6),
            Expanded(child: Text('${tx('নামুন', 'Get off')}: ${r.stop(leg.alight).name}', style: const TextStyle(fontSize: 13.5))),
          ]),
          const SizedBox(height: 4),
          Text('${km(leg.km)}, ${bn(leg.stops.length - 1)} ${tx('টি স্টপেজ', 'stops')} · ${tx('স্টপেজ ও ম্যাপ দেখুন', 'see stops & map')} →', style: TextStyle(fontSize: 12.5, color: C.primary)),
        ]),
      ),
    );
  }
}

class _FareRuleCard extends StatelessWidget {
  final BusRouter r;
  const _FareRuleCard({required this.r});
  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(Icons.calculate_outlined, color: C.primary), const SizedBox(width: 8), Text(tx('ভাড়া যেভাবে হিসাব হয়', 'How fares are worked out'), style: Theme.of(context).textTheme.titleMedium)]),
          const SizedBox(height: 6),
          Text(
            tx('বিআরটিএর নিয়ম অনুযায়ী ঢাকার বাসে যাত্রীপ্রতি প্রতি কিলোমিটারে ৳${bn(r.data.perKm.toStringAsFixed(2))}, সর্বনিম্ন ৳${bn(r.data.minFare.round())}, নিকটতম টাকায় পূর্ণ করে। দূরত্ব হিসাব হয় বাসের স্টপেজগুলো ধরে, তাই ভাড়াটি আনুমানিক — কন্ডাক্টর বিআরটিএর চার্ট দেখাতে বাধ্য।',
                'Under BRTA rules, Dhaka buses charge ৳${r.data.perKm.toStringAsFixed(2)} per passenger per km, minimum ৳${r.data.minFare.round()}, rounded to the nearest taka. Distance is measured along the bus\'s stops, so the fare is an estimate — the conductor must show you the BRTA chart.'),
            style: const TextStyle(fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [for (final k in [3.0, 5.0, 10.0, 15.0, 20.0]) Pill('${km(k)} → ${taka(r.fareFor(k))}')]),
        ]),
      );
}

// ---------- one bus: all stops, fares from where you board, and a map ----------
class BusDetailPage extends StatefulWidget {
  final String id;
  final String? from, to;
  const BusDetailPage({super.key, required this.id, this.from, this.to});
  @override
  State<BusDetailPage> createState() => _BusDetailPageState();
}

class _BusDetailPageState extends State<BusDetailPage> {
  late final _f = busRouter();
  String? board;
  @override
  void initState() {
    super.initState();
    board = widget.from;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<BusRouter>(
          future: _f,
          builder: (c, r) {
            final b = r.data.buses.firstWhere((x) => x.id == widget.id, orElse: () => r.data.buses.first);
            // show stops in the direction of travel when we know it
            var stops = b.stops;
            if (widget.from != null && widget.to != null && stops.indexOf(widget.from!) > stops.indexOf(widget.to!)) stops = stops.reversed.toList();
            final bi = board == null ? -1 : stops.indexOf(board!);
            final ti = widget.to == null ? -1 : stops.indexOf(widget.to!);
            final cum = <double>[0];
            for (var i = 0; i + 1 < stops.length; i++) {
              cum.add(cum.last + r.segKm(stops[i], stops[i + 1]));
            }
            final pts = [for (final s in stops) LatLng(r.stop(s).lat, r.stop(s).lon)];
            final seg = (bi >= 0 && ti >= 0) ? pts.sublist(bi < ti ? bi : ti, (bi < ti ? ti : bi) + 1) : <LatLng>[];
            final key = 'bus:${b.id}';
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: PageHeader(
                  title: b.name,
                  subtitle: '${r.stop(stops.first).name} ⇄ ${r.stop(stops.last).name}',
                  icon: Icons.directions_bus,
                  tone: Tone.transport,
                  actions: [
                    ValueListenableBuilder(valueListenable: Saved.items, builder: (_, _, _) => IconButton(onPressed: () => Saved.toggle(SavedItem(key, b.name, '${r.stop(b.stops.first).name} ⇄ ${r.stop(b.stops.last).name}', '/local-bus/bus/${b.id}')), icon: Icon(Saved.has(key) ? Icons.bookmark : Icons.bookmark_border, color: Colors.white))),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Pill(b.typeName),
                    if (b.start != null && b.end != null) Pill('${time12(b.start!)} – ${time12(b.end!)}', icon: Icons.schedule),
                    Pill('${km(r.busKm(b))} · ${bn(b.stops.length)} ${tx('টি স্টপেজ', 'stops')}'),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 260,
                      child: FlutterMap(
                        options: MapOptions(initialCameraFit: CameraFit.bounds(bounds: LatLngBounds.fromPoints(seg.length > 1 ? seg : pts), padding: const EdgeInsets.all(28))),
                        children: [
                          const AppTiles(),
                          PolylineLayer(polylines: [
                            Polyline(points: pts, strokeWidth: 4, color: C.transport.withValues(alpha: 0.35)),
                            if (seg.length > 1) Polyline(points: seg, strokeWidth: 5, color: C.transport),
                          ]),
                          MarkerLayer(markers: [
                            for (var i = 0; i < stops.length; i++)
                              Marker(
                                point: pts[i],
                                width: (i == bi || i == ti) ? 22 : 10,
                                height: (i == bi || i == ti) ? 22 : 10,
                                child: (i == bi || i == ti)
                                    ? Icon(i == bi ? Icons.trip_origin : Icons.place, color: i == bi ? C.primary : C.destructive, size: 22)
                                    : Container(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.transport, width: 2))),
                              ),
                          ]),
                          const OsmCredit(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(tx('রেখাগুলো স্টপেজগুলোকে ক্রমানুসারে জোড়ে; রাস্তার প্রতিটি বাঁক হুবহু মেনে চলে না।', 'Lines join the stops in order; they don\'t follow every bend of the road.'), style: TextStyle(fontSize: 11.5, color: C.mutedFg)),
                  SectionTitle(tx('স্টপেজ ও ভাড়া', 'Stops & fares')),
                  Text(board == null ? tx('যে স্টপেজ থেকে উঠবেন সেটায় চাপ দিন — প্রতিটি স্টপেজ পর্যন্ত ভাড়া দেখাবে।', 'Tap the stop where you get on — fares to every stop will appear.') : tx('${r.stop(board!).name} থেকে ভাড়া (আনুমানিক)', 'Fares from ${r.stop(board!).name} (estimated)'),
                      style: TextStyle(fontSize: 13, color: C.mutedFg)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < stops.length; i++)
                    _StopRow(
                      name: r.stop(stops[i]).name,
                      first: i == 0,
                      last: i == stops.length - 1,
                      highlight: bi >= 0 && ti >= 0 && i >= (bi < ti ? bi : ti) && i <= (bi < ti ? ti : bi),
                      isBoard: i == bi,
                      fare: bi < 0 || i == bi ? null : r.fareFor((cum[i] - cum[bi]).abs()),
                      kmText: bi < 0 || i == bi ? null : km((cum[i] - cum[bi]).abs()),
                      onTap: () => setState(() => board = stops[i]),
                    ),
                  SourcesFooter(r.data.sources, checkedAt: r.data.checkedAt),
                  TrustFooter(itemKey: itemKeyOf('local-bus', b.id), itemType: 'local-bus', itemName: b.name),
                ]),
              ),
            ]);
          },
        ),
      );
}

class _StopRow extends StatelessWidget {
  final String name;
  final bool first, last, highlight, isBoard;
  final int? fare;
  final String? kmText;
  final VoidCallback onTap;
  const _StopRow({required this.name, required this.first, required this.last, required this.highlight, required this.isBoard, this.fare, this.kmText, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(children: [
            SizedBox(
              width: 24,
              child: Column(children: [
                Expanded(child: Container(width: 3, color: first ? Colors.transparent : (highlight ? C.transport : C.border))),
                Container(width: 12, height: 12, decoration: BoxDecoration(color: isBoard ? C.primary : Colors.white, shape: BoxShape.circle, border: Border.all(color: highlight || isBoard ? C.transport : C.mutedFg, width: 2))),
                Expanded(child: Container(width: 3, color: last ? Colors.transparent : (highlight ? C.transport : C.border))),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Text(name, style: TextStyle(fontWeight: isBoard || highlight ? FontWeight.w600 : FontWeight.w400)))),
            if (kmText != null) Text(kmText!, style: TextStyle(fontSize: 12, color: C.mutedFg)),
            if (fare != null) SizedBox(width: 56, child: Text(taka(fare!), textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w600, color: C.primary))),
          ]),
        ),
      );
}

class AllBusesPage extends StatefulWidget {
  const AllBusesPage({super.key});
  @override
  State<AllBusesPage> createState() => _AllBusesPageState();
}

class _AllBusesPageState extends State<AllBusesPage> {
  String q = '';
  late final _f = busRouter();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<BusRouter>(
          future: _f,
          builder: (c, r) {
            final list = r.data.buses.where((b) => matches(q, [b.en, b.bnName, ...b.stops.map((s) => r.stop(s).en), ...b.stops.map((s) => r.stop(s).bnName)])).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: tx('ঢাকার সব লোকাল বাস', 'All Dhaka local buses'), subtitle: '${bn(r.data.buses.length)} ${tx('টি বাস সার্ভিস', 'bus services')}', icon: Icons.directions_bus, tone: Tone.transport)),
              SliverPadding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), sliver: SliverToBoxAdapter(child: SearchBox(hint: tx('বাসের নাম বা স্টপেজ', 'Bus name or stop'), onChanged: (v) => setState(() => q = v)))),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final b = list[i];
                    return AppCard(
                      onTap: () => context.push('/local-bus/bus/${b.id}'),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [Expanded(child: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5))), Pill(b.typeName)]),
                        Text('${r.stop(b.stops.first).name} ⇄ ${r.stop(b.stops.last).name} · ${km(r.busKm(b))}', style: TextStyle(fontSize: 13, color: C.mutedFg)),
                        const SizedBox(height: 4),
                        Text(b.stops.map((s) => r.stop(s).name).join(' → '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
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
