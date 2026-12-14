// Trip planner: the same `tours` documents as the website's TourPlanner, so a trip made here opens there too.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../community/auth.dart';
import '../community/ui.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class Trip {
  final String id;
  String name, destination, startDate, endDate;
  num budget;
  List<String> members, places;
  List<Map<String, dynamic>> expenses, todos;
  bool isActive, isShared, convertedToGuide;
  final DateTime? createdAt;

  Trip.fromDoc(this.id, Map<String, dynamic> d)
      : name = d['name'] ?? '',
        destination = d['destination'] ?? '',
        startDate = d['startDate'] ?? '',
        endDate = d['endDate'] ?? '',
        budget = (d['budget'] as num?) ?? 0,
        members = List<String>.from(d['members'] ?? const []),
        places = List<String>.from(d['places'] ?? const []),
        expenses = [for (final e in (d['expenses'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)],
        todos = [for (final e in (d['todos'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)],
        isActive = d['isActive'] != false,
        isShared = d['isShared'] == true,
        convertedToGuide = d['convertedToGuide'] == true,
        createdAt = (d['createdAt'] as Timestamp?)?.toDate();

  num get spent => expenses.fold<num>(0, (a, e) => a + ((e['amount'] as num?) ?? 0));

  /// Each member's balance: paid minus their equal share (positive = gets money back).
  Map<String, double> balances() {
    final share = members.isEmpty ? 0.0 : spent / members.length;
    return {
      for (final m in members) m: expenses.where((e) => e['paidBy'] == m).fold<double>(0, (a, e) => a + ((e['amount'] as num?) ?? 0)) - share,
    };
  }

  /// Fewest payments that settle everyone up.
  List<(String, String, double)> settle() {
    final debt = balances().entries.where((e) => e.value < -0.5).map((e) => [e.key, -e.value]).toList()..sort((a, b) => (b[1] as double).compareTo(a[1] as double));
    final cred = balances().entries.where((e) => e.value > 0.5).map((e) => [e.key, e.value]).toList()..sort((a, b) => (b[1] as double).compareTo(a[1] as double));
    final out = <(String, String, double)>[];
    var i = 0, j = 0;
    while (i < debt.length && j < cred.length) {
      final pay = (debt[i][1] as double) < (cred[j][1] as double) ? debt[i][1] as double : cred[j][1] as double;
      out.add((debt[i][0] as String, cred[j][0] as String, pay));
      debt[i][1] = (debt[i][1] as double) - pay;
      cred[j][1] = (cred[j][1] as double) - pay;
      if ((debt[i][1] as double) < 0.5) i++;
      if ((cred[j][1] as double) < 0.5) j++;
    }
    return out;
  }

  Map<String, dynamic> toUpdate() => {
        'name': name, 'destination': destination, 'startDate': startDate, 'endDate': endDate, 'budget': budget,
        'members': members, 'places': places, 'expenses': expenses, 'todos': todos, 'isActive': isActive, 'isShared': isShared,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}

String _newId() => DateTime.now().millisecondsSinceEpoch.toString();

class TripsPage extends StatefulWidget {
  const TripsPage({super.key});
  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  late Future<List<Trip>> trips = _load();

  // No orderBy here, so it needs no composite index; sorted on the phone instead.
  static Future<List<Trip>> _load() async {
    final s = await db.collection('tours').where('userId', isEqualTo: Auth.me!.uid).get();
    return [for (final d in s.docs) Trip.fromDoc(d.id, d.data())]..sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
  }

  Future<void> _create() async {
    final id = await showModalBottomSheet<String>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _NewTripSheet());
    if (id != null && mounted) {
      setState(() => trips = _load());
      context.push('/trips/$id');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Auth.me == null) {
      return PageScaffold(
        header: PageHeader(title: tx('ট্রিপ প্ল্যানার', 'Trip planner'), icon: Icons.luggage_outlined),
        children: [
          Empty(tx('ট্রিপ বানাতে, খরচ ভাগ করতে আর বন্ধুদের সাথে শেয়ার করতে লগইন করুন।', 'Log in to plan trips, split costs and share them with friends.')),
          FilledButton(onPressed: () => context.push('/login'), child: Text(tx('লগইন', 'Log in'))),
        ],
      );
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: Text(tx('নতুন ট্রিপ', 'New trip'))),
      body: RefreshIndicator(
        onRefresh: () async => setState(() => trips = _load()),
        child: FutureBuilder(
          future: trips,
          builder: (context, s) => CustomScrollView(slivers: [
            SliverToBoxAdapter(child: PageHeader(title: tx('ট্রিপ প্ল্যানার', 'Trip planner'), subtitle: tx('বাজেট, খরচ ভাগ, কী কী নিতে হবে — সব এক জায়গায়', 'Budget, cost split and packing list in one place'), icon: Icons.luggage_outlined)),
            if (s.hasError) SliverToBoxAdapter(child: Empty(tx('লোড হয়নি। টেনে রিফ্রেশ করুন।', 'Couldn\'t load. Pull down to retry.')))
            else if (!s.hasData) const SliverToBoxAdapter(child: Loading())
            else if (s.data!.isEmpty) SliverToBoxAdapter(child: Empty(tx('এখনো কোনো ট্রিপ নেই। “নতুন ট্রিপ” চেপে শুরু করুন।', 'No trips yet. Tap “New trip” to start.')))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                sliver: SliverList.separated(
                  itemCount: s.data!.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = s.data![i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        await context.push('/trips/${t.id}');
                        if (mounted) setState(() => trips = _load());
                      },
                      child: AppCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(t.name, style: Theme.of(context).textTheme.titleMedium)),
                            Pill(t.isActive ? tx('চলমান', 'Active') : tx('শেষ', 'Done'), bg: t.isActive ? C.secondary : C.muted, fg: t.isActive ? C.primary : C.mutedFg),
                          ]),
                          const SizedBox(height: 2),
                          Text([t.destination, if (t.startDate.isNotEmpty) '${_d(t.startDate)}${t.endDate.isNotEmpty ? ' – ${_d(t.endDate)}' : ''}'].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 13, color: C.mutedFg)),
                          const SizedBox(height: 8),
                          _BudgetBar(spent: t.spent, budget: t.budget),
                          const SizedBox(height: 4),
                          Text('${bn(t.members.length)} ${tx('জন', 'people')} · ${taka(t.spent)} / ${taka(t.budget)}', style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

String _d(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : shortDate(d);
}

class _BudgetBar extends StatelessWidget {
  final num spent, budget;
  const _BudgetBar({required this.spent, required this.budget});
  @override
  Widget build(BuildContext context) {
    final f = budget <= 0 ? 0.0 : (spent / budget).clamp(0, 1).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(value: f, minHeight: 8, backgroundColor: C.muted, color: spent > budget && budget > 0 ? C.destructive : C.primary),
    );
  }
}

InputDecoration _deco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.primary, width: 1.5)),
    );

class _NewTripSheet extends StatefulWidget {
  const _NewTripSheet();
  @override
  State<_NewTripSheet> createState() => _NewTripSheetState();
}

class _NewTripSheetState extends State<_NewTripSheet> {
  final name = TextEditingController(), dest = TextEditingController(), budget = TextEditingController();
  DateTimeRange? dates;
  bool busy = false;

  String _iso(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (name.text.trim().isEmpty || dest.text.trim().isEmpty) { toast(context, tx('নাম আর গন্তব্য দিন', 'Add a name and destination')); return; }
    setState(() => busy = true);
    try {
      final ref = await db.collection('tours').add({
        'name': name.text.trim(),
        'destination': dest.text.trim(),
        'startDate': dates == null ? '' : _iso(dates!.start),
        'endDate': dates == null ? '' : _iso(dates!.end),
        'budget': num.tryParse(budget.text.trim()) ?? 0,
        'members': [tx('আমি', 'Me')],
        'places': <String>[],
        'expenses': <Map>[],
        'todos': <Map>[],
        'isActive': true,
        'userId': Auth.me!.uid,
        'convertedToGuide': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context, ref.id);
    } catch (_) {
      if (mounted) toast(context, tx('ট্রিপ বানানো যায়নি', 'Couldn\'t create the trip'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tx('নতুন ট্রিপ', 'New trip'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(controller: name, decoration: _deco(tx('ট্রিপের নাম', 'Trip name'), hint: tx('যেমন: বন্ধুরা মিলে সাজেক', 'e.g. Sajek with friends'))),
          const SizedBox(height: 10),
          TextField(controller: dest, decoration: _deco(tx('গন্তব্য', 'Destination'))),
          const SizedBox(height: 10),
          TextField(controller: budget, keyboardType: TextInputType.number, decoration: _deco(tx('মোট বাজেট (৳)', 'Total budget (৳)'))),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final now = DateTime.now();
              final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 3));
              if (r != null) setState(() => dates = r);
            },
            icon: const Icon(Icons.date_range),
            label: Text(dates == null ? tx('তারিখ বাছুন', 'Pick dates') : '${shortDate(dates!.start)} – ${shortDate(dates!.end)}'),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: busy ? null : _save, child: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(tx('বানান', 'Create'))),
        ]),
      );
}

class TripPage extends StatefulWidget {
  final String id;
  const TripPage({super.key, required this.id});
  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  Trip? t;
  Object? error;

  DocumentReference<Map<String, dynamic>> get _ref => db.doc('tours/${widget.id}');

  @override
  void initState() {
    super.initState();
    _ref.get().then((s) { if (mounted) setState(() => s.exists ? t = Trip.fromDoc(s.id, s.data()!) : error = 'missing'); }).catchError((e) { if (mounted) setState(() => error = e); });
  }

  Future<void> _save() async {
    setState(() {});
    try {
      await _ref.update(t!.toUpdate());
    } catch (_) {
      if (mounted) toast(context, tx('সেভ হয়নি — ইন্টারনেট দেখুন', 'Not saved — check your internet'));
    }
  }

  Future<String?> _ask(String title, {String? label, TextInputType? kb}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, keyboardType: kb, decoration: _deco(label ?? title), onSubmitted: (v) => Navigator.pop(ctx, v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('বাদ', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tx('যোগ করুন', 'Add'))),
        ],
      ),
    );
  }

  Future<void> _addExpense() async {
    final desc = TextEditingController(), amt = TextEditingController();
    var paidBy = t!.members.first;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tx('খরচ যোগ করুন', 'Add an expense'), style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(controller: desc, autofocus: true, decoration: _deco(tx('কীসের খরচ', 'What for'), hint: tx('যেমন: বাস ভাড়া', 'e.g. bus fare'))),
            const SizedBox(height: 10),
            TextField(controller: amt, keyboardType: TextInputType.number, decoration: _deco(tx('টাকা (৳)', 'Amount (৳)'))),
            const SizedBox(height: 10),
            Text(tx('কে দিয়েছে', 'Paid by'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
            Wrap(spacing: 6, children: [for (final m in t!.members) ChoiceChip(label: Text(m), selected: paidBy == m, onSelected: (_) => set(() => paidBy = m))]),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tx('যোগ করুন', 'Add'))),
          ]),
        ),
      ),
    );
    final a = num.tryParse(amt.text.trim());
    if (ok == true && desc.text.trim().isNotEmpty && a != null && a > 0) {
      t!.expenses.add({'id': _newId(), 'description': desc.text.trim(), 'amount': a, 'paidBy': paidBy});
      _save();
    }
  }

  Future<void> _toGuide() async {
    final how = TextEditingController(), budgetNote = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx('ট্রাভেল গাইড বানান', 'Make a travel guide')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tx('এই ট্রিপ থেকে অন্য পথিকদের জন্য একটা গাইড। মডারেটর অনুমোদন দিলে প্রকাশ হবে আর আপনি ১৫ পয়েন্ট পাবেন।', 'A guide for other travellers from this trip. It goes live after a moderator approves it, and you get 15 points.'), style: TextStyle(fontSize: 13, color: C.mutedFg)),
            const SizedBox(height: 12),
            TextField(controller: how, maxLines: 3, decoration: _deco(tx('যেভাবে যাবেন *', 'How to get there *'))),
            const SizedBox(height: 10),
            TextField(controller: budgetNote, maxLines: 2, decoration: _deco(tx('বাজেটের বিবরণ', 'Budget notes'))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('বাদ', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tx('পাঠান', 'Send'))),
        ],
      ),
    );
    if (ok != true) return;
    if (how.text.trim().isEmpty) { if (mounted) toast(context, tx('“যেভাবে যাবেন” লিখুন', 'Fill in “How to get there”')); return; }
    final x = t!;
    try {
      final when = [if (x.startDate.isNotEmpty) _d(x.startDate), if (x.endDate.isNotEmpty) _d(x.endDate)].join(' – ');
      await db.collection('travelGuides').add({
        'placeName': x.destination,
        'place': x.destination,
        'description': tx('${x.name} - ${bn(x.members.length)} জন সদস্য নিয়ে $when ভ্রমণ', '${x.name} - a trip with ${x.members.length} members, $when'),
        'approximateBudget': '৳${x.budget}',
        'budget': '৳${x.budget}',
        'budgetDescription': budgetNote.text.trim(),
        'mustVisitPlaces': x.places,
        'recommendedHotels': <String>[],
        'howToGo': how.text.trim(),
        'sourceType': 'tour_conversion',
        'sourceTourId': x.id,
        'createdBy': Auth.me!.uid,
        'creatorName': Auth.name,
        'status': 'pending',
        'lastUpdated': '${_monthsEn[DateTime.now().month - 1]} ${DateTime.now().year}',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _ref.update({'convertedToGuide': true, 'updatedAt': FieldValue.serverTimestamp()});
      setState(() => x.convertedToGuide = true);
      if (mounted) toast(context, tx('ধন্যবাদ! মডারেটর যাচাইয়ের পর গাইডটি প্রকাশ হবে।', 'Thanks! The guide goes live after a moderator checks it.'));
    } catch (_) {
      if (mounted) toast(context, tx('পাঠানো যায়নি', 'Couldn\'t send'));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (error != null) return PageScaffold(header: PageHeader(title: tx('ট্রিপ', 'Trip'), icon: Icons.luggage_outlined), children: [Empty(tx('ট্রিপটা খোলা যায়নি।', 'Couldn\'t open this trip.'))]);
    if (t == null) return const Scaffold(body: Loading());
    final x = t!;
    final bal = x.balances();
    final share = x.members.isEmpty ? 0 : x.spent / x.members.length;
    final settle = x.settle();
    final shareUrl = 'https://pathik-db6ee.web.app/trip/${x.id}';

    Widget section(String title, IconData icon, List<Widget> children, {Widget? action}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Icon(icon, size: 20, color: C.primary), const SizedBox(width: 8), Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)), ?action]),
              const SizedBox(height: 8),
              ...children,
            ]),
          ),
        );

    return PageScaffold(
      header: PageHeader(
        title: x.name,
        subtitle: [x.destination, if (x.startDate.isNotEmpty) '${_d(x.startDate)}${x.endDate.isNotEmpty ? ' – ${_d(x.endDate)}' : ''}'].where((s) => s.isNotEmpty).join(' · '),
        icon: Icons.luggage_outlined,
        actions: [
          PopupMenuButton<String>(
            iconColor: Colors.white,
            onSelected: (v) async {
              if (v == 'done') { x.isActive = !x.isActive; _save(); }
              if (v == 'guide') _toGuide();
              if (v == 'delete') {
                final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                  title: Text(tx('ট্রিপটা মুছবেন?', 'Delete this trip?')),
                  content: Text(tx('এটা আর ফেরত আনা যাবে না।', 'This can\'t be undone.')),
                  actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('না', 'No'))), FilledButton(style: FilledButton.styleFrom(backgroundColor: C.destructive), onPressed: () => Navigator.pop(ctx, true), child: Text(tx('মুছুন', 'Delete')))],
                ));
                if (yes == true) {
                  await _ref.delete();
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'done', child: Text(x.isActive ? tx('ট্রিপ শেষ হিসেবে চিহ্নিত করুন', 'Mark trip as done') : tx('আবার চালু করুন', 'Mark as active'))),
              if (!x.convertedToGuide) PopupMenuItem(value: 'guide', child: Text(tx('ট্রাভেল গাইড বানান', 'Make a travel guide'))),
              PopupMenuItem(value: 'delete', child: Text(tx('ট্রিপ মুছুন', 'Delete trip'), style: TextStyle(color: C.destructive))),
            ],
          ),
        ],
      ),
      children: [
        section(tx('বাজেট', 'Budget'), Icons.account_balance_wallet_outlined, [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(taka(x.spent), style: TextStyle(fontFamily: display, fontSize: 30, fontWeight: FontWeight.w700, color: x.spent > x.budget && x.budget > 0 ? C.destructive : C.primary)),
            Padding(padding: const EdgeInsets.only(bottom: 6, left: 6), child: Text('/ ${taka(x.budget)}', style: TextStyle(color: C.mutedFg))),
            const Spacer(),
            TextButton(
              onPressed: () async {
                final v = await _ask(tx('মোট বাজেট (৳)', 'Total budget (৳)'), kb: TextInputType.number);
                final n = num.tryParse(v?.trim() ?? '');
                if (n != null) { x.budget = n; _save(); }
              },
              child: Text(tx('বদলান', 'Change')),
            ),
          ]),
          _BudgetBar(spent: x.spent, budget: x.budget),
          const SizedBox(height: 4),
          Text(x.budget <= 0 ? '' : x.spent > x.budget ? tx('বাজেটের চেয়ে ${taka(x.spent - x.budget)} বেশি', '${taka(x.spent - x.budget)} over budget') : tx('আর ${taka(x.budget - x.spent)} বাকি', '${taka(x.budget - x.spent)} left'), style: TextStyle(fontSize: 13, color: C.mutedFg)),
        ]),
        section(tx('সদস্য', 'Members'), Icons.group_outlined, [
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final m in x.members)
              InputChip(
                label: Text(m),
                onDeleted: x.members.length <= 1 || x.expenses.any((e) => e['paidBy'] == m) ? null : () { x.members.remove(m); _save(); },
              ),
          ]),
        ], action: IconButton(onPressed: () async {
          final v = (await _ask(tx('সদস্যের নাম', 'Member name')))?.trim();
          if (v != null && v.isNotEmpty && !x.members.contains(v)) { x.members.add(v); _save(); }
        }, icon: Icon(Icons.person_add_alt, color: C.primary))),
        section(tx('খরচ', 'Expenses'), Icons.receipt_long_outlined, [
          if (x.expenses.isEmpty) Text(tx('এখনো কোনো খরচ নেই', 'No expenses yet'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
          for (final e in x.expenses)
            Dismissible(
              key: ValueKey(e['id']),
              direction: DismissDirection.endToStart,
              background: Container(color: C.destructive, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), child: const Icon(Icons.delete, color: Colors.white)),
              onDismissed: (_) { x.expenses.remove(e); _save(); },
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${e['description']}'),
                subtitle: Text('${tx('দিয়েছে', 'Paid by')} ${e['paidBy']}'),
                trailing: Text(taka((e['amount'] as num?) ?? 0), style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          if (x.expenses.isNotEmpty) Text(tx('মুছতে বাঁয়ে টানুন', 'Swipe left to delete'), style: TextStyle(fontSize: 11.5, color: C.mutedFg)),
        ], action: IconButton(onPressed: _addExpense, icon: Icon(Icons.add_circle_outline, color: C.primary))),
        if (x.expenses.isNotEmpty && x.members.length > 1)
          section(tx('হিসাব মেলান', 'Settle up'), Icons.balance_outlined, [
            Text(tx('মাথাপিছু ${taka(share)}', '${taka(share)} per person'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
            const SizedBox(height: 6),
            for (final m in x.members)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(child: Text(m)),
                  Text(bal[m]!.abs() < 0.5 ? tx('মিটে গেছে', 'settled') : bal[m]! > 0 ? tx('পাবে ${taka(bal[m]!)}', 'gets ${taka(bal[m]!)}') : tx('দেবে ${taka(-bal[m]!)}', 'owes ${taka(-bal[m]!)}'),
                      style: TextStyle(fontWeight: FontWeight.w600, color: bal[m]!.abs() < 0.5 ? C.mutedFg : bal[m]! > 0 ? C.primary : C.destructive)),
                ]),
              ),
            if (settle.isNotEmpty) ...[
              const Divider(height: 20),
              for (final (from, to, amt) in settle) Text('• ${tx('$from → $to: ${taka(amt)}', '$from pays $to ${taka(amt)}')}', style: const TextStyle(fontSize: 14)),
            ],
          ]),
        section(tx('যেসব জায়গায় যাবো', 'Places to visit'), Icons.place_outlined, [
          if (x.places.isEmpty) Text(tx('জায়গা যোগ করুন', 'Add places'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
          for (final p in x.places)
            ListTile(contentPadding: EdgeInsets.zero, dense: true, leading: Icon(Icons.place, color: C.primary, size: 20), title: Text(p), trailing: IconButton(onPressed: () { x.places.remove(p); _save(); }, icon: const Icon(Icons.close, size: 18))),
        ], action: IconButton(onPressed: () async {
          final v = (await _ask(tx('জায়গার নাম', 'Place name')))?.trim();
          if (v != null && v.isNotEmpty) { x.places.add(v); _save(); }
        }, icon: Icon(Icons.add_location_alt_outlined, color: C.primary))),
        section(tx('কী কী করতে/নিতে হবে', 'To-do & packing'), Icons.checklist, [
          if (x.todos.isEmpty) Text(tx('যেমন: টিকিট কাটা, পাওয়ার ব্যাংক', 'e.g. buy tickets, power bank'), style: TextStyle(color: C.mutedFg, fontSize: 13)),
          for (final td in x.todos)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: td['completed'] == true,
              onChanged: (v) { td['completed'] = v == true; _save(); },
              title: Text('${td['text']}', style: TextStyle(decoration: td['completed'] == true ? TextDecoration.lineThrough : null)),
              secondary: IconButton(onPressed: () { x.todos.remove(td); _save(); }, icon: const Icon(Icons.close, size: 18)),
            ),
        ], action: IconButton(onPressed: () async {
          final v = (await _ask(tx('কাজ', 'Item')))?.trim();
          if (v != null && v.isNotEmpty) { x.todos.add({'id': _newId(), 'text': v, 'completed': false}); _save(); }
        }, icon: Icon(Icons.add_task, color: C.primary))),
        section(tx('শেয়ার', 'Share'), Icons.share_outlined, [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: x.isShared,
            onChanged: (v) { x.isShared = v; _save(); },
            title: Text(tx('লিংক দিয়ে দেখা যাবে', 'Anyone with the link can view')),
            subtitle: Text(tx('শুধু দেখা যাবে, বদলানো যাবে না', 'View only, nobody else can edit'), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
          ),
          if (x.isShared)
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: shareUrl));
                if (context.mounted) toast(context, tx('লিংক কপি হয়েছে', 'Link copied'));
              },
              icon: const Icon(Icons.link),
              label: Text(tx('লিংক কপি করুন', 'Copy link')),
            ),
        ]),
        if (x.convertedToGuide) Padding(padding: const EdgeInsets.only(bottom: 16), child: Pill(tx('ট্রাভেল গাইড হিসেবে পাঠানো হয়েছে', 'Sent as a travel guide'), icon: Icons.menu_book, bg: C.secondary, fg: C.primary)),
      ],
    );
  }
}

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
