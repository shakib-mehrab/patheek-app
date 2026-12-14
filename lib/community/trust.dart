// Trust layer, shared with the website: "is this still correct?" votes (verifications) and
// "report a mistake" (reports). Item keys and scopes match src/data/catalog.ts and staffService.ts,
// so app reports land in the same moderator queues.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import 'auth.dart';
import 'ui.dart';

String itemKeyOf(String type, String id) {
  final k = '$type:$id'.replaceAll('/', '_');
  return k.length > 190 ? k.substring(0, 190) : k;
}

const itemTypeScope = {
  'restaurants': 'restaurants', 'stays': 'hotels', 'hotels': 'hotels', 'markets': 'markets', 'place': 'places', 'train': 'trains',
  'metro': 'metro', 'metro-station': 'metro', 'local-bus': 'buses', 'bus-terminal': 'buses', 'guide': 'guides',
};

class Trust {
  static CollectionReference<Map<String, dynamic>> get _votes => db.collection('verifications');

  static Future<({int yes, int no})> counts(String itemKey) async {
    final q = _votes.where('itemKey', isEqualTo: itemKey);
    final r = await Future.wait([q.where('vote', isEqualTo: 'yes').count().get(), q.where('vote', isEqualTo: 'no').count().get()]);
    return (yes: r[0].count ?? 0, no: r[1].count ?? 0);
  }

  static Future<String?> myVote(String itemKey, String uid) async {
    final s = await _votes.doc('${itemKey}__$uid').get();
    return s.exists ? s.data()!['vote'] as String? : null;
  }

  static Future<void> vote(String itemKey, String itemType, String uid, String? vote) {
    final ref = _votes.doc('${itemKey}__$uid');
    if (vote == null) return ref.delete();
    return ref.set({'itemKey': itemKey, 'itemType': itemType, 'uid': uid, 'vote': vote, 'createdAt': FieldValue.serverTimestamp()});
  }

  static Future<void> report({required String itemKey, required String itemType, required String itemName, required String kind, required String details}) {
    final scope = itemTypeScope[itemType];
    final d = details.trim();
    return db.collection('reports').add({
      'itemKey': itemKey,
      'itemType': itemType,
      'itemName': itemName,
      'kind': kind,
      'details': d.length > 1500 ? d.substring(0, 1500) : d,
      'uid': Auth.me!.uid,
      'displayName': Auth.name,
      'scope': ?scope,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'pageUrl': 'app',
    });
  }
}

/// "তথ্যটা কি এখনো ঠিক আছে?" + "ভুল জানান", for the bottom of any detail card.
class TrustFooter extends StatelessWidget {
  final String itemKey, itemType, itemName;
  const TrustFooter({super.key, required this.itemKey, required this.itemType, required this.itemName});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            VerifyBar(itemKey: itemKey, itemType: itemType),
            TextButton.icon(
              onPressed: () => showReportSheet(context, itemKey: itemKey, itemType: itemType, itemName: itemName),
              icon: Icon(Icons.flag_outlined, size: 18, color: C.mutedFg),
              label: Text(tx('ভুল জানান', 'Report a mistake'), style: TextStyle(color: C.mutedFg)),
            ),
          ],
        ),
      );
}

class VerifyBar extends StatefulWidget {
  final String itemKey, itemType;
  const VerifyBar({super.key, required this.itemKey, required this.itemType});
  @override
  State<VerifyBar> createState() => _VerifyBarState();
}

class _VerifyBarState extends State<VerifyBar> {
  ({int yes, int no})? counts;
  String? mine;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    Trust.counts(widget.itemKey).then((c) { if (mounted) setState(() => counts = c); }).catchError((_) { if (mounted) setState(() => counts = (yes: 0, no: 0)); });
    final u = Auth.me;
    if (u != null) Trust.myVote(widget.itemKey, u.uid).then((v) { if (mounted) setState(() => mine = v); }).catchError((_) {});
  }

  Future<void> _vote(String v) async {
    if (!requireLogin(context, tx('ভোট দিতে লগইন করুন', 'Log in to vote'))) return;
    final next = mine == v ? null : v;
    setState(() => busy = true);
    try {
      await Trust.vote(widget.itemKey, widget.itemType, Auth.me!.uid, next);
      var y = counts?.yes ?? 0, n = counts?.no ?? 0;
      if (mine == 'yes') y = (y - 1).clamp(0, 1 << 30);
      if (mine == 'no') n = (n - 1).clamp(0, 1 << 30);
      if (next == 'yes') y++;
      if (next == 'no') n++;
      setState(() { counts = (yes: y, no: n); mine = next; });
      if (next == 'no' && mounted) toast(context, tx('ধন্যবাদ! কী ভুল আছে তা “ভুল জানান” দিয়ে লিখলে আমরা দ্রুত ঠিক করবো।', 'Thanks! If you tell us what\'s wrong with “Report a mistake”, we\'ll fix it sooner.'));
    } catch (_) {
      if (mounted) toast(context, tx('ভোট দেওয়া যায়নি, আবার চেষ্টা করুন।', 'Couldn\'t vote, please try again.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget btn(String v, IconData icon, String label, int? n, Color on) {
      final sel = mine == v;
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          backgroundColor: sel ? on : null,
          foregroundColor: sel ? Colors.white : C.foreground,
          side: BorderSide(color: sel ? on : C.border),
        ),
        onPressed: busy ? null : () => _vote(v),
        icon: Icon(icon, size: 16),
        label: Text(n == null ? label : '$label · ${bn(n)}'),
      );
    }

    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 4, children: [
      Text(tx('তথ্যটা কি এখনো ঠিক আছে?', 'Is this still correct?'), style: TextStyle(fontSize: 13, color: C.mutedFg)),
      btn('yes', Icons.thumb_up_alt_outlined, tx('হ্যাঁ', 'Yes'), counts?.yes, C.primary),
      btn('no', Icons.thumb_down_alt_outlined, tx('না', 'No'), counts?.no, C.destructive),
    ]);
  }
}

