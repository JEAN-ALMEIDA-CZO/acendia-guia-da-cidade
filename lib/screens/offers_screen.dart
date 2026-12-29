import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Ofertas das lojas: produtos com preço baixado, cupons, frete grátis e fidelidade, com as abas e a contagem do guia.
class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});
  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  ApiResult? _r;
  ApiError? _err;
  String _tipo = '';
  String _ordem = '';
  String _for = '';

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
  }

  Future<void> _load({bool fresh = false}) async {
    _for = AppState.i.city;
    try {
      final r = await Api.i.get('ofertas', q: {'cidade': _for, 'tipo': _tipo, 'ordem': _ordem}, fresh: fresh);
      if (mounted) setState(() => (_r = r, _err = null));
    } on ApiError catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = (_r?.list('tabs') ?? const []).where((t) => t['key'] == '' || (t['n'] as int) > 0 || t['key'] == _tipo).toList();
    final deals = _r?.list('deals') ?? const [];
    final products = deals.where((d) => d['type'] == 'product').toList();
    final others = deals.where((d) => d['type'] != 'product').toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(AppState.i.city.isEmpty ? 'Ofertas' : 'Ofertas em ${AppState.i.cityName.split('/').first}'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Ordenar',
            icon: const Icon(Icons.swap_vert_rounded),
            initialValue: _ordem,
            onSelected: (v) {
              setState(() => _ordem = v);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: '', child: Text('As melhores primeiro')),
              PopupMenuItem(value: 'desconto', child: Text('Maior desconto')),
              PopupMenuItem(value: 'termina', child: Text('Termina antes')),
              PopupMenuItem(value: 'recomendadas', child: Text('Lojas recomendadas')),
            ],
          ),
        ],
        bottom: tabs.isEmpty
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: SizedBox(
                  height: 52,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: tabs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, k) {
                      final t = tabs[k];
                      return ChoiceChip(
                        label: Text('${t['label']}${(t['n'] as int) > 0 ? ' · ${t['n']}' : ''}'),
                        selected: _tipo == t['key'],
                        onSelected: (_) {
                          setState(() => _tipo = t['key'] as String);
                          _load();
                        },
                      );
                    },
                  ),
                ),
              ),
      ),
      body: _r == null
          ? (_err == null
                ? const SingleChildScrollView(child: ListSkeleton())
                : EmptyState(title: 'As ofertas não abriram', text: _err!.message, action: 'Tentar de novo', onAction: () => _load(fresh: true)))
          : RefreshIndicator(
              color: Ac.brasa,
              onRefresh: () => _load(fresh: true),
              child: deals.isEmpty
                  ? ListView(
                      children: const [
                        EmptyState(
                          art: Icon(Icons.confirmation_number_outlined, size: 64, color: Ac.chama),
                          title: 'Nenhuma oferta valendo agora',
                          text: 'Quando uma loja baixar um preço ou soltar um cupom, ele aparece aqui. Salve suas lojas nas favoritas para achar mais rápido.',
                        ),
                      ],
                    )
                  : CustomScrollView(
                      slivers: [
                        if (_r!.stale) SliverToBoxAdapter(child: StaleBar(savedAt: _r!.savedAt)),
                        if (others.isNotEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 420,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                mainAxisExtent: 184,
                              ),
                              delegate: SliverChildBuilderDelegate((_, k) => DealCard(others[k]), childCount: others.length),
                            ),
                          ),
                        if (products.isNotEmpty) ...[
                          if (others.isNotEmpty) const SliverToBoxAdapter(child: Section('Produtos com preço baixado')),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(20, others.isEmpty ? 12 : 0, 20, 0),
                            sliver: SliverLayoutBuilder(
                              builder: (_, c) => SliverGrid(
                                gridDelegate: productGrid(c.crossAxisExtent, store: true),
                                delegate: SliverChildBuilderDelegate((_, k) => DealCard(products[k]), childCount: products.length),
                              ),
                            ),
                          ),
                        ],
                        const SliverToBoxAdapter(child: SizedBox(height: 32)),
                      ],
                    ),
            ),
    );
  }
}
