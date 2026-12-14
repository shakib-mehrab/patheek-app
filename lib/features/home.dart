import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/metro_schedule.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/common.dart';
import 'me.dart' show LangToggle;

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _q = TextEditingController();
  late final _trains = Repo.trains();
  late final _places = Repo.places();
  late final _dn = Repo.districtNames();

  List<(String, IconData, String)> get cats => [
        ('/local-bus', Icons.directions_bus, tx('লোকাল বাস', 'Local bus')),
        ('/metro', Icons.tram, tx('মেট্রো', 'Metro')),
        ('/train', Icons.train, tx('ট্রেন', 'Train')),
        ('/explore', Icons.explore_outlined, tx('ঘুরি', 'Explore')),
        ('/restaurants', Icons.restaurant, tx('খাবার', 'Food')),
        ('/hotels', Icons.apartment, tx('থাকা', 'Stay')),
        ('/markets', Icons.shopping_bag_outlined, tx('বাজার', 'Market')),
        ('/famous', Icons.card_giftcard, tx('বিখ্যাত', 'Famous')),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Row(children: [
            Text(tx('পথিক', 'Pathik'), style: const TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: 30, color: C.primary)),
            const Spacer(),
            const LangToggle(),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _q,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => context.push('/search?q=${Uri.encodeComponent(v.trim())}'),
            decoration: InputDecoration(hintText: tx('কোথায় যাবেন? স্টেশন, জায়গা, খাবার…', 'Where to? Station, place, food…'), prefixIcon: const Icon(Icons.search, color: C.mutedFg)),
          ),
          const SizedBox(height: 14),
          const _BusCard(),
          const SizedBox(height: 12),
          const _MetroRouteCard(),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.92,
            children: [
              for (final (path, icon, label) in cats)
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  onTap: () => context.push(path),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(width: 40, height: 40, decoration: BoxDecoration(color: C.secondary, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: C.primary, size: 22)),
                    const SizedBox(height: 6),
                    Text(label, style: const TextStyle(fontSize: 13), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
            ],
          ),
          FutureBuilder(
            future: _trains,
            builder: (c, s) {
              final today = todayKey();
              final off = (s.data ?? const <Train>[]).where((t) => t.offDay == today).length;
              if (off == 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AppCard(
                  color: C.warnBg,
                  borderColor: C.warnBorder,
                  onTap: () => context.push('/train'),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_rounded, color: C.warn),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${tx('আজ', 'Today')} ${dayName(today)} — ${bn(off)}${tx('টি আন্তঃনগর ট্রেন বন্ধ', ' intercity trains are off')}', style: const TextStyle(fontSize: 14))),
                    Text(tx('দেখুন', 'See'), style: const TextStyle(color: C.primary, fontWeight: FontWeight.w600)),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          SectionTitle(tx('ঘুরতে যান', 'Go explore'), trailing: TextButton(onPressed: () => context.push('/explore'), child: Text(tx('সব জায়গা', 'All places')))),
          SizedBox(
            height: 190,
            child: FutureBuilder(
              future: Future.wait([_places, _dn]),
              builder: (c, s) {
                if (!s.hasData) return const SizedBox.shrink();
                final places = s.data![0] as List<Place>;
                final dn = s.data![1] as Map<String, String>;
                final featured = places.where((p) => p.image != null && p.summary != null).toList();
                final pickd = [for (var i = 0; i < featured.length; i += 7) featured[i]].take(8).toList();
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pickd.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final p = pickd[i];
                    return GestureDetector(
                      onTap: () => context.push('/place/${p.id}'),
                      child: SizedBox(
                        width: 168,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          NetImage(p.image!.replaceAll('width=800', 'width=480'), height: 120, width: 168),
                          const SizedBox(height: 6),
                          Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                          Text('${p.categoryName} · ${dn[p.district] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.mutedFg)),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            color: C.secondary,
            borderColor: C.secondary,
            onTap: () => context.push('/sources'),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.verified_user_outlined, color: C.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tx('তথ্যগুলো কোথা থেকে আসছে?', 'Where does this info come from?'), style: const TextStyle(fontWeight: FontWeight.w600, color: C.secondaryFg)),
                  const SizedBox(height: 4),
                  Text(tx('বাংলাদেশ রেলওয়ে, DMTCL/DTCA, বিআরটিএ, OpenStreetMap, Wikipedia ও পথিক কমিউনিটি।', 'Bangladesh Railway, DMTCL/DTCA, BRTA, OpenStreetMap, Wikipedia and the Pathik community.'), style: const TextStyle(fontSize: 13.5, color: C.secondaryFg)),
                  const SizedBox(height: 6),
                  Text('${tx('সব উৎস', 'All sources')} →', style: const TextStyle(color: C.primary, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The new feature, front and centre: where does the bus go?
class _BusCard extends StatelessWidget {
  const _BusCard();
  @override
  Widget build(BuildContext context) => Material(
        color: C.primary,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/local-bus'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tx('নতুন · ঢাকার লোকাল বাস', 'New · Dhaka local buses'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(tx('কোন বাস কোথায় যায়, ভাড়া কত?', 'Which bus goes where, and the fare?'), style: const TextStyle(fontFamily: display, fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(tx('১৮৩টি বাস · সরাসরি ও একবার বদলে', '183 buses · direct and with one change'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                ]),
              ),
              Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.directions_bus, color: Colors.white, size: 30)),
            ]),
          ),
        ),
      );
}

class _MetroRouteCard extends StatefulWidget {
  const _MetroRouteCard();
  @override
  State<_MetroRouteCard> createState() => _MetroRouteCardState();
}

class _MetroRouteCardState extends State<_MetroRouteCard> {
  late final _f = Future.wait([Repo.metro(), SharedPreferences.getInstance()]);
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _f,
        builder: (c, s) {
          if (!s.hasData) return Container(height: 120, decoration: BoxDecoration(color: C.muted, borderRadius: BorderRadius.circular(20)));
          final m = s.data![0] as MetroData;
          final p = s.data![1] as SharedPreferences;
          final fromId = p.getString('metro.from') ?? 'karwan-bazar', toId = p.getString('metro.to') ?? 'uttara-north';
          final a = m.stations.where((x) => x.id == fromId).firstOrNull, b = m.stations.where((x) => x.id == toId).firstOrNull;
          if (a == null || b == null || a.id == b.id) return const SizedBox.shrink();
          final next = nextAt(m, a.id, directionFor(m, a.id, b.id), n: 2);
          return AppCard(
            onTap: () => context.push('/metro'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(tx('আপনার রুট · মেট্রো', 'Your route · Metro'), style: const TextStyle(fontSize: 13, color: C.mutedFg)),
                const Spacer(),
                Pill(tx('সময়সূচি অনুযায়ী', 'By the timetable')),
              ]),
              const SizedBox(height: 4),
              Text('${a.name} → ${b.name}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
              const SizedBox(height: 2),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (next.isNotEmpty)
                  Text.rich(TextSpan(children: [
                    TextSpan(text: bn(next[0]), style: const TextStyle(fontFamily: display, fontSize: 38, fontWeight: FontWeight.w700, color: C.transport, height: 1.1)),
                    TextSpan(text: ' ${tx('মিনিট', 'min')}', style: const TextStyle(fontSize: 16)),
                  ]))
                else
                  Text(tx('আজ আর ট্রেন নেই', 'No more trains today'), style: const TextStyle(fontFamily: display, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('${next.length > 1 ? '${tx('পরেরটা', 'next')} ${bn(next[1])} ${tx('মিনিট', 'min')} · ' : ''}${tx('ভাড়া', 'Fare')} ${taka(m.fare(a.id, b.id))}', style: const TextStyle(fontSize: 13.5, color: C.mutedFg)),
                  ),
                ),
              ]),
            ]),
          );
        },
      );
}
