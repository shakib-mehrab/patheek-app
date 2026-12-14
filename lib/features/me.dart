import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../community/auth.dart';
import '../community/trust.dart';
import '../core/appearance.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../update/updater.dart';
import '../widgets/common.dart';
import 'account.dart';

class LangToggle extends StatelessWidget {
  const LangToggle({super.key});
  @override
  Widget build(BuildContext context) => SegmentedButton<Lang>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        segments: const [ButtonSegment(value: Lang.bn, label: Text('বাং')), ButtonSegment(value: Lang.en, label: Text('EN'))],
        selected: {I18n.lang.value},
        onSelectionChanged: (s) => I18n.set(s.first),
      );
}

class MePage extends StatelessWidget {
  const MePage({super.key});
  @override
  Widget build(BuildContext context) => PageScaffold(
        header: PageHeader(title: tx('আমি', 'Me'), subtitle: tx('অ্যাকাউন্ট, ট্রিপ, ভাষা ও আপডেট', 'Account, trips, language and updates'), icon: Icons.person, back: false),
        children: [
          const _AccountCard(),
          const SizedBox(height: 10),
          AppCard(
            child: Row(children: [
              Icon(Icons.translate, color: C.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(tx('ভাষা', 'Language'), style: const TextStyle(fontWeight: FontWeight.w600))),
              const LangToggle(),
            ]),
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Row(children: [
              Icon(Icons.dark_mode_outlined, color: C.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(tx('থিম', 'Theme'), style: const TextStyle(fontWeight: FontWeight.w600))),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                segments: [
                  ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined, size: 18), tooltip: tx('আলো', 'Light')),
                  ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.brightness_auto_outlined, size: 18), tooltip: tx('ফোনের মতো', 'Like the phone')),
                  ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined, size: 18), tooltip: tx('অন্ধকার', 'Dark')),
                ],
                selected: {Appearance.mode.value},
                onSelectionChanged: (s) => Appearance.set(s.first),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.system_update, color: C.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: FutureBuilder(
                    future: PackageInfo.fromPlatform(),
                    builder: (c, s) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tx('অ্যাপ আপডেট', 'App updates'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${tx('ভার্সন', 'Version')} ${s.data?.version ?? '…'} (${s.data == null ? '' : Updater.buildOf(s.data!.buildNumber)})', style: TextStyle(fontSize: 13, color: C.mutedFg)),
                    ]),
                  ),
                ),
                FilledButton.tonal(onPressed: () => Updater.checkManually(context), child: Text(tx('চেক করুন', 'Check'))),
              ]),
              const SizedBox(height: 6),
              Text(tx('নতুন ভার্সন GitHub-এ এলে অ্যাপ নিজেই জানাবে আর এক চাপে ইনস্টল করবে।', 'When a new version lands on GitHub, the app tells you and installs it in one tap.'), style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
            ]),
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(leading: const Icon(Icons.info_outline), title: Text(tx('আমাদের কথা', 'About us')), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/about')),
              const Divider(),
              ListTile(leading: const Icon(Icons.storage_outlined), title: Text(tx('ডেটার উৎস ও লাইসেন্স', 'Data sources & licences')), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/sources')),
              const Divider(),
              ListTile(leading: const Icon(Icons.lock_outline), title: Text(tx('প্রাইভেসি নীতি', 'Privacy policy')), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/privacy')),
              const Divider(),
              ListTile(leading: const Icon(Icons.public), title: Text(tx('ওয়েবসাইট', 'Website')), trailing: const Icon(Icons.open_in_new, size: 18), onTap: () => openUrl('https://pathik-db6ee.web.app')),
            ]),
          ),
        ],
      );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Auth.user, Auth.profile]),
        builder: (context, _) {
          final u = Auth.me;
          if (u == null) {
            return AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tx('পথিক কমিউনিটিতে যোগ দিন', 'Join the Pathik community'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(tx('ভুল তথ্য জানান, রিভিউ লিখুন, ট্রিপ প্ল্যান করুন — পয়েন্ট জিতুন। ওয়েবসাইটের একই অ্যাকাউন্ট।', 'Report mistakes, write reviews, plan trips and earn points. Same account as the website.'), style: TextStyle(fontSize: 13, color: C.mutedFg)),
                const SizedBox(height: 10),
                FilledButton.icon(onPressed: () => context.push('/login'), icon: const Icon(Icons.login), label: Text(tx('লগইন / অ্যাকাউন্ট খুলুন', 'Log in / sign up'))),
              ]),
            );
          }
          final p = Auth.profile.value;
          final staff = p?.role == 'admin';
          return AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Avatar(Auth.name, p?.photoURL.isNotEmpty == true ? p!.photoURL : (u.photoURL ?? ''), r: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(Auth.name, style: Theme.of(context).textTheme.titleMedium),
                      Text(u.email ?? '', style: TextStyle(fontSize: 12.5, color: C.mutedFg)),
                      if (staff) Padding(padding: const EdgeInsets.only(top: 2), child: Pill(tx('অ্যাডমিন', 'Admin'), bg: C.secondary, fg: C.primary)),
                    ]),
                  ),
                  Column(children: [
                    Text(bn(p?.points ?? 0), style: TextStyle(fontFamily: display, fontSize: 26, fontWeight: FontWeight.w700, color: C.primary, height: 1)),
                    Text(tx('পয়েন্ট', 'points'), style: TextStyle(fontSize: 12, color: C.mutedFg)),
                  ]),
                ]),
              ),
              const Divider(),
              ListTile(leading: const Icon(Icons.luggage_outlined), title: Text(tx('আমার ট্রিপ', 'My trips')), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/trips')),
              const Divider(),
              ListTile(leading: const Icon(Icons.volunteer_activism_outlined), title: Text(tx('আমার অবদান', 'My contributions')), subtitle: Text(tx('অনুমোদিত: ${bn(p?.stats['approvedSubmissions'] ?? 0)}', 'Approved: ${p?.stats['approvedSubmissions'] ?? 0}')), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/contributions')),
              const Divider(),
              ListTile(leading: const Icon(Icons.emoji_events_outlined), title: Text(tx('লিডারবোর্ড', 'Leaderboard')), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/leaderboard')),
              const Divider(),
              ListTile(leading: Icon(Icons.logout, color: C.destructive), title: Text(tx('লগআউট', 'Log out'), style: TextStyle(color: C.destructive)), onTap: () => Auth.signOut()),
              const Divider(),
              ListTile(
                dense: true,
                leading: Icon(Icons.person_remove_outlined, color: C.mutedFg),
                title: Text(tx('অ্যাকাউন্ট মুছতে অনুরোধ', 'Request account deletion'), style: TextStyle(color: C.mutedFg)),
                onTap: () => showReportSheet(context, itemKey: itemKeyOf('account', u.uid), itemType: 'account', itemName: tx('অ্যাকাউন্ট মুছুন', 'Delete account'), kind: 'other',
                    hint: tx('“আমার অ্যাকাউন্ট আর সব তথ্য মুছে দিন” — চাইলে কারণ লিখুন', '“Please delete my account and all my data” — add a reason if you like')),
              ),
            ]),
          );
        },
      );
}
