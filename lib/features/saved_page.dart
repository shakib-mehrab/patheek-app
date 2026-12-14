import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/saved.dart';
import '../widgets/common.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<SavedItem>>(
        valueListenable: Saved.items,
        builder: (c, items, _) => PageScaffold(
          header: PageHeader(title: tx('সেভড', 'Saved'), subtitle: tx('এই ফোনেই রাখা — লগইন লাগে না', 'Kept on this phone — no login needed'), icon: Icons.bookmark, back: false),
          children: [
            if (items.isEmpty) Empty(tx('এখনো কিছু সেভ করেননি। বাস রুট, ট্রেন, জায়গা বা রেস্টুরেন্টে 🔖 চাপুন।', 'Nothing saved yet. Tap 🔖 on a bus route, train, place or restaurant.')),
            for (final it in items)
              Dismissible(
                key: ValueKey(it.key),
                onDismissed: (_) => Saved.toggle(it),
                background: Container(color: C.destructive, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_icon(it.key), color: C.primary),
                  title: Text(it.title),
                  subtitle: it.subtitle.isEmpty ? null : Text(it.subtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => it.route.startsWith('http') ? openUrl(it.route) : context.push(it.route),
                ),
              ),
          ],
        ),
      );

  IconData _icon(String key) => switch (key.split(':').first) {
        'bus-trip' || 'bus' => Icons.directions_bus,
        'train' => Icons.train,
        'place' => Icons.landscape,
        'food' => Icons.restaurant,
        'stay' => Icons.apartment,
        'market' => Icons.shopping_bag,
        _ => Icons.bookmark,
      };
}
