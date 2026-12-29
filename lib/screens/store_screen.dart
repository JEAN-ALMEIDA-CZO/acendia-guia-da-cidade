import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Perfil da loja: quem é, se está aberta, como chegar, ofertas, vitrine, horário, selos e avaliações.
/// Abre na hora com o cartão que já estava na lista ([preview]) e completa quando a API responde.
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key, required this.slug, this.preview});
  final String slug;
  final Map<String, dynamic>? preview;
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  ApiResult? _r;
  ApiError? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool fresh = false}) async {
    try {
      final r = await Api.i.get('loja', q: {'s': widget.slug}, fresh: fresh);
      AppState.i.refreshFav((r.data['store'] as Map).cast<String, dynamic>());
      if (mounted) setState(() => (_r = r, _err = null));
    } on ApiError catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (_r?.data['store'] as Map?)?.cast<String, dynamic>() ?? widget.preview ?? AppState.i.favs[widget.slug];
    if (s == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _err == null
            ? const SingleChildScrollView(child: ListSkeleton(n: 2))
            : EmptyState(
                title: _err!.notFound ? 'Essa loja saiu do guia' : 'A loja não abriu',
                text: _err!.message,
                action: _err!.notFound ? null : 'Tentar de novo',
                onAction: () => _load(fresh: true),
              ),
      );
    }
    final color = Ac.hex(s['color'] as String?);
    final seg = AppState.i.segments[s['segment']];
    final deals = _r?.list('deals') ?? const [];
    final products = _r?.list('products') ?? const [];
    final w = MediaQuery.sizeOf(context).width;
    final wide = w > 900;
    final photos = ((s['photos'] as List?) ?? const []).cast<String>();
    final cover = (s['banner'] as String?) ?? (photos.isNotEmpty ? photos.first : null);
    final cs = Theme.of(context).colorScheme;

    final info = <Widget>[
      _Actions(s: s),
      if ((s['about'] ?? '') != '')
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Text(s['about'] as String, style: const TextStyle(fontSize: 15, height: 1.5)),
        ),
      if (((s['services'] as List?) ?? const []).isNotEmpty || ((s['highlights'] as List?) ?? const []).isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in [...(s['services'] as List? ?? const []), ...(s['highlights'] as List? ?? const [])])
                Chip(
                  label: Text(t.toString()),
                  avatar: const Icon(Icons.check_rounded, size: 16, color: Ac.aberta),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
    ];

    final side = <Widget>[
      if (((s['week'] as List?) ?? const []).isNotEmpty || (s['hours'] ?? '') != '') _Hours(s),
      if ((s['address'] ?? '') != '') _Address(s),
      for (final seal in (s['seals'] as List? ?? const [])) _Seal((seal as Map).cast<String, dynamic>()),
      if (((s['reviews'] as List?) ?? const []).isNotEmpty) _Reviews(s),
    ];

    final main = <Widget>[
      if (deals.isNotEmpty) ...[
        const Section('Ofertas desta loja'),
        SizedBox(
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
      ],
      if (products.isNotEmpty) ...[
        Section(
          'Vitrine',
          sub: '${s['products_n']} produtos na loja',
          action: 'Ver tudo na loja',
          onAction: () {
            Api.i.click(widget.slug, 'loja');
            openUrl(context, s['site'] as String?);
          },
        ),
        LayoutBuilder(
          builder: (context, c) {
            return GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: productGrid(c.maxWidth - 40),
              itemCount: products.length,
              itemBuilder: (_, k) => ProductTile(products[k]),
            );
          },
        ),
      ] else if (_r == null && _err == null)
        const Padding(padding: EdgeInsets.all(20), child: Skeleton(h: 220, r: 18)),
    ];

    return Scaffold(
      body: RefreshIndicator(
        color: Ac.brasa,
        onRefresh: () => _load(fresh: true),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              stretch: true,
              expandedHeight: wide ? 300 : 230,
              backgroundColor: color,
              foregroundColor: Ac.on(color),
              actions: [
                IconButton(
                  tooltip: 'Compartilhar',
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(text: '${s['name']} no guia da Acendia: ${s['web'] ?? 'https://app.acendia.com.br/loja/${widget.slug}'}'),
                  ),
                ),
                FavButton(s),
                const SizedBox(width: 4),
              ],
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    cover != null
                        ? NetImg(cover, color: color)
                        : ColoredBox(
                            color: color,
                            child: Center(child: SegMark(seg?['mark'] as String?, size: 70, color: Ac.on(color).withValues(alpha: .5))),
                          ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66000000), Color(0x00000000), Color(0x99000000)],
                          stops: [0, .45, 1],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_r?.stale == true) SliverToBoxAdapter(child: StaleBar(savedAt: _r!.savedAt)),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StoreLogo(s, size: 64),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s['name'] as String, style: Theme.of(context).textTheme.headlineSmall),
                                  const SizedBox(height: 3),
                                  Text(
                                    [
                                      s['segment_name'] ?? seg?['name'] ?? 'Loja',
                                      if ((s['city'] ?? '') != '') '${s['city']}/${s['uf']}',
                                      ?distanceTo(s),
                                    ].join(' · '),
                                    style: TextStyle(color: cs.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Stars(s['rating'] as num?, (s['reviews_n'] ?? 0) as int),
                                      OpenLine(s['open'] as Map?, small: false),
                                      if (s['verified'] == true)
                                        const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.verified_rounded, size: 16, color: Ac.brasa),
                                            SizedBox(width: 3),
                                            Text('Verificada', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                          ],
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...info,
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: main),
                            ),
                            SizedBox(
                              width: 380,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 20, right: 20),
                                child: Column(children: _gap(side)),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        ...main,
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                          child: Column(children: _gap(side)),
                        ),
                      ],
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Preços e estoque vêm da própria loja e podem mudar. A compra, a troca e a entrega são com ela.',
                          style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                        ),
                      ),
                      SizedBox(height: 32 + MediaQuery.paddingOf(context).bottom),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _gap(List<Widget> l) => [for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 14), child: x)];
}

