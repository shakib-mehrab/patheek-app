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
          if (url != null) TextSpan(text: ' ↗', style: TextStyle(color: C.primary)),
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

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) => PageScaffold(
        header: PageHeader(title: tx('প্রাইভেসি নীতি', 'Privacy policy'), subtitle: tx('সর্বশেষ হালনাগাদ: ১৪ ডিসেম্বর ২০২৬', 'Last updated: 14 December 2026'), icon: Icons.lock_outline),
        children: [
          _p(tx('পথিক অ্যাপ আর ওয়েবসাইট একই অ্যাকাউন্ট ও ডেটাবেস (Firebase) ব্যবহার করে। এই নীতি দুটোর জন্যই।', 'The Pathik app and website share one account system and database (Firebase). This policy covers both.')),
          _h(tx('কী তথ্য রাখি', 'What we keep')),
          _p('• ${tx('লগইন করলে: নাম, ইমেইল, প্রোফাইল ছবি (Google/ইমেইল লগইন, Firebase Authentication)। ইমেইল শুধু আপনি ও অ্যাডমিন দেখতে পারেন; কখনো পাবলিক করা হয় না।', 'If you log in: name, email and profile photo (Google/email login via Firebase Authentication). Only you and admins can see your email; it is never made public.')}'),
          _p('• ${tx('আপনার জমা দেওয়া রিভিউ, ভোট, রিপোর্ট ও গাইড — প্রকাশিত হলে আপনার ডিসপ্লে নাম সহ দেখা যাবে।', 'Reviews, votes, reports and guides you submit — once published they show with your display name.')}'),
          _p('• ${tx('ট্রিপ প্ল্যানারের তথ্য প্রাইভেট; “লিংক দিয়ে দেখা যাবে” চালু করলে শুধু লিংক যার কাছে আছে সে দেখতে পারবে।', 'Trip planner data is private; if you turn on link sharing, only people with the link can view it.')}'),
          _h(tx('ফোনেই থাকে', 'Stays on your phone')),
          _p('• ${tx('“কাছে”/“আমার কাছের স্টপেজ” ফিচারে লোকেশন শুধু ফোনে হিসাব হয়, কোথাও পাঠানো হয় না।', '“Near me” and “stops near me” work out distances on your phone; your location is never sent anywhere.')}'),
          _p('• ${tx('সেভ করা জিনিস, সাম্প্রতিক বাস খোঁজা, ভাষা আর থিম ফোনেই থাকে।', 'Saved items, recent bus searches, language and theme stay on your phone.')}'),
          _h(tx('অ্যাপ যেসব সার্ভারে যোগাযোগ করে', 'Servers the app talks to')),
          _p('• ${tx('pathik-db6ee.web.app — দিনে একবার নতুন ডেটা আনতে।', 'pathik-db6ee.web.app — to fetch fresh data once a day.')}'),
          _p('• ${tx('Firebase (Google) — লগইন, রিভিউ, ভোট, রিপোর্ট, ট্রিপ।', 'Firebase (Google) — login, reviews, votes, reports and trips.')}'),
          _p('• ${tx('GitHub — নতুন ভার্সন আছে কি না দেখতে আর আপডেট নামাতে। কোনো ব্যক্তিগত তথ্য পাঠানো হয় না।', 'GitHub — to check for and download new versions. No personal data is sent.')}'),
          _p('• ${tx('OpenStreetMap — ম্যাপের টাইল দেখাতে। তারা আপনার IP ঠিকানা আর কোন এলাকার ম্যাপ দেখছেন তা দেখতে পায়।', 'OpenStreetMap — to show map tiles. They can see your IP address and which map area you look at.')}'),
          _p('• ${tx('Wikimedia Commons — জায়গার ছবি দেখাতে।', 'Wikimedia Commons — to show place photos.')}'),
          _h(tx('যা করি না', 'What we don\'t do')),
          _p('• ${tx('তথ্য বিক্রি করি না, বিজ্ঞাপনদাতার সাথে শেয়ার করি না, অ্যাপে কোনো বিজ্ঞাপন বা ট্র্যাকার নেই।', 'We don\'t sell data or share it with advertisers, and the app has no ads or trackers.')}'),
          _h(tx('মুছে ফেলা', 'Deleting')),
          _p(tx('অ্যাকাউন্ট ও তথ্য মুছতে “আমি” পাতায় “অ্যাকাউন্ট মুছতে অনুরোধ” চাপুন; ৩০ দিনের মধ্যে মুছে ফেলা হবে।', 'To delete your account and data, tap “Request account deletion” on the Me page; it will be deleted within 30 days.')),
          _h(tx('ব্যবহারের শর্ত', 'Terms of use')),
          _p('• ${tx('ভাড়া, সময়সূচি ও অন্যান্য তথ্য বদলাতে পারে। যাত্রার আগে অফিসিয়াল উৎসে মিলিয়ে নিন।', 'Fares, schedules and other details can change. Check official sources before you travel.')}'),
          _p('• ${tx('ভুয়া রিভিউ, স্প্যাম, পয়েন্ট জালিয়াতি বা আপত্তিকর কনটেন্ট পেলে অ্যাকাউন্ট বন্ধ ও পয়েন্ট বাতিল হবে।', 'Fake reviews, spam, points fraud or offensive content will get an account closed and its points removed.')}'),
        ],
      );
}
