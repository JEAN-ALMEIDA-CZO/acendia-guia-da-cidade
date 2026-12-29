import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Mapa das lojas da cidade (OpenStreetMap pelo servidor da Acendia, sem chave de terceiros).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  List<Map<String, dynamic>> _stores = [];
  Map<String, dynamic>? _sel;
  ApiError? _err;
  bool _loaded = false;
  String _for = '-';

  @override
  void initState() {
    super.initState();
    AppState.i.addListener(_cityChanged);
    _load();
  }

  @override
  void dispose() {
    AppState.i.removeListener(_cityChanged);
    super.dispose();
  }

  void _cityChanged() {
    if (_for != AppState.i.city) _load();
    setState(() {});
  }

  Future<void> _load() async {
    _for = AppState.i.city;
    try {
      final r = await Api.i.get('lojas', q: {'cidade': _for});
      if (!mounted) return;
      setState(() {
        _stores = r.list('stores').where((s) => s['lat'] != null && s['lng'] != null).toList();
        _sel = null;
        _err = null;
        _loaded = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    } on ApiError catch (e) {
      if (mounted) setState(() => (_err = e, _loaded = true));
    }
  }

  void _fit() {
    if (_stores.isEmpty) return;
    final pts = _stores.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lng'] as num).toDouble())).toList();
    try {
      if (pts.length == 1) {
        _map.move(pts.first, 15);
      } else {
        _map.fitCamera(CameraFit.coordinates(coordinates: pts, padding: const EdgeInsets.fromLTRB(48, 120, 48, 220), maxZoom: 16));
      }
    } catch (_) {}
  }

  Future<void> _me() async {
    final h = AppState.i.here ?? await AppState.i.locate();
    if (h == null) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Sem a localização. Libere nas configurações do aparelho para ver onde você está.')));
      }
      return;
    }
    _map.move(LatLng(h.lat, h.lng), 15);
  }

  @override
  Widget build(BuildContext context) {
    final here = AppState.i.here;
    final city = AppState.i.cities.where((c) => c['slug'] == AppState.i.city && c['lat'] != null).firstOrNull;
    final start = city != null ? LatLng((city['lat'] as num).toDouble(), (city['lng'] as num).toDouble()) : const LatLng(-27.09, -48.61);
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: start,
              initialZoom: 13,
              minZoom: 4,
              maxZoom: 18,
              onTap: (_, _) => setState(() => _sel = null),
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            ),
            children: [
              TileLayer(urlTemplate: Api.tiles, userAgentPackageName: 'br.com.acendia.guia', maxNativeZoom: 19),
              MarkerLayer(
                markers: [
                  if (here != null)
                    Marker(
                      point: LatLng(here.lat, here.lng),
                      width: 22,
                      height: 22,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2B6CE0),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                  for (final s in _stores)
                    Marker(
                      point: LatLng((s['lat'] as num).toDouble(), (s['lng'] as num).toDouble()),
                      width: 44,
                      height: 54,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () => setState(() => _sel = s),
                        child: _Pin(s, selected: identical(_sel, s)),
                      ),
                    ),
                ],
              ),
              SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap',
                alignment: Alignment.bottomLeft,
                onTap: () => openUrl(context, 'https://www.openstreetmap.org/copyright'),
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(16),
                      color: Theme.of(context).colorScheme.surface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Text(
                          !_loaded
                              ? 'Carregando o mapa…'
                              : _err != null
                              ? _err!.message
                              : _stores.isEmpty
                              ? 'Nenhuma loja com endereço no mapa aqui'
                              : '${_stores.length} ${_stores.length == 1 ? 'loja' : 'lojas'} no mapa${AppState.i.city.isEmpty ? '' : ' de ${AppState.i.cityName}'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    elevation: 2,
                    shape: const CircleBorder(),
                    color: Theme.of(context).colorScheme.surface,
                    child: IconButton(
                      tooltip: 'Onde estou',
                      icon: const Icon(Icons.my_location_rounded, color: Ac.brasa),
                      onPressed: _me,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            left: 16,
            right: 16,
            bottom: _sel == null ? -220 : 16,
            child: Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: _sel == null ? const SizedBox(height: 120) : _MapCard(_sel!)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin(this.s, {required this.selected});
  final Map<String, dynamic> s;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final c = Ac.hex(s['color'] as String?);
    return AnimatedScale(
      scale: selected ? 1.18 : 1,
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.bottomCenter,
      child: CustomPaint(
        painter: _PinPainter(c),
        child: SizedBox(
          width: 44,
          height: 54,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Center(child: SegMark(AppState.i.segments[s['segment']]?['mark'] as String?, size: 18, color: Ac.on(c))),
          ),
        ),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w / 2, h)
      ..cubicTo(w * .2, h * .66, 2, h * .5, 2, w / 2 - 2)
      ..arcToPoint(Offset(w - 2, w / 2 - 2), radius: Radius.circular(w / 2 - 2))
      ..cubicTo(w - 2, h * .5, w * .8, h * .66, w / 2, h)
      ..close();
    canvas.drawShadow(p, Colors.black, 3, false);
    canvas.drawPath(p, Paint()..color = c);
    canvas.drawPath(
      p,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PinPainter o) => o.c != c;
}

class _MapCard extends StatelessWidget {
  const _MapCard(this.s);
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openStore(context, s),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              StoreLogo(s, size: 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    Text(
                      [AppState.i.segments[s['segment']]?['name'] ?? 'Loja', ?distanceTo(s)].join(' · '),
                      style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Stars(s['rating'] as num?, (s['reviews_n'] ?? 0) as int),
                        const SizedBox(width: 8),
                        Flexible(child: OpenLine(s['open'] as Map?)),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
