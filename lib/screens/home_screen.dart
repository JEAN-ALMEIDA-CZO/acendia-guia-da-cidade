import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'city_picker.dart';
import 'search_screen.dart';
import 'stores_screen.dart';
import 'today_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOffers});
  final VoidCallback onOffers;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ApiResult? _r;
  ApiError? _err;
  bool _loading = true;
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
    setState(() => _loading = _r == null);
    try {
      final r = await Api.i.get('inicio', q: {'cidade': _for}, fresh: fresh);
      AppState.i.setCatalog(r);
      for (final s in r.list('stores')) {
        AppState.i.refreshFav(s);
      }
      if (mounted) setState(() => (_r = r, _err = null, _loading = false));
    } on ApiError catch (e) {
      if (mounted) setState(() => (_err = e, _loading = false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = AppState.i;
    final place = st.city.isEmpty ? 'Todas as cidades' : st.cityName;
    return Scaffold(
      body: RefreshIndicator(
        color: Ac.brasa,
        onRefresh: () => _load(fresh: true),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              toolbarHeight: 64,
              titleSpacing: 20,
              title: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => pickCity(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lojas em',
                        style: TextStyle(fontFamily: Ac.text, fontSize: 12.5, color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(place, overflow: TextOverflow.ellipsis)),
                          const Icon(Icons.expand_more_rounded, size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (MediaQuery.sizeOf(context).width < 840) const Padding(padding: EdgeInsets.only(right: 16), child: AcendiaMark(size: 30, animate: false)),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Hero(
                  tag: 'busca',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: cs.surfaceContainerHighest.withValues(alpha: .7), borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded, color: cs.onSurfaceVariant),
                            const SizedBox(width: 10),
                            Text('Loja, produto ou cupom', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 15.5)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_r?.stale == true)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: StaleBar(savedAt: _r!.savedAt),
                ),
              ),
            ..._body(context),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    if (_loading) return const [SliverToBoxAdapter(child: ListSkeleton(n: 3))];
    if (_err != null && _r == null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            title: _err!.offline ? 'Sem internet por aqui' : 'O guia não abriu',
            text: _err!.message,
            action: 'Tentar de novo',
            onAction: () => _load(fresh: true),
          ),
        ),
      ];
    }
    final r = _r!;
    final segs = r.list('segments');
    final stores = r.list('stores');
    final deals = r.list('deals');
    final today = (r.data['today_n'] ?? 0) as int;
    if (stores.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            title: 'Ainda não tem loja do guia aqui',
            text: 'As lojas entram no guia quando abrem a vitrine na Acendia. Enquanto isso, veja as de outras cidades.',
            action: 'Ver todas as cidades',
            onAction: () => AppState.i.setCity('', ''),
          ),
        ),
      ];
    }
    final w = MediaQuery.sizeOf(context).width;
    return [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 104,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            scrollDirection: Axis.horizontal,
            itemCount: segs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, k) => _SegButton(segs[k]),
          ),
        ),
      ),
      if (today > 0)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: _TodayBanner(
              n: today,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TodayScreen())),
            ),
          ),
        ),
      if (deals.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Section('Ofertas valendo', action: 'Ver todas', onAction: widget.onOffers),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: deals.any((d) => d['type'] == 'product') ? 300 : 196,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: deals.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, k) => Align(
                alignment: Alignment.topCenter,
                child: DealCard(deals[k], width: deals[k]['type'] == 'product' ? 172 : 260),
              ),
            ),
          ),
        ),
      ],
      SliverToBoxAdapter(
        child: Section(
          AppState.i.city.isEmpty ? 'Lojas do guia' : 'Lojas de ${AppState.i.cityName}',
          sub: '${r.data['stores_n']} ${r.data['stores_n'] == 1 ? 'loja com vitrine aberta' : 'lojas com vitrine aberta'}',
          action: (r.data['stores_n'] as int) > stores.length ? 'Ver todas' : null,
          onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StoresScreen())),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: w > 1100 ? 3 : (w > 700 ? 2 : 1),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: w > 700 ? 300 : ((w - 40) * 8 / 16 + 96),
          ),
          delegate: SliverChildBuilderDelegate((_, k) => StoreCard(stores[k], compact: w > 700), childCount: stores.length),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
          child: Text(
            'A compra é feita na própria loja, com o preço dela. O guia não cobra nada de quem compra.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    ];
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton(this.s);
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    final c = Ac.hex(s['color'] as String?);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoresScreen(segment: s))),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(18)),
              alignment: Alignment.center,
              child: SegMark(s['mark'] as String?, size: 26, color: Ac.on(c)),
            ),
            const SizedBox(height: 6),
            Text(
              s['name'] as String,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayBanner extends StatelessWidget {
  const _TodayBanner({required this.n, required this.onTap});
  final int n;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Ac.carvao,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.shopping_bag_outlined, color: Ac.chama, size: 30),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reserve e busque hoje',
                      style: TextStyle(color: Colors.white, fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: 18),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      n == 1 ? '1 loja separa a peça para você passar e pegar.' : '$n lojas separam a peça para você passar e pegar.',
                      style: const TextStyle(color: Color(0xFFD9D4CD), fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
