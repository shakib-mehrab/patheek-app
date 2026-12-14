import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../community/trust.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/metro_schedule.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/common.dart';

/// Horizontal MRT-6 line with dots for trains that should be running now (by the timetable).
class MetroLineStrip extends StatefulWidget {
  final MetroData data;
  const MetroLineStrip({super.key, required this.data});
  @override
  State<MetroLineStrip> createState() => _MetroLineStripState();
}

class _MetroLineStripState extends State<MetroLineStrip> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 15), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ops = widget.data.stations.where((s) => s.operational).toList();
    final trains = trainsOnLine(widget.data);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: LayoutBuilder(builder: (c, box) {
        final w = box.maxWidth;
        return SizedBox(
          height: 62,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 0, right: 0, top: 22, child: Container(height: 4, decoration: BoxDecoration(color: C.transport, borderRadius: BorderRadius.circular(2)))),
            for (var i = 0; i < ops.length; i++)
              Positioned(left: i / (ops.length - 1) * (w - 10), top: 19, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.transport, width: 2)))),
            for (final t in trains)
              Positioned(
                left: t.pos * (w - 14),
                top: t.dir == Dir.toMotijheel ? 4 : 30,
                child: Icon(t.dir == Dir.toMotijheel ? Icons.arrow_right_alt : Icons.arrow_back, size: 14, color: C.destructive),
              ),
            Positioned(left: 0, top: 44, child: Text(ops.first.name, style: TextStyle(fontSize: 11.5, color: C.mutedFg))),
            Positioned(right: 0, top: 44, child: Text(ops.last.name, style: TextStyle(fontSize: 11.5, color: C.mutedFg))),
            Positioned(left: 0, right: 0, top: 44, child: Center(child: Text('${bn(trains.length)} ${tx('টি ট্রেন লাইনে', 'trains on the line')}', style: TextStyle(fontSize: 11.5, color: C.destructive)))),
          ]),
        );
      }),
    );
  }
}

class MetroPage extends StatefulWidget {
  const MetroPage({super.key});
  @override
  State<MetroPage> createState() => _MetroPageState();
}

class _MetroPageState extends State<MetroPage> {
  String? from, to;
  late final _f = Repo.metro();

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() {
          from = p.getString('metro.from') ?? 'karwan-bazar';
          to = p.getString('metro.to') ?? 'uttara-north';
        }));
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    if (from != null) await p.setString('metro.from', from!);
    if (to != null) await p.setString('metro.to', to!);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<MetroData>(
          future: _f,
          builder: (c, m) {
            final ops = m.stations.where((s) => s.operational).toList();
            final a = ops.where((s) => s.id == from).firstOrNull, b = ops.where((s) => s.id == to).firstOrNull;
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: tx('ঢাকা মেট্রো রেল (MRT-6)', 'Dhaka Metro Rail (MRT-6)'), subtitle: tx('উত্তরা উত্তর ⇄ মতিঝিল · ভাড়া ও পরের ট্রেন', 'Uttara North ⇄ Motijheel · fares and next train'), icon: Icons.tram, tone: Tone.transport)),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  AppCard(
                    child: Column(children: [
                      Row(children: [
                        Expanded(child: _StationDrop(label: tx('কোথা থেকে', 'From'), value: from, stations: ops, onChanged: (v) => setState(() { from = v; _save(); }))),
                        IconButton(onPressed: () => setState(() { final x = from; from = to; to = x; _save(); }), icon: Icon(Icons.swap_horiz, color: C.primary)),
                        Expanded(child: _StationDrop(label: tx('কোথায়', 'To'), value: to, stations: ops, onChanged: (v) => setState(() { to = v; _save(); }))),
                      ]),
                      if (a != null && b != null && a.id != b.id) ...[
                        const Divider(height: 24),
                        _FareResult(m: m, a: a, b: b),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 12),
                  AppCard(padding: EdgeInsets.zero, child: MetroLineStrip(data: m)),
                  const SizedBox(height: 12),
                  AppCard(
                    color: C.transportTint,
                    borderColor: C.transportTint,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tx('জেনে রাখুন', 'Good to know'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text('• ${tx('এমআরটি পাস/র‍্যাপিড পাসে', 'With an MRT/Rapid Pass you get')} ${bn(m.cardDiscountPct)}% ${tx('ছাড়। পাসের দাম', 'off. The pass costs')} ${taka(m.rules['mrtPassPrice'] ?? 500)} (${tx('জামানত', 'deposit')} ${taka(m.rules['mrtPassDeposit'] ?? 200)})', style: const TextStyle(fontSize: 13.5)),
                      Text('• ${tx('স্টেশনে সর্বোচ্চ', 'You can stay inside for at most')} ${bn(m.rules['maxStayMinutes'] ?? 60)} ${tx('মিনিট থাকা যায়', 'minutes')}', style: const TextStyle(fontSize: 13.5)),
                      if (m.peakBn.isNotEmpty) Text('• ${tx(m.peakBn, 'Busiest 8–10 am and 5–8 pm')}', style: const TextStyle(fontSize: 13.5)),
                      const SizedBox(height: 4),
                      Text(m.fareNote, style: TextStyle(fontSize: 12, color: C.mutedFg)),
                    ]),
                  ),
                  SectionTitle(tx('স্টেশনসমূহ', 'Stations')),
                  for (final s in m.stations)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(radius: 14, backgroundColor: s.operational ? C.transport : C.muted, child: Text(bn(s.order), style: TextStyle(fontSize: 12, color: s.operational ? Colors.white : C.mutedFg))),
                      title: Text(s.name),
                      subtitle: Text(s.operational ? '${bn(s.gates.length)} ${tx('গেট', 'gates')} · ${bn(s.nearby.length)} ${tx('টি জায়গা কাছে', 'places nearby')}' : tx('এখনো চালু হয়নি', 'Not open yet'), style: const TextStyle(fontSize: 12.5)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/metro/${s.id}'),
                    ),
                  SourcesFooter(m.sources, checkedAt: m.checkedAt),
                ]),
              ),
            ]);
          },
        ),
      );
}

