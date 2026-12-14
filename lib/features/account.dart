// Login, leaderboard and "my contributions" — the same accounts, points and moderation queues as the website.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../community/auth.dart';
import '../community/ui.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class Avatar extends StatelessWidget {
  final String name, photo;
  final double r;
  const Avatar(this.name, this.photo, {super.key, this.r = 20});
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: r,
        backgroundColor: C.secondary,
        foregroundImage: photo.isEmpty ? null : NetworkImage(photo),
        child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: TextStyle(color: C.primary, fontWeight: FontWeight.w700, fontSize: r * 0.8)),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool signUp = false, busy = false;
  final name = TextEditingController(), email = TextEditingController(), pass = TextEditingController();

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    try {
      await f();
      if (mounted) {
        toast(context, tx('স্বাগতম, ${Auth.name}!', 'Welcome, ${Auth.name}!'));
        context.pop();
      }
    } catch (e) {
      if (mounted) toast(context, Auth.errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label, IconData icon) => InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.primary, width: 1.5)),
        );
    return PageScaffold(
      header: PageHeader(title: signUp ? tx('অ্যাকাউন্ট খুলুন', 'Create account') : tx('লগইন', 'Log in'), subtitle: tx('ওয়েবসাইটের একই অ্যাকাউন্ট — পয়েন্ট, রিভিউ, ট্রিপ সব এক জায়গায়', 'Same account as the website — points, reviews and trips in one place'), icon: Icons.login),
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: busy ? null : () => _run(Auth.signInWithGoogle),
          icon: const Icon(Icons.g_mobiledata, size: 30),
          label: Text(tx('Google দিয়ে চালিয়ে যান', 'Continue with Google')),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text(tx('অথবা ইমেইলে', 'or with email'), style: TextStyle(color: C.mutedFg, fontSize: 13))), const Expanded(child: Divider())]),
        ),
        if (signUp) ...[TextField(controller: name, decoration: deco(tx('নাম', 'Name'), Icons.person_outline)), const SizedBox(height: 10)],
        TextField(controller: email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], decoration: deco(tx('ইমেইল', 'Email'), Icons.mail_outline)),
        const SizedBox(height: 10),
        TextField(controller: pass, obscureText: true, autofillHints: const [AutofillHints.password], decoration: deco(tx('পাসওয়ার্ড', 'Password'), Icons.lock_outline)),
        const SizedBox(height: 14),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: busy
              ? null
              : () {
                  if (email.text.trim().isEmpty || pass.text.isEmpty || (signUp && name.text.trim().isEmpty)) {
                    toast(context, tx('সব ঘর পূরণ করুন', 'Please fill in every field'));
                    return;
                  }
                  _run(() => signUp ? Auth.signUpWithEmail(name.text, email.text, pass.text) : Auth.signInWithEmail(email.text, pass.text));
                },
          child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(signUp ? tx('অ্যাকাউন্ট খুলুন', 'Create account') : tx('লগইন', 'Log in')),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton(onPressed: () => setState(() => signUp = !signUp), child: Text(signUp ? tx('আগেই অ্যাকাউন্ট আছে? লগইন', 'Have an account? Log in') : tx('নতুন? অ্যাকাউন্ট খুলুন', 'New here? Create account'))),
          if (!signUp)
            TextButton(
              onPressed: () async {
                if (email.text.trim().isEmpty) { toast(context, tx('আগে ইমেইল লিখুন', 'Type your email first')); return; }
                try {
                  await Auth.resetPassword(email.text);
                  if (context.mounted) toast(context, tx('পাসওয়ার্ড রিসেটের লিংক ইমেইলে পাঠানো হয়েছে', 'A password reset link is on its way to your email'));
                } catch (e) {
                  if (context.mounted) toast(context, Auth.errorText(e));
                }
              },
              child: Text(tx('পাসওয়ার্ড ভুলে গেছেন?', 'Forgot password?')),
            ),
        ]),
        const SizedBox(height: 8),
        Text(tx('লগইন করলে আপনার নাম রিভিউ আর লিডারবোর্ডে দেখা যাবে। ইমেইল কেউ দেখতে পায় না।', 'When you log in, your name shows on reviews and the leaderboard. Nobody else can see your email.'), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
      ],
    );
  }
}

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key});

  static Future<({List<Map<String, dynamic>> top, int? myRank, int myPoints})> _load() async {
    final s = await db.collection('leaderboard').orderBy('totalPoints', descending: true).limit(50).get();
    final top = [for (final d in s.docs) {'uid': d.id, ...d.data()}];
    int? rank;
    var pts = 0;
    final me = Auth.me;
    if (me != null) {
      final mine = await db.doc('leaderboard/${me.uid}').get();
      if (mine.exists) {
        pts = (mine.data()!['totalPoints'] as num?)?.toInt() ?? 0;
        rank = ((await db.collection('leaderboard').where('totalPoints', isGreaterThan: pts).count().get()).count ?? 0) + 1;
      }
    }
    return (top: top, myRank: rank, myPoints: pts);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: FutureBuilder(
          future: _load(),
          builder: (context, s) => CustomScrollView(slivers: [
            SliverToBoxAdapter(child: PageHeader(title: tx('লিডারবোর্ড', 'Leaderboard'), subtitle: tx('যাঁরা পথিককে নির্ভুল রাখছেন', 'The people keeping Pathik accurate'), icon: Icons.emoji_events_outlined)),
            if (s.hasError) SliverToBoxAdapter(child: Empty(tx('লোড হয়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', 'Couldn\'t load. Check your internet and try again.')))
            else if (!s.hasData) const SliverToBoxAdapter(child: Loading())
            else ...[
              if (s.data!.myRank != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: AppCard(child: Row(children: [
                      Icon(Icons.person_pin, color: C.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(tx('আপনার অবস্থান', 'Your position'), style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text('#${bn(s.data!.myRank!)} · ${bn(s.data!.myPoints)} ${tx('পয়েন্ট', 'pts')}', style: TextStyle(color: C.primary, fontWeight: FontWeight.w700)),
                    ])),
                  ),
                ),
              if (s.data!.top.isEmpty) SliverToBoxAdapter(child: Empty(tx('এখনো কেউ পয়েন্ট পায়নি। ভুল জানিয়ে প্রথম হোন!', 'Nobody has points yet. Report a mistake and be the first!'))),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.separated(
                  itemCount: s.data!.top.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final e = s.data!.top[i];
                    final me = e['uid'] == Auth.me?.uid;
                    final medal = i < 3 ? ['🥇', '🥈', '🥉'][i] : bn(i + 1);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(color: me ? C.secondary : C.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
                      child: Row(children: [
                        SizedBox(width: 30, child: Text(medal, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                        Avatar('${e['displayName'] ?? ''}', '${e['photoURL'] ?? ''}', r: 18),
                        const SizedBox(width: 10),
                        Expanded(child: Text('${e['displayName'] ?? 'Anonymous'}', style: const TextStyle(fontWeight: FontWeight.w600))),
                        Text('${bn((e['totalPoints'] as num?)?.toInt() ?? 0)} ${tx('পয়েন্ট', 'pts')}', style: TextStyle(color: C.primary, fontWeight: FontWeight.w700)),
                      ]),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), child: Text(tx('মডারেটর আপনার রিপোর্ট বা সাজেশন অনুমোদন করলে পয়েন্ট যোগ হয়।', 'You get points when a moderator approves your report or suggestion.'), style: TextStyle(fontSize: 12.5, color: C.mutedFg)))),
            ],
          ]),
        ),
      );
}

class MyContributionsPage extends StatelessWidget {
  const MyContributionsPage({super.key});

  static Future<List<Map<String, dynamic>>> _load() async {
    final uid = Auth.me!.uid;
    final r = await Future.wait([
      db.collection('reports').where('uid', isEqualTo: uid).limit(100).get(),
      db.collection('suggestions').where('uid', isEqualTo: uid).limit(100).get(),
    ]);
    final all = [
      for (final d in r[0].docs) {'type': 'report', ...d.data()},
      for (final d in r[1].docs) {'type': 'suggestion', ...d.data()},
    ];
    DateTime at(Map m) => (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
    all.sort((a, b) => at(b).compareTo(at(a)));
    return all;
  }

  @override
  Widget build(BuildContext context) {
    if (Auth.me == null) return PageScaffold(header: PageHeader(title: tx('আমার অবদান', 'My contributions'), icon: Icons.volunteer_activism_outlined), children: [Empty(tx('দেখতে লগইন করুন', 'Log in to see them'))]);
    return Scaffold(
      body: FutureBuilder(
        future: _load(),
        builder: (context, s) => CustomScrollView(slivers: [
          SliverToBoxAdapter(child: PageHeader(title: tx('আমার অবদান', 'My contributions'), subtitle: tx('আপনার পাঠানো রিপোর্ট আর সাজেশনের অবস্থা', 'Status of the reports and suggestions you sent'), icon: Icons.volunteer_activism_outlined)),
          if (s.hasError) SliverToBoxAdapter(child: Empty(tx('লোড হয়নি।', 'Couldn\'t load.')))
          else if (!s.hasData) const SliverToBoxAdapter(child: Loading())
          else if (s.data!.isEmpty) SliverToBoxAdapter(child: Empty(tx('এখনো কিছু পাঠাননি। কোনো তথ্য ভুল দেখলে “ভুল জানান” চাপুন।', 'Nothing sent yet. When you see something wrong, tap “Report a mistake”.')))
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.separated(
                itemCount: s.data!.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final m = s.data![i];
                  final status = '${m['status'] ?? ''}';
                  final (label, bg, fg) = switch (status) {
                    'open' || 'pending' => (tx('অপেক্ষায়', 'Waiting'), C.warnBg, C.warnFg),
                    'approved' || 'resolved' || 'fixed' => (tx('অনুমোদিত', 'Approved'), C.secondary, C.primary),
                    'rejected' || 'dismissed' => (tx('বাতিল', 'Not accepted'), C.muted, C.mutedFg),
                    _ => (status, C.muted, C.mutedFg),
                  };
                  final at = (m['createdAt'] as Timestamp?)?.toDate();
                  return AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(m['type'] == 'report' ? Icons.flag_outlined : Icons.edit_note, size: 18, color: C.mutedFg),
                        const SizedBox(width: 6),
                        Expanded(child: Text('${m['itemName'] ?? m['itemKey'] ?? m['itemId'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600))),
                        Pill(label, bg: bg, fg: fg),
                      ]),
                      if ((m['details'] ?? m['note']) != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${m['details'] ?? m['note']}', style: const TextStyle(fontSize: 13.5))),
                      if (at != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(shortDate(at), style: TextStyle(fontSize: 12, color: C.mutedFg))),
                    ]),
                  );
                },
              ),
            ),
        ]),
      ),
    );
  }
}