const reportKinds = [
  ('wrong-info', 'ভুল তথ্য (ভাড়া/সময়/ঠিকানা)', 'Wrong info (fare/time/address)'),
  ('closed', 'বন্ধ হয়ে গেছে', 'Closed down'),
  ('duplicate', 'একই জিনিস দুইবার', 'Listed twice'),
  ('suggestion', 'নতুন তথ্য যোগ করতে চাই', 'I want to add new info'),
  ('gate', 'মেট্রো গেট / এক্সিটের তথ্য', 'Metro gate / exit info'),
  ('other', 'অন্য কিছু', 'Something else'),
];

Future<void> showReportSheet(BuildContext context, {required String itemKey, required String itemType, required String itemName, String kind = 'wrong-info', String? hint}) async {
  if (!requireLogin(context, tx('রিপোর্ট করতে লগইন করুন — এতে স্প্যাম কম থাকে।', 'Log in to report — it keeps spam down.'))) return;
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReportSheet(itemKey: itemKey, itemType: itemType, itemName: itemName, kind: kind, hint: hint),
  );
}

class _ReportSheet extends StatefulWidget {
  final String itemKey, itemType, itemName, kind;
  final String? hint;
  const _ReportSheet({required this.itemKey, required this.itemType, required this.itemName, required this.kind, this.hint});
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  late String kind = widget.kind;
  final ctl = TextEditingController();
  bool busy = false;

  Future<void> _send() async {
    if (ctl.text.trim().length < 5) { toast(context, tx('একটু বিস্তারিত লিখুন', 'Please add a little more detail')); return; }
    setState(() => busy = true);
    try {
      await Trust.report(itemKey: widget.itemKey, itemType: widget.itemType, itemName: widget.itemName, kind: kind, details: ctl.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(tx('ধন্যবাদ! আমাদের মডারেটররা দেখে আপডেট করবেন।', 'Thanks! Our moderators will check and update it.'))));
    } catch (_) {
      if (mounted) toast(context, tx('পাঠানো যায়নি, আবার চেষ্টা করুন।', 'Couldn\'t send, please try again.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${widget.itemName} ${tx('— তথ্য জানান', '— tell us')}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(tx('আপনার রিপোর্ট মডারেটররা যাচাই করে আপডেট করবেন। সঠিক তথ্য দিলে কন্ট্রিবিউটর পয়েন্ট পাবেন।', 'Moderators check your report and update the info. Correct info earns you contributor points.'), style: TextStyle(fontSize: 13, color: C.mutedFg)),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in reportKinds) ChoiceChip(label: Text(tx(k.$2, k.$3), style: const TextStyle(fontSize: 12.5)), selected: kind == k.$1, onSelected: (_) => setState(() => kind = k.$1)),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: ctl,
            maxLines: 4,
            maxLength: 1500,
            decoration: InputDecoration(
              hintText: widget.hint ?? (kind == 'gate' ? tx('যেমন: গেট A দিয়ে বের হলে বাম পাশে ... শপিং মল', 'e.g. Exit through gate A and the shopping mall is on your left ...') : tx('কী ভুল/কী নতুন? যেমন: ভাড়া এখন ৳৪০, দোকান সকাল ১০টায় খোলে', 'What\'s wrong or new? e.g. the fare is now ৳40, it opens at 10am')),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.primary, width: 1.5)),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: busy ? null : _send, child: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(tx('পাঠান', 'Send'))),
          ),
        ]),
      );
}