class _Actions extends StatelessWidget {
  const _Actions({required this.s});
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    final slug = s['slug'] as String;
    final items = <(IconData, String, String?, String, bool)>[
      (Icons.storefront_rounded, 'Ir para a loja', s['site'] as String?, 'loja', false),
      (Icons.chat_rounded, 'WhatsApp', s['whatsapp'] as String?, 'whatsapp', true),
      (Icons.directions_rounded, 'Como chegar', s['route'] as String?, 'rota', true),
    ].where((e) => e.$3 != null).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    void go((IconData, String, String?, String, bool) e) {
      Api.i.click(slug, e.$4);
      openUrl(context, e.$3, outside: e.$5);
    }

    final first = items.first;
    final rest = items.skip(1).toList();
    final main = FilledButton.icon(onPressed: () => go(first), icon: Icon(first.$1, size: 19), label: Text(first.$2));
    final others = [
      for (final e in rest)
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => go(e),
            icon: Icon(e.$1, size: 19),
            label: Text(e.$2, overflow: TextOverflow.ellipsis),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: LayoutBuilder(
        builder: (context, c) {
          // Celular: o botão da loja na largura toda e os outros dois embaixo; tela larga: os três na mesma linha
          if (c.maxWidth >= 560) {
            return Row(
              children: [
                Expanded(child: main),
                for (final o in others) ...[const SizedBox(width: 10), o],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              main,
              if (others.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var k = 0; k < others.length; k++) ...[if (k > 0) const SizedBox(width: 10), others[k]],
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.title, required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Ac.brasa),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _Hours extends StatelessWidget {
  const _Hours(this.s);
  final Map<String, dynamic> s;
  static const _names = ['', 'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
  String _h(String t) => t.length < 5 ? t : '${int.parse(t.substring(0, 2))}h${t.substring(3, 5) == '00' ? '' : t.substring(3, 5)}';
  @override
  Widget build(BuildContext context) {
    final week = ((s['week'] as List?) ?? const []).cast<Map>();
    final today = DateTime.now().weekday;
    return _Box(
      title: 'Horário',
      icon: Icons.schedule_rounded,
      child: week.isEmpty
          ? Text(s['hours'] as String)
          : Column(
              children: [
                for (final d in week)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _names[(d['day'] as int).clamp(1, 7)],
                            style: TextStyle(fontWeight: d['day'] == today ? FontWeight.w700 : FontWeight.w400),
                          ),
                        ),
                        Text(
                          d['on'] == true ? '${_h(d['from'] as String)} às ${_h(d['to'] as String)}' : 'Fechada',
                          style: TextStyle(
                            fontWeight: d['day'] == today ? FontWeight.w700 : FontWeight.w400,
                            color: d['on'] == true ? null : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Address extends StatelessWidget {
  const _Address(this.s);
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    return _Box(
      title: 'Endereço',
      icon: Icons.place_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${s['address']}${(s['city'] ?? '') != '' ? '\n${s['city']}/${s['uf']}' : ''}'),
          if (s['pickup'] == true || s['delivery'] == true) ...[
            const SizedBox(height: 8),
            Text(
              [if (s['pickup'] == true) 'Retirada na loja', if (s['delivery'] == true) 'Entrega'].join(' · '),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

class _Seal extends StatelessWidget {
  const _Seal(this.seal);
  final Map<String, dynamic> seal;
  @override
  Widget build(BuildContext context) {
    return _Box(
      title: seal['title'] as String,
      icon: seal['key'] == 'verified' ? Icons.verified_outlined : Icons.thumb_up_alt_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in (seal['items'] as List? ?? const []))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.check_rounded, size: 16, color: Ac.aberta),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(i.toString())),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Text('Conferido pela Acendia com os dados da loja.', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews(this.s);
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _Box(
      title: 'Quem comprou conta',
      icon: Icons.forum_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in (s['reviews'] as List).cast<Map>())
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(r['author'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      for (var k = 0; k < 5; k++)
                        Icon(Icons.star_rounded, size: 14, color: k < (r['rating'] as int) ? const Color(0xFFE0A100) : cs.outlineVariant),
                      const Spacer(),
                      Text(dateBr(r['when']?.toString()), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ],
                  ),
                  if ((r['text'] ?? '') != '')
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(r['text'].toString(), maxLines: 5, overflow: TextOverflow.ellipsis),
                    ),
                  if ((r['product'] ?? '') != '') Text('Sobre: ${r['product']}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
