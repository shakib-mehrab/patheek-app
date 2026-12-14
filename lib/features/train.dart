import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../community/trust.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/metro_schedule.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../data/saved.dart';
import '../widgets/common.dart';

class TrainPage extends StatefulWidget {
  const TrainPage({super.key});
  @override
  State<TrainPage> createState() => _TrainPageState();
}

class _TrainPageState extends State<TrainPage> {
  String q = '';
  bool runningOnly = false, hideOffToday = false;
  late final _f = Repo.trains();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Train>>(
          future: _f,
          builder: (c, all) {
            final today = todayKey();
            final list = all.where((t) {
              if (runningOnly && trainProgress(t) == null) return false;
              if (hideOffToday && t.offDay == today) return false;
              return matches(q, [t.name, t.nameBn, t.number, t.from, t.fromBn, t.to, t.toBn]);
            }).toList()
              ..sort((a, b) => a.departure.compareTo(b.departure));
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: PageHeader(title: tx('আন্তঃনগর ট্রেন', 'Intercity trains'), subtitle: tx('সময়, বন্ধের দিন, এখন কোথায় — বাংলাদেশ রেলওয়ের সময়সূচি', 'Times, off days, where they are now — Bangladesh Railway timetable'), icon: Icons.train, tone: Tone.transport)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverList.list(children: [
                  SearchBox(hint: tx('ট্রেনের নাম, নম্বর বা স্টেশন', 'Train name, number or station'), onChanged: (v) => setState(() => q = v)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    FilterChip(label: Text(tx('এখন চলছে', 'Running now')), selected: runningOnly, onSelected: (v) => setState(() => runningOnly = v)),
                    FilterChip(label: Text(tx('আজ বন্ধগুলো লুকান', 'Hide off today')), selected: hideOffToday, onSelected: (v) => setState(() => hideOffToday = v)),
                  ]),
                  const SizedBox(height: 8),
                  Text('${bn(list.length)} ${tx('টি ট্রেন', 'trains')}', style: TextStyle(color: C.mutedFg, fontSize: 13)),
                  const SizedBox(height: 4),
                ]),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _TrainCard(t: list[i], today: today),
                ),
              ),
            ]);
          },
        ),
      );
}

class _TrainCard extends StatelessWidget {
  final Train t;
  final String today;
  const _TrainCard({required this.t, required this.today});
  @override
  Widget build(BuildContext context) {
    final off = t.offDay == today;
    final p = trainProgress(t);
    return AppCard(
      onTap: () => context.push('/train/${t.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${t.title} (${bn(t.number)})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5))),
          if (off) Pill(tx('আজ বন্ধ', 'Off today'), bg: const Color(0xFFFDE8E8), fg: C.destructive) else if (p != null) Pill(tx('এখন পথে', 'On the way'), bg: C.secondary, fg: C.primary),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(time12(t.departure), style: const TextStyle(fontWeight: FontWeight.w600)), Text(t.fromName, style: TextStyle(fontSize: 13, color: C.mutedFg))])),
          Column(children: [Icon(Icons.arrow_forward, size: 16, color: C.mutedFg), Text(duration(t.durationMinutes), style: TextStyle(fontSize: 11.5, color: C.mutedFg))]),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(time12(t.arrival), style: const TextStyle(fontWeight: FontWeight.w600)), Text(t.toName, style: TextStyle(fontSize: 13, color: C.mutedFg))])),
        ]),
        if (p != null) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: p, minHeight: 4, borderRadius: BorderRadius.circular(2), color: C.destructive, backgroundColor: C.muted)),
        if (t.offDay != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${tx('সাপ্তাহিক বন্ধ', 'Weekly off')}: ${dayName(t.offDay!)}', style: TextStyle(fontSize: 12.5, color: C.mutedFg))),
      ]),
    );
  }
}

class TrainDetailPage extends StatelessWidget {
  final String id;
  const TrainDetailPage({super.key, required this.id});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Train>>(
          future: Repo.trains(),
          builder: (c, all) {
            final t = all.firstWhere((x) => x.id == id, orElse: () => all.first);
            final key = 'train:${t.id}';
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: PageHeader(title: '${t.title} (${bn(t.number)})', subtitle: '${t.fromName} → ${t.toName}', icon: Icons.train, tone: Tone.transport, actions: [
                  ValueListenableBuilder(valueListenable: Saved.items, builder: (_, _, _) => IconButton(onPressed: () => Saved.toggle(SavedItem(key, t.title, '${t.fromName} → ${t.toName}', '/train/${t.id}')), icon: Icon(Saved.has(key) ? Icons.bookmark : Icons.bookmark_border, color: Colors.white))),
                ]),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(children: [
                  if (t.image != null) ...[NetImage(t.image!, height: 180, width: double.infinity), if (t.imageCredit != null) Text(t.imageCredit!, style: TextStyle(fontSize: 11, color: C.mutedFg)), const SizedBox(height: 12)],
                  AppCard(
                    child: Column(children: [
                      _row(tx('ছাড়ে', 'Departs'), '${time12(t.departure)} · ${t.fromName}'),
                      _row(tx('পৌঁছায়', 'Arrives'), '${time12(t.arrival)} · ${t.toName}${t.overnight ? tx(' (পরদিন)', ' (next day)') : ''}'),
                      _row(tx('সময় লাগে', 'Duration'), duration(t.durationMinutes)),
                      _row(tx('সাপ্তাহিক বন্ধ', 'Weekly off'), t.offDay == null ? tx('নেই', 'None') : dayName(t.offDay!)),
                      if (t.classes.isNotEmpty) _row(tx('শ্রেণি', 'Classes'), t.classes.join(', ').replaceAll('_', ' ')),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: () => openUrl(t.bookUrl), icon: const Icon(Icons.confirmation_number_outlined), label: Text(tx('অনলাইনে টিকিট কাটুন', 'Buy tickets online'))),
                  const SizedBox(height: 8),
                  Text(tx('সময় মাঝে মাঝে বদলায় — যাত্রার আগে রেলওয়ের সাইটে মিলিয়ে নিন।', 'Times change sometimes — check the railway site before you travel.'), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                  SourcesFooter(t.sources, checkedAt: t.checkedAt),
                  TrustFooter(itemKey: itemKeyOf('train', t.id), itemType: 'train', itemName: t.title),
                ]),
              ),
            ]);
          },
        ),
      );

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 110, child: Text(k, style: TextStyle(color: C.mutedFg))), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w500)))]),
      );
}
