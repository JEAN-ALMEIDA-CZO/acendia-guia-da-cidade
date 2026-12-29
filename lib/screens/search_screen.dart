import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../art/cenas.g.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Busca: lojas, produtos e ofertas ao mesmo tempo, na cidade escolhida.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  Timer? _deb;
  String _ran = '';
  bool _busy = false;
  String? _err;
  List<Map<String, dynamic>> _stores = [], _products = [], _deals = [];

  @override
  void dispose() {
    _deb?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 380), () => _run(v));
    setState(() {});
  }

  Future<void> _run(String v) async {
    v = v.trim();
    if (v.length < 2) {
      setState(() => (_ran = '', _stores = [], _products = [], _deals = []));
      return;
    }
    setState(() => (_busy = true, _err = null));
    final city = AppState.i.city;
    try {
      final res = await Future.wait([
        Api.i.get('lojas', q: {'cidade': city, 'q': v}),
        Api.i.get('produtos', q: {'cidade': city, 'q': v}),
        Api.i.get('ofertas', q: {'cidade': city, 'q': v}),
      ]);
      if (!mounted || _q.text.trim() != v) return;
      AppState.i.addRecent(v);
      setState(() {
        _ran = v;
        _stores = res[0].list('stores');
        _products = res[1].list('products');
        _deals = res[2].list('deals').where((d) => d['type'] != 'product').toList();
        _busy = false;
      });
    } on ApiError catch (e) {
      if (mounted) setState(() => (_busy = false, _err = e.message));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final none = _ran.isNotEmpty && _stores.isEmpty && _products.isEmpty && _deals.isEmpty;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Hero(
          tag: 'busca',
          child: Material(
            color: Colors.transparent,
            child: TextField(
              controller: _q,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _changed,
              onSubmitted: _run,
              style: const TextStyle(fontFamily: Ac.text, fontSize: 16),
              decoration: InputDecoration(
                hintText: AppState.i.city.isEmpty ? 'Loja, produto ou cupom' : 'Buscar em ${AppState.i.cityName}',
                border: InputBorder.none,
                suffixIcon: _q.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _q.clear();
                          _changed('');
                        },
                      ),
              ),
            ),
          ),
        ),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2, color: Ac.brasa),
              )
            : null,
      ),
      body: _err != null
          ? EmptyState(title: 'A busca não respondeu', text: _err, action: 'Tentar de novo', onAction: () => _run(_q.text))
          : _ran.isEmpty
          ? _Recent(
              onPick: (v) {
                _q.text = v;
                _run(v);
              },
            )
          : none
          ? EmptyState(scene: axEsqueci, sceneState: const {}, title: 'Nada com "$_ran"', text: 'Tente outra palavra, o nome da loja ou o que ela vende (ex.: ração, vela, café).')
          : CustomScrollView(
              slivers: [
                if (_stores.isNotEmpty) ...[
                  SliverToBoxAdapter(child: Section('Lojas', sub: '${_stores.length} encontrada${_stores.length == 1 ? '' : 's'}')),
                  SliverList.separated(
                    itemCount: _stores.length,
                    separatorBuilder: (_, _) => const Divider(indent: 82),
                    itemBuilder: (_, k) {
                      final s = _stores[k];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        leading: StoreLogo(s, size: 46),
                        title: Text(s['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text([AppState.i.segments[s['segment']]?['name'] ?? 'Loja', s['city']].where((e) => e != null && e != '').join(' · ')),
                        trailing: OpenLine(s['open'] as Map?),
                        onTap: () => openStore(context, s),
                      );
                    },
                  ),
                ],
                if (_deals.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: Section('Cupons e vantagens')),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 196,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        itemCount: _deals.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, k) => Align(alignment: Alignment.topCenter, child: DealCard(_deals[k], width: 260)),
                      ),
                    ),
                  ),
                ],
                if (_products.isNotEmpty) ...[
                  SliverToBoxAdapter(child: Section('Produtos', sub: 'Toque para ver na loja')),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverLayoutBuilder(
                      builder: (_, c) => SliverGrid(
                        gridDelegate: productGrid(c.crossAxisExtent, store: true),
                        delegate: SliverChildBuilderDelegate((_, k) => ProductTile(_products[k], showStore: true), childCount: _products.length),
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(child: SizedBox(height: 32 + MediaQuery.paddingOf(context).bottom)),
              ],
            ),
      backgroundColor: cs.surface,
    );
  }
}

class _Recent extends StatelessWidget {
  const _Recent({required this.onPick});
  final ValueChanged<String> onPick;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final r = AppState.i.recent;
        if (r.isEmpty) {
          return const EmptyState(scene: axEntrar, sceneState: {}, title: 'O que você procura?', text: 'Busque pelo nome da loja, por um produto ou por um código de cupom.');
        }
        return ListView(
          children: [
            Section('Buscas recentes', action: 'Limpar', onAction: AppState.i.clearRecent),
            for (final q in r)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: const Icon(Icons.history_rounded),
                title: Text(q),
                onTap: () => onPick(q),
              ),
          ],
        );
      },
    );
  }
}
