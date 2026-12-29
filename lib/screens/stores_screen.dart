import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Lista de lojas da cidade, de um ramo ou de todas. Ordem: a do guia, ou a mais perto quando a pessoa deixou a localização.
class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key, this.segment});
  final Map<String, dynamic>? segment;
  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  ApiResult? _r;
  ApiError? _err;
  bool _near = false;
  bool _openNow = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool fresh = false}) async {
    try {
      final r = await Api.i.get('lojas', q: {'cidade': AppState.i.city, 'ramo': (widget.segment?['key'] ?? '') as String}, fresh: fresh);
      AppState.i.setCatalog(r);
      if (mounted) setState(() => (_r = r, _err = null));
    } on ApiError catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  Future<void> _toggleNear() async {
    if (!_near && AppState.i.here == null) {
      final h = await AppState.i.locate();
      if (h == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sem a localização, a ordem fica a do guia.')));
        return;
      }
    }
    setState(() => _near = !_near);
  }

  @override
  Widget build(BuildContext context) {
    final seg = widget.segment;
    final title = seg != null ? seg['name'] as String : 'Lojas';
    final w = MediaQuery.sizeOf(context).width;
    var stores = _r?.list('stores') ?? const <Map<String, dynamic>>[];
    if (_openNow) stores = stores.where((s) => (s['open'] as Map?)?['state'] == 'open' || (s['open'] as Map?)?['state'] == 'soon').toList();
    final h = AppState.i.here;
    if (_near && h != null) {
      double d(Map s) => s['lat'] == null ? 1e9 : km(h.lat, h.lng, (s['lat'] as num).toDouble(), (s['lng'] as num).toDouble());
      stores = [...stores]..sort((a, b) => d(a).compareTo(d(b)));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        bottom: _r == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    children: [
                      FilterChip(
                        label: const Text('Mais perto'),
                        avatar: const Icon(Icons.near_me_outlined, size: 17),
                        selected: _near,
                        onSelected: (_) => _toggleNear(),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(label: const Text('Aberta agora'), selected: _openNow, onSelected: (v) => setState(() => _openNow = v)),
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: _r?.stale == true ? SafeArea(child: StaleBar(savedAt: _r!.savedAt)) : null,
      body: _r == null
          ? (_err == null
                ? const SingleChildScrollView(child: ListSkeleton())
                : EmptyState(title: 'A lista não abriu', text: _err!.message, action: 'Tentar de novo', onAction: () => _load(fresh: true)))
          : RefreshIndicator(
              color: Ac.brasa,
              onRefresh: () => _load(fresh: true),
              child: stores.isEmpty
                  ? ListView(
                      children: [
                        EmptyState(
                          art: seg != null ? SegMark(seg['mark'] as String?, size: 64, color: Ac.hex(seg['color'] as String?)) : null,
                          title: _openNow ? 'Nenhuma aberta agora' : 'Nenhuma loja aqui ainda',
                          text: _openNow
                              ? 'Tire o filtro para ver o horário de cada uma.'
                              : 'Quando uma loja desse ramo abrir a vitrine na Acendia, ela aparece aqui.',
                        ),
                      ],
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: w > 1100 ? 3 : (w > 700 ? 2 : 1),
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        mainAxisExtent: w > 700 ? 300 : ((w - 40) * 8 / 16 + 96),
                      ),
                      itemCount: stores.length,
                      itemBuilder: (_, k) => StoreCard(stores[k], compact: w > 700),
                    ),
            ),
    );
  }
}
