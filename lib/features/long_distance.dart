import 'package:material_ui/material_ui.dart';

import '../community/trust.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/common.dart';

class LongDistancePage extends StatefulWidget {
  const LongDistancePage({super.key});
  @override
  State<LongDistancePage> createState() => _LongDistancePageState();
}

class _LongDistancePageState extends State<LongDistancePage> {
  String q = '';
  int shown = 25;
  late final _f = Future.wait([Repo.busTerminals(), Repo.districtNames()]);

  @override
  Widget build(BuildContext context) {
    final booking = [
      ('Shohoz', 'https://www.shohoz.com/bus-tickets', tx('অনেক কোম্পানির বাস টিকিট এক জায়গায়', 'Tickets from many bus companies in one place')),
      (tx('BRTC (সরকারি)', 'BRTC (government)'), 'http://www.brtc.gov.bd/', tx('বিআরটিসি আন্তঃজেলা ও শহরের বাস', 'BRTC intercity and city buses')),
    ];
    final hubs = [
      (tx('গাবতলী', 'Gabtoli'), tx('উত্তর ও পশ্চিমাঞ্চল — রাজশাহী, খুলনা, রংপুর, কুষ্টিয়া, যশোর', 'North & west — Rajshahi, Khulna, Rangpur, Kushtia, Jashore')),
      (tx('সায়েদাবাদ', 'Sayedabad'), tx('দক্ষিণ ও পূর্বাঞ্চল — চট্টগ্রাম, কক্সবাজার, সিলেট, কুমিল্লা, বরিশাল', 'South & east — Chattogram, Cox\'s Bazar, Sylhet, Cumilla, Barishal')),
      (tx('মহাখালী', 'Mohakhali'), tx('উত্তর-পূর্বাঞ্চল — ময়মনসিংহ, টাঙ্গাইল, জামালপুর, সিলেট', 'North-east — Mymensingh, Tangail, Jamalpur, Sylhet')),
    ];
    return Scaffold(
      body: Async<List<Object>>(
        future: _f,
        builder: (c, d) {
          final all = d[0] as List<Poi>;
          final dn = d[1] as Map<String, String>;
          final list = all.where((t) => matches(q, [t.name, t.nameBn, t.operator, dn[t.district ?? ''], t.district])).toList();
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(child: PageHeader(title: tx('দূরপাল্লার বাস', 'Long-distance buses'), subtitle: tx('টার্মিনাল খুঁজুন, টিকিট কাটুন অফিসিয়াল প্ল্যাটফর্মে', 'Find terminals, buy tickets on the official platforms'), icon: Icons.airport_shuttle, tone: Tone.transport)),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.list(children: [
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tx('অনলাইনে টিকিট', 'Tickets online'), style: Theme.of(context).textTheme.titleMedium),
                    for (final (name, url, note) in booking)
                      ListTile(contentPadding: EdgeInsets.zero, title: Text(name), subtitle: Text(note), trailing: OutlinedButton(onPressed: () => openUrl(url), child: Text(tx('খুলুন', 'Open')))),
                    Text(tx('ভাড়া ও সময় প্রায়ই বদলায়, তাই পথিক এগুলো নিজে দেখায় না — সরাসরি কোম্পানি বা প্ল্যাটফর্মে মিলিয়ে নিন।', 'Fares and times change often, so Pathik doesn\'t show them itself — check with the company or platform directly.'), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                  ]),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tx('ঢাকার প্রধান টার্মিনাল', 'Dhaka\'s main terminals'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    for (final (n, s) in hubs) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text.rich(TextSpan(children: [TextSpan(text: n, style: const TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: ' — $s')]), style: const TextStyle(fontSize: 13.5))),
                  ]),
                ),
                SectionTitle('${tx('সারাদেশের বাস টার্মিনাল ও স্ট্যান্ড', 'Bus terminals and stands across the country')} (${bn(all.length)})'),
                SearchBox(hint: tx('জেলা, এলাকা বা কোম্পানির নাম', 'District, area or company name'), onChanged: (v) => setState(() { q = v; shown = 25; })),
                const SizedBox(height: 8),
                if (list.isEmpty) Empty(tx('পাওয়া যায়নি', 'Not found')),
                for (final t in list.take(shown))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text([if (t.nameBn != null) t.name, t.operator, dn[t.district ?? '']].whereType<String>().join(' · '), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                        const SizedBox(height: 6),
                        Row(children: [
                          Expanded(child: MapButtons(t.lat, t.lon)),
                          IconButton(tooltip: tx('ভুল জানান', 'Report a mistake'), onPressed: () => showReportSheet(context, itemKey: itemKeyOf('bus-terminal', t.id), itemType: 'bus-terminal', itemName: t.title), icon: Icon(Icons.flag_outlined, color: C.mutedFg, size: 20)),
                        ]),
                      ]),
                    ),
                  ),
                if (list.length > shown) OutlinedButton(onPressed: () => setState(() => shown += 25), child: Text(tx('আরও দেখুন', 'Show more'))),
                SourcesFooter(all.isEmpty ? const [] : all.first.sources.take(1).map((s) => Source('OpenStreetMap', 'https://www.openstreetmap.org/copyright', s.license)).toList()),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
