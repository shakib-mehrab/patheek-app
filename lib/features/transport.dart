import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/metro_schedule.dart';
import '../data/repository.dart';
import '../widgets/common.dart';
import 'metro.dart' show MetroLineStrip;

class TransportPage extends StatelessWidget {
  const TransportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('/local-bus', Icons.directions_bus, tx('ঢাকার লোকাল বাস', 'Dhaka local buses'), tx('কোন বাস কোথায় যায়, ভাড়া কত — রুট খুঁজুন', 'Which bus goes where, and the fare — find a route'), tx('নতুন', 'New'), C.warnBg, C.warnFg),
      ('/metro', Icons.tram, tx('ঢাকা মেট্রো রেল', 'Dhaka Metro Rail'), tx('ভাড়া, পরের ট্রেন, স্টেশনের কাছে কী আছে', 'Fares, next train, what\'s near the station'), tx('সরকারি উৎস', 'Official source'), C.transportTint, C.transport),
      ('/train', Icons.train, tx('আন্তঃনগর ট্রেন', 'Intercity trains'), tx('১২০টি যাত্রা · সময়, বন্ধের দিন, এখন কোথায়', '120 journeys · times, off days, where they are now'), tx('সরকারি উৎস', 'Official source'), C.transportTint, C.transport),
      ('/long-distance', Icons.airport_shuttle, tx('দূরপাল্লার বাস', 'Long-distance buses'), tx('সারাদেশের টার্মিনাল ও অনলাইন টিকিট', 'Terminals across the country and online tickets'), 'OpenStreetMap', C.secondary, C.primary),
    ];
    return PageScaffold(
      header: PageHeader(title: tx('যাতায়াত', 'Transport'), subtitle: tx('কোথায় যাবো? কেমনে যাবো?', 'Where to? How to get there?'), icon: Icons.tram, tone: Tone.transport, back: false),
      children: [
        for (final (path, icon, title, sub, badge, tint, fg) in tiles)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => context.push(path),
              child: Row(children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: fg, size: 28)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(sub, style: const TextStyle(fontSize: 13, color: C.mutedFg)),
                    const SizedBox(height: 6),
                    Pill(badge),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: C.mutedFg),
              ]),
            ),
          ),
        const SizedBox(height: 6),
        Async(
          future: Future.wait([Repo.metro(), Repo.trains()]),
          builder: (c, d) {
            final running = (d[1] as List).where((t) => trainProgress(t) != null).length;
            return Column(children: [
              AppCard(
                padding: EdgeInsets.zero,
                onTap: () => context.push('/metro'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.fromLTRB(14, 14, 14, 0), child: Row(children: [Text(tx('MRT-6 এখন', 'MRT-6 now'), style: Theme.of(context).textTheme.titleMedium), const Spacer(), Text(tx('সময়সূচি অনুযায়ী', 'By the timetable'), style: const TextStyle(fontSize: 12, color: C.mutedFg))])),
                  MetroLineStrip(data: d[0] as dynamic),
                ]),
              ),
              const SizedBox(height: 10),
              Material(
                color: C.primary,
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => context.push('/train'),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tx('সারাদেশে এই মুহূর্তে', 'Across the country right now'), style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                      Text.rich(TextSpan(children: [
                        TextSpan(text: bn(running), style: const TextStyle(fontFamily: display, fontSize: 44, fontWeight: FontWeight.w700, color: Colors.white)),
                        TextSpan(text: tx(' টি ট্রেন পথে', ' trains on the way'), style: const TextStyle(fontSize: 18, color: Colors.white)),
                      ])),
                    ]),
                  ),
                ),
              ),
            ]);
          },
        ),
      ],
    );
  }
}
