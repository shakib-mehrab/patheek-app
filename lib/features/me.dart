import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../update/updater.dart';
import '../widgets/common.dart';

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
        header: PageHeader(title: tx('আমি', 'Me'), subtitle: tx('ভাষা, আপডেট ও অ্যাপের তথ্য', 'Language, updates and app info'), icon: Icons.person, back: false),
        children: [
          AppCard(
            child: Row(children: [
              const Icon(Icons.translate, color: C.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(tx('ভাষা', 'Language'), style: const TextStyle(fontWeight: FontWeight.w600))),
              const LangToggle(),
            ]),
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.system_update, color: C.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: FutureBuilder(
                    future: PackageInfo.fromPlatform(),
                    builder: (c, s) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tx('অ্যাপ আপডেট', 'App updates'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${tx('ভার্সন', 'Version')} ${s.data?.version ?? '…'} (${s.data?.buildNumber ?? ''})', style: const TextStyle(fontSize: 13, color: C.mutedFg)),
                    ]),
                  ),
                ),
                FilledButton.tonal(onPressed: () => Updater.checkManually(context), child: Text(tx('চেক করুন', 'Check'))),
              ]),
              const SizedBox(height: 6),
              Text(tx('নতুন ভার্সন GitHub-এ এলে অ্যাপ নিজেই জানাবে আর এক চাপে ইনস্টল করবে।', 'When a new version lands on GitHub, the app tells you and installs it in one tap.'), style: const TextStyle(fontSize: 12.5, color: C.mutedFg)),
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
              ListTile(leading: const Icon(Icons.public), title: Text(tx('ওয়েবসাইট (লগইন, রিভিউ, ট্রিপ প্ল্যানার)', 'Website (login, reviews, trip planner)')), trailing: const Icon(Icons.open_in_new, size: 18), onTap: () => openUrl('https://pathik-db6ee.web.app')),
            ]),
          ),
          const SizedBox(height: 10),
          Text(tx('লগইন, রিভিউ, ভোট ও ট্রিপ প্ল্যানার শিগগিরই অ্যাপে আসছে। আপাতত ওয়েবসাইটে ব্যবহার করুন।', 'Login, reviews, votes and the trip planner are coming to the app soon. For now, use them on the website.'), style: const TextStyle(fontSize: 12.5, color: C.mutedFg)),
        ],
      );
}