class _StationDrop extends StatelessWidget {
  final String label;
  final String? value;
  final List<MetroStation> stations;
  final ValueChanged<String?> onChanged;
  const _StationDrop({required this.label, required this.value, required this.stations, required this.onChanged});
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: stations.any((s) => s.id == value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.border))),
        items: [for (final s in stations) DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))],
        onChanged: onChanged,
      );
}

class _FareResult extends StatelessWidget {
  final MetroData m;
  final MetroStation a, b;
  const _FareResult({required this.m, required this.a, required this.b});
  @override
  Widget build(BuildContext context) {
    final fare = m.fare(a.id, b.id);
    final card = (fare * (100 - m.cardDiscountPct) / 100).round();
    final dir = directionFor(m, a.id, b.id);
    final next = nextAt(m, a.id, dir, n: 3);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(taka(fare), style: TextStyle(fontFamily: display, fontSize: 40, fontWeight: FontWeight.w700, color: C.primary, height: 1)),
        const SizedBox(width: 10),
        Expanded(child: Text('${tx('একক টিকিট · পাসে', 'Single ticket · with pass')} ${taka(card)}', style: TextStyle(color: C.mutedFg))),
        Pill(m.fareExact(a.id, b.id) ? tx('সরকারি', 'Official') : tx('আনুমানিক', 'Estimated'), bg: m.fareExact(a.id, b.id) ? C.secondary : C.warnBg, fg: m.fareExact(a.id, b.id) ? C.primary : C.warnFg),
      ]),
      const SizedBox(height: 10),
      Text(tx('পরের ট্রেন (${a.name} থেকে, আনুমানিক)', 'Next trains (from ${a.name}, estimated)'), style: TextStyle(fontSize: 13, color: C.mutedFg)),
      const SizedBox(height: 4),
      next.isEmpty
          ? Text(tx('আজ আর ট্রেন নেই', 'No more trains today'), style: const TextStyle(fontWeight: FontWeight.w600))
          : Wrap(spacing: 8, children: [for (final n in next) Chip(label: Text('${bn(n)} ${tx('মিনিট', 'min')}'))]),
    ]);
  }
}

class StationPage extends StatelessWidget {
  final String id;
  const StationPage({super.key, required this.id});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<MetroData>(
          future: Repo.metro(),
          builder: (c, m) {
            final s = m.stations.firstWhere((x) => x.id == id, orElse: () => m.stations.first);
            final ops = m.stations.where((x) => x.operational).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: s.name, subtitle: '${tx('মেট্রো স্টেশন', 'Metro station')} · ${s.operational ? tx('চালু', 'Open') : tx('এখনো চালু হয়নি', 'Not open yet')}', icon: Icons.tram, tone: Tone.transport)),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  MapButtons(s.lat, s.lon),
                  if (s.operational) ...[
                    SectionTitle(tx('পরের ট্রেন (আনুমানিক)', 'Next trains (estimated)')),
                    for (final dir in Dir.values)
                      if (!(dir == Dir.toMotijheel && s.id == ops.last.id) && !(dir == Dir.toUttara && s.id == ops.first.id))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(children: [
                            SizedBox(width: 130, child: Text(dir == Dir.toMotijheel ? tx('মতিঝিলের দিকে', 'To Motijheel') : tx('উত্তরার দিকে', 'To Uttara'), style: const TextStyle(fontSize: 13.5))),
                            Expanded(child: Text(nextAt(m, s.id, dir).map((x) => '${bn(x)} ${tx('মি.', 'min')}').join(' · ').ifEmpty(tx('আজ আর নেই', 'None today')), style: const TextStyle(fontWeight: FontWeight.w600))),
                          ]),
                        ),
                  ],
                  if (s.gates.isNotEmpty) ...[
                    SectionTitle(tx('গেট', 'Gates')),
                    for (final g in s.gates)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)), const Spacer(), Pill(tx('কমিউনিটি · যাচাই হয়নি', 'Community · not verified'), bg: C.warnBg, fg: C.warnFg)]),
                            Text('${tx('বের হলে', 'Exits to')}: ${g.exitTo}', style: const TextStyle(fontSize: 13.5)),
                            if (g.landmarks.isNotEmpty) Text(g.landmarks.join(' · '), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                          ]),
                        ),
                      ),
                  ],
                  if (s.nearby.isNotEmpty) ...[
                    SectionTitle(tx('৭০০ মিটারের মধ্যে', 'Within 700 m')),
                    for (final n in s.nearby)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(pick(n.nameBn, n.name)),
                        subtitle: Text(tx('${n.kindBn} · ${n.directionBn} দিকে', n.kind)),
                        trailing: Text(distance(n.distanceM), style: TextStyle(color: C.mutedFg)),
                      ),
                  ],
                  SourcesFooter(m.sources, checkedAt: m.checkedAt),
                  TrustFooter(itemKey: itemKeyOf('metro', s.id), itemType: 'metro-station', itemName: s.name),
                ]),
              ),
            ]);
          },
        ),
      );
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
