import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

Widget _p(String t) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t, style: const TextStyle(fontSize: 15, height: 1.6)));
Widget _h(String t) => Padding(padding: const EdgeInsets.only(top: 8, bottom: 6), child: Text(t, style: const TextStyle(fontFamily: display, fontSize: 19, fontWeight: FontWeight.w600)));
Widget _li(String bold, String rest, [String? url]) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: url == null ? null : () => openUrl(url),
        child: Text.rich(TextSpan(children: [
          const TextSpan(text: '• '),
          TextSpan(text: bold, style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: ' — $rest'),
          if (url != null) const TextSpan(text: ' ↗', style: TextStyle(color: C.primary)),
        ]), style: const TextStyle(fontSize: 14.5, height: 1.55)),
      ),
    );

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) => PageScaffold(
        header: PageHeader(title: tx('আমাদের কথা', 'About us'), subtitle: tx('পথিক কেন, কীভাবে', 'Why Pathik, and how'), icon: Icons.info_outline),
        children: [
          _p(tx('পথিক বাংলাদেশে চলাফেরার জন্য একটি কমিউনিটি-চালিত গাইড। লক্ষ্য একটাই — যে তথ্য দেখাবো তা সঠিক, উৎসসহ এবং হালনাগাদ।', 'Pathik is a community-run guide to getting around Bangladesh. One goal — what we show is correct, sourced and up to date.')),
          _h(tx('আমাদের নীতি', 'Our principles')),
          _p('• ${tx('প্রতিটি তথ্যের পাশে উৎস ও শেষ যাচাইয়ের তারিখ থাকবে।', 'Every fact shows its source and when it was last checked.')}\n• ${tx('যাচাই না হওয়া বা আনুমানিক তথ্য সেই লেবেলসহ দেখানো হবে, কখনো সত্য বলে চালানো হবে না।', 'Unverified or estimated info is labelled as such and never passed off as fact.')}\n• ${tx('ভাড়া/সময়ের মতো দ্রুত বদলানো তথ্যে আমরা অফিসিয়াল উৎসের লিংক দিই।', 'For things that change fast, like fares and times, we link to the official source.')}'),
          _h(tx('এই অ্যাপ', 'This app')),
          _p(tx('পথিক অ্যাপটি Flutter দিয়ে বানানো, ওয়েবসাইটের একই ডেটা ব্যবহার করে আর অফলাইনেও চলে। নতুন ভার্সন GitHub থেকে অ্যাপের ভেতরেই আপডেট হয়।', 'The Pathik app is built with Flutter, uses the same data as the website and works offline. New versions update inside the app, straight from GitHub.')),
        ],
      );
}

class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});
  @override
  Widget build(BuildContext context) => PageScaffold(
        header: PageHeader(title: tx('ডেটার উৎস ও লাইসেন্স', 'Data sources & licences'), subtitle: tx('কোন তথ্য কোথা থেকে', 'Where each piece of info comes from'), icon: Icons.storage),
        children: [
          _li(tx('ঢাকার লোকাল বাস', 'Dhaka local buses'), tx('বাস ও স্টপেজের তালিকা পথিক টিমের সংগ্রহ (কমিউনিটি, যাচাই চলছে)। স্টপেজের অবস্থান OpenStreetMap Nominatim থেকে (ODbL)। ভাড়া বিআরটিএর ঢাকা মহানগর হার (৳২.৭০/কিমি, সর্বনিম্ন ৳১০) দিয়ে আনুমানিক হিসাব।', 'Bus and stop lists collected by the Pathik team (community, being verified). Stop locations from OpenStreetMap Nominatim (ODbL). Fares estimated with BRTA\'s Dhaka metro rate (৳2.70/km, minimum ৳10).'), 'https://brta.gov.bd/pages/static-pages/6922de89933eb65569e1b600'),
          _li(tx('আন্তঃনগর ট্রেন', 'Intercity trains'), tx('বাংলাদেশ রেলওয়ে, টাইম টেবিল নং ৫৪। কিছু শ্রেণি ও ছবি Wikipedia/Wikimedia Commons থেকে।', 'Bangladesh Railway, Time Table No. 54. Some classes and photos from Wikipedia/Wikimedia Commons.'), 'https://railway.gov.bd/pages/static-pages/691997d5933eb65569ddf8e2'),
          _li(tx('মেট্রো রেলের ভাড়া ও সময়সূচি', 'Metro rail fares and timetable'), tx('DTCA-অনুমোদিত ভাড়া তালিকা ও DMTCL সময়সূচি। যেসব জোড়া স্টেশনের ভাড়া সরাসরি পাওয়া যায়নি, সেগুলো “আনুমানিক”।', 'DTCA-approved fare chart and DMTCL timetable. Station pairs without a published fare are labelled “estimated”.'), 'https://dmtcl.gov.bd/'),
          _li(tx('দর্শনীয় স্থান', 'Places to visit'), tx('Wikidata (CC0) ও Wikipedia সারাংশ (CC BY-SA 4.0)। ছবি Wikimedia Commons থেকে; লেখক ও লাইসেন্স ছবির পাতায়।', 'Wikidata (CC0) and Wikipedia summaries (CC BY-SA 4.0). Photos from Wikimedia Commons; author and licence on each file page.'), 'https://www.wikidata.org/'),
          _li(tx('রেস্টুরেন্ট, থাকা, বাজার, বাস টার্মিনাল, ম্যাপ', 'Restaurants, stays, markets, bus terminals, maps'), tx('© OpenStreetMap contributors, ODbL 1.0।', '© OpenStreetMap contributors, ODbL 1.0.'), 'https://www.openstreetmap.org/copyright'),
          _li(tx('জিআই পণ্য', 'GI products'), tx('DPDT-এর নিবন্ধন, বাংলা Wikipedia-র তালিকা অনুযায়ী (CC BY-SA 4.0)।', 'DPDT registrations, as listed on Bangla Wikipedia (CC BY-SA 4.0).'), 'http://www.dpdt.gov.bd/'),
          _li(tx('ভ্রমণ গাইডের লিংক', 'Travel guide links'), tx('Unseen Bangladesh (শুধু লিংক; বিষয়বস্তু তাদের)।', 'Unseen Bangladesh (links only; the content is theirs).'), 'https://unseenbangladesh.com'),
        ],
      );
}
