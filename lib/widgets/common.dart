import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/models.dart';

Future<void> openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

enum Tone { transport, travel, food, hotels, plain }

Color toneColor(Tone t) => switch (t) {
      Tone.transport => C.transport,
      Tone.travel => C.primary,
      Tone.food => C.food,
      Tone.hotels => C.hotels,
      Tone.plain => C.primary,
    };

/// Coloured page header like the web app PageHeader.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Tone tone;
  final bool back;
  final List<Widget> actions;
  const PageHeader({super.key, required this.title, this.subtitle, required this.icon, this.tone = Tone.plain, this.back = true, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final c = toneColor(tone);
    final canPop = back && Navigator.of(context).canPop();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(canPop ? 4 : 16, MediaQuery.paddingOf(context).top + 8, 12, 20),
      decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (canPop) IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, color: Colors.white)),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: canPop ? 6 : 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Flexible(child: Text(title, style: const TextStyle(fontFamily: display, fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white, height: 1.2))),
              ]),
              if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle!, style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14))),
            ]),
          ),
        ),
        ...actions,
      ]),
    );
  }
}

/// Scaffold with a PageHeader and scrollable body.
class PageScaffold extends StatelessWidget {
  final PageHeader header;
  final List<Widget> children;
  final EdgeInsets padding;
  const PageScaffold({super.key, required this.header, required this.children, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: header),
          SliverPadding(padding: padding, sliver: SliverList.list(children: children)),
        ]),
      );
}

class SearchBox extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;
  const SearchBox({super.key, required this.hint, required this.onChanged, this.controller, this.onSubmitted});
  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(hintText: hint, prefixIcon: Icon(Icons.search, color: C.mutedFg)),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color? _bg, _fg;
  final IconData? icon;
  const Pill(this.text, {super.key, this._bg, this._fg, this.icon});
  Color get bg => _bg ?? C.muted;
  Color get fg => _fg ?? C.foreground;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 3)],
          Text(text, style: TextStyle(fontSize: 11.5, color: fg, fontWeight: FontWeight.w500)),
        ]),
      );
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color, this.borderColor});
  @override
  Widget build(BuildContext context) => Material(
        color: color ?? C.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: borderColor ?? C.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
}

class Empty extends StatelessWidget {
  final String text;
  const Empty(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: C.mutedFg))));
}

class ErrorNote extends StatelessWidget {
  final Object error;
  const ErrorNote(this.error, {super.key});
  @override
  Widget build(BuildContext context) => Empty(tx('তথ্য লোড করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', 'Couldn\'t load the data. Check your connection and try again.'));
}

/// FutureBuilder with standard loading / error states.
class Async<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  const Async({super.key, required this.future, required this.builder});
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (c, s) => s.hasError ? ErrorNote(s.error!) : !s.hasData ? const Loading() : builder(c, s.data as T),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Row(children: [Expanded(child: Text(text, style: Theme.of(context).textTheme.titleLarge)), ?trailing]),
      );
}

/// Source + checked date footer — Pathik's trust layer, read-only in the app for now.
class SourcesFooter extends StatelessWidget {
  final List<Source> sources;
  final String? checkedAt;
  const SourcesFooter(this.sources, {super.key, this.checkedAt});
  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(tx('উৎস:', 'Source:'), style: TextStyle(fontSize: 12, color: C.mutedFg)),
        for (final s in sources)
          InkWell(onTap: s.url.isEmpty ? null : () => openUrl(s.url), child: Text(s.name, style: TextStyle(fontSize: 12, color: C.primary, decoration: TextDecoration.underline))),
        if (checkedAt != null && checkedAt!.isNotEmpty) Text('· ${tx('যাচাই', 'checked')} ${bn(checkedAt!)}', style: TextStyle(fontSize: 12, color: C.mutedFg)),
      ]),
    );
  }
}

class MapButtons extends StatelessWidget {
  final double lat, lon;
  const MapButtons(this.lat, this.lon, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: [
        OutlinedButton.icon(onPressed: () => openUrl(mapsUrl(lat, lon)), icon: const Icon(Icons.map_outlined, size: 16), label: Text(tx('ম্যাপ', 'Map'))),
        OutlinedButton.icon(onPressed: () => openUrl(directionsUrl(lat, lon)), icon: const Icon(Icons.directions, size: 16), label: Text(tx('কীভাবে যাবো', 'Directions'))),
      ]);
}

class NetImage extends StatelessWidget {
  final String url;
  final double? height, width;
  final BorderRadius radius;
  const NetImage(this.url, {super.key, this.height, this.width, this.radius = const BorderRadius.all(Radius.circular(16))});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: radius,
        child: Image.network(url, height: height, width: width, fit: BoxFit.cover, headers: kIsWeb ? null : const {'User-Agent': 'PathikApp/1.0 (https://pathik-db6ee.web.app)'}, webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (_, _, _) => Container(height: height, width: width, color: C.muted, child: Icon(Icons.image_not_supported_outlined, color: C.mutedFg)),
            loadingBuilder: (c, w, p) => p == null ? w : Container(height: height, width: width, color: C.muted)),
      );
}

/// "© OpenStreetMap contributors" credit in the map corner (required by the OSM tile licence).
class OsmCredit extends StatelessWidget {
  const OsmCredit({super.key});
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.bottomRight,
        child: GestureDetector(
          onTap: () => openUrl('https://www.openstreetmap.org/copyright'),
          child: Container(color: Colors.white.withValues(alpha: 0.85), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), child: const Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 10.5))),
        ),
      );
}

/// Map tiles. OpenStreetMap's free servers by default (fine for a small app); for many users build with
/// --dart-define=TILE_URL=https://…/{z}/{x}/{y}.png (MapTiler, Stadia, …). Dimmed in dark mode.
const tileUrl = String.fromEnvironment('TILE_URL', defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');

class AppTiles extends StatelessWidget {
  const AppTiles({super.key});
  @override
  Widget build(BuildContext context) {
    final layer = TileLayer(urlTemplate: tileUrl, userAgentPackageName: 'com.shakibmehrab.patheek');
    if (Theme.of(context).brightness != Brightness.dark) return layer;
    return ColorFiltered(
      // invert + hue-rotate keeps roads readable at night without a separate dark tile set
      colorFilter: const ColorFilter.matrix([-0.75, 0, 0, 0, 205, 0, -0.75, 0, 0, 205, 0, 0, -0.75, 0, 205, 0, 0, 0, 1, 0]),
      child: layer,
    );
  }
}
