import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/common.dart';
import 'local_bus.dart' show busRouter;

enum Layer { metro, bus, places }

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final layers = {Layer.metro, Layer.bus, Layer.places};
  final _ctl = MapController();
  late final _f = Future.wait([Repo.metro(), busRouter(), Repo.places()]);
  (String, String, VoidCallback)? picked;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Async<List<Object>>(
          future: _f,
          builder: (c, d) {
            final m = d[0] as MetroData;
            final r = (d[1] as dynamic);
            final places = d[2] as List<Place>;
            final ops = m.stations.where((s) => s.operational).toList();
            Marker dot(LatLng p, Color color, double size, VoidCallback onTap, {IconData? icon}) => Marker(
                  point: p,
                  width: size,
                  height: size,
                  child: GestureDetector(
                    onTap: onTap,
                    child: Container(
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                      child: icon == null ? null : Icon(icon, size: size * 0.6, color: Colors.white),
                    ),
                  ),
                );
            return Stack(children: [
              FlutterMap(
                mapController: _ctl,
                options: MapOptions(initialCenter: const LatLng(23.78, 90.40), initialZoom: 12, onTap: (_, _) => setState(() => picked = null)),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.shakibmehrab.patheek'),
                  if (layers.contains(Layer.metro)) PolylineLayer(polylines: [Polyline(points: [for (final s in ops) LatLng(s.lat, s.lon)], strokeWidth: 5, color: C.transport)]),
                  MarkerLayer(markers: [
                    if (layers.contains(Layer.places))
                      for (final p in places) dot(LatLng(p.lat, p.lon), C.primary, 14, () => setState(() => picked = (p.name, p.categoryName, () => context.push('/place/${p.id}')))),
                    if (layers.contains(Layer.bus))
                      for (final BusStop s in r.data.stops) dot(LatLng(s.lat, s.lon), C.warn, 12, () => setState(() => picked = (s.name, tx('বাস স্টপেজ — এখান থেকে রুট খুঁজুন', 'Bus stop — find a route from here'), () => context.push('/local-bus?from=${s.id}')))),
                    if (layers.contains(Layer.metro))
                      for (final s in m.stations) dot(LatLng(s.lat, s.lon), s.operational ? C.transport : C.mutedFg, 20, () => setState(() => picked = (s.name, tx('মেট্রো স্টেশন', 'Metro station'), () => context.push('/metro/${s.id}'))), icon: Icons.tram),
                  ]),
                  const OsmCredit(),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final (l, label, icon) in [(Layer.metro, tx('মেট্রো', 'Metro'), Icons.tram), (Layer.bus, tx('বাস স্টপেজ', 'Bus stops'), Icons.directions_bus), (Layer.places, tx('দর্শনীয় স্থান', 'Places'), Icons.landscape)])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            avatar: Icon(icon, size: 16),
                            label: Text(label),
                            selected: layers.contains(l),
                            backgroundColor: Colors.white,
                            onSelected: (v) => setState(() => v ? layers.add(l) : layers.remove(l)),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
              if (picked != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: AppCard(
                    onTap: picked!.$3,
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(picked!.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)), Text(picked!.$2, style: const TextStyle(fontSize: 13, color: C.mutedFg))])),
                      const Icon(Icons.chevron_right),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      );
}
