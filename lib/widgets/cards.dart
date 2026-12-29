import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../screens/store_screen.dart';
import '../state.dart';
import '../theme.dart';
import 'common.dart';

void openStore(BuildContext context, Map<String, dynamic> s) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => StoreScreen(slug: s['slug'] as String, preview: s),
    ),
  );
}

/// Cartão de loja: fotos da vitrine (ou a fachada na cor da loja), logo, nome, ramo, cidade, nota e a situação agora.
class StoreCard extends StatelessWidget {
  const StoreCard(this.s, {super.key, this.compact = false});
  final Map<String, dynamic> s;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final seg = AppState.i.segments[s['segment']];
    final photos = ((s['photos'] as List?) ?? const []).cast<String>();
    final color = Ac.hex(s['color'] as String?);
    final dist = distanceTo(s);
    final meta = [seg?['name'] ?? 'Loja', if ((s['city'] ?? '') != '') s['city'], ?dist].join(' · ');
    return Card(
      child: InkWell(
        onTap: () => openStore(context, s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: compact ? 16 / 10 : 16 / 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  photos.isEmpty ? _Facade(color: color, mark: seg?['mark'] as String?) : _Photos(photos),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Wrap(
                      spacing: 6,
                      children: [
                        if (s['sponsored'] == true) const _Tag('Patrocinado'),
                        if (s['recommended'] == true) const _Tag('Recomendada', icon: Icons.verified_rounded),
                        if (s['badge'] != null) _Tag(s['badge'] as String, hot: true),
                      ],
                    ),
                  ),
                  Positioned(top: 4, right: 4, child: FavButton(s, onImage: true)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                children: [
                  StoreLogo(s, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Stars(s['rating'] as num?, (s['reviews_n'] ?? 0) as int),
                            if (s['rating'] != null && s['open'] != null) const SizedBox(width: 10),
                            Flexible(child: OpenLine(s['open'] as Map?)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Photos extends StatelessWidget {
  const _Photos(this.p);
  final List<String> p;
  @override
  Widget build(BuildContext context) {
    if (p.length < 3) return NetImg(p.first);
    return Row(
      children: [
        Expanded(flex: 2, child: NetImg(p[0])),
        const SizedBox(width: 2),
        Expanded(
          child: Column(
            children: [
              Expanded(child: NetImg(p[1])),
              const SizedBox(height: 2),
              Expanded(child: NetImg(p[2])),
            ],
          ),
        ),
      ],
    );
  }
}

/// Fachada desenhada quando a loja ainda não tem foto: toldo listrado na cor dela e o desenho do ramo.
class _Facade extends StatelessWidget {
  const _Facade({required this.color, this.mark});
  final Color color;
  final String? mark;
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FacadePainter(color),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 26),
          child: SegMark(mark, size: 40, color: Colors.white.withValues(alpha: .92)),
        ),
      ),
    );
  }
}

class _FacadePainter extends CustomPainter {
  _FacadePainter(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = Color.lerp(c, Colors.white, .82)!);
    final wall = Rect.fromLTWH(s.width * .2, s.height * .28, s.width * .6, s.height * .72);
    canvas.drawRect(wall, Paint()..color = Color.lerp(c, Colors.black, .05)!);
    final stripes = 8;
    final w = wall.width / stripes;
    for (var k = 0; k < stripes; k++) {
      final r = Rect.fromLTWH(wall.left + k * w, wall.top - s.height * .1, w, s.height * .14);
      canvas.drawRRect(
        RRect.fromRectAndCorners(r, bottomLeft: Radius.circular(w / 2), bottomRight: Radius.circular(w / 2)),
        Paint()..color = k.isEven ? Colors.white : Color.lerp(c, Colors.white, .25)!,
      );
    }
    canvas.drawRect(Rect.fromLTWH(0, s.height - 6, s.width, 6), Paint()..color = Color.lerp(c, Colors.black, .25)!);
  }

  @override
  bool shouldRepaint(_FacadePainter o) => o.c != c;
}

class _Tag extends StatelessWidget {
  const _Tag(this.t, {this.icon, this.hot = false});
  final String t;
  final IconData? icon;
  final bool hot;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: hot ? Ac.brasa : Colors.white.withValues(alpha: .94), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: Ac.brasa), const SizedBox(width: 3)],
          Text(
            t,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: hot ? Colors.white : Ac.carvao),
          ),
        ],
      ),
    );
  }
}

class FavButton extends StatelessWidget {
  const FavButton(this.s, {super.key, this.onImage = false});
  final Map<String, dynamic> s;
  final bool onImage;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final on = AppState.i.isFav(s['slug'] as String);
        final btn = IconButton(
          tooltip: on ? 'Tirar das favoritas' : 'Salvar nas favoritas',
          onPressed: () async {
            await AppState.i.toggleFav(s);
            if (context.mounted) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(on ? '${s['name']} saiu das favoritas.' : '${s['name']} está nas favoritas.'), duration: const Duration(seconds: 2)),
              );
            }
          },
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(on),
              color: on ? Ac.brasa : (onImage ? Ac.carvao : null),
              size: 22,
            ),
          ),
        );
        if (!onImage) return btn;
        return Padding(
          padding: const EdgeInsets.all(4),
          child: DecoratedBox(
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), shape: BoxShape.circle),
            child: btn,
          ),
        );
      },
    );
  }
}

/// Oferta: produto com preço cortado, cupom com código para copiar, frete grátis ou fidelidade.
class DealCard extends StatelessWidget {
  const DealCard(this.d, {super.key, this.width});
  final Map<String, dynamic> d;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final type = d['type'];
    final cs = Theme.of(context).colorScheme;
    final ends = d['ends'] as String?;
    void go() {
      Api.i.click(d['store'] as String, 'oferta');
      openUrl(context, d['url'] as String?);
    }

    if (type == 'product') {
      return SizedBox(
        width: width,
        child: Card(
          child: InkWell(
            onTap: go,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      NetImg(d['image'] as String?),
                      if ((d['off'] ?? 0) > 0) Positioned(left: 8, top: 8, child: _Tag('-${d['off']}%', hot: true)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d['title'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, height: 1.25),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        money(d['price'] as num?),
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, decoration: TextDecoration.lineThrough),
                      ),
                      Text(
                        money(d['promo'] as num?),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Ac.brasa),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d['store_name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final icon = switch (type) {
      'ship' => Icons.local_shipping_outlined,
      'loyalty' => Icons.loyalty_outlined,
      _ => Icons.confirmation_number_outlined,
    };
    final code = d['code'] as String?;
    return SizedBox(
      width: width,
      child: Card(
        child: InkWell(
          onTap: go,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    StoreLogo({'name': d['store_name'], 'logo': d['store_logo'], 'color': AppState.i.segments[d['segment']]?['color']}, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        d['store_name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                      ),
                    ),
                    Icon(icon, size: 20, color: Ac.brasa),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  d['title'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: Ac.display, fontSize: 17),
                ),
                if ((d['detail'] ?? '') != '')
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      d['detail'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (code != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => copyCode(context, code),
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: Text(code, overflow: TextOverflow.ellipsis),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 40),
                            side: const BorderSide(color: Ac.brasa, style: BorderStyle.solid),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    if (ends != null) ...[const SizedBox(width: 10), Text('até ${dateBr(ends)}', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant))],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Produto da vitrine (abre a página do produto na própria loja).
class ProductTile extends StatelessWidget {
  const ProductTile(this.p, {super.key, this.showStore = false});
  final Map<String, dynamic> p;
  final bool showStore;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final promo = p['promo'] as num?;
    return Card(
      child: InkWell(
        onTap: () {
          Api.i.click(p['store'] as String, 'produto');
          openUrl(context, p['url'] as String?);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImg(p['image'] as String?),
                  if (p['in_stock'] == false)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .65), borderRadius: BorderRadius.circular(12)),
                        child: const Text(
                          'Sob encomenda',
                          style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['name'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.25),
                  ),
                  const SizedBox(height: 5),
                  if (promo != null)
                    Text(
                      money(p['price'] as num?),
                      style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant, decoration: TextDecoration.lineThrough),
                    ),
                  if (p['price'] != null)
                    Text(
                      money(promo ?? p['price'] as num?),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: promo != null ? Ac.brasa : cs.onSurface),
                    ),
                  if (showStore)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        p['store_name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grade de produtos que cabe na largura (2 colunas no celular, mais no tablet e no Mac).
int gridCols(double w, {double min = 170}) => (w / min).floor().clamp(2, 6);

/// Grade de produtos com a altura certa: foto quadrada + nome em duas linhas + preço (sem sobra embaixo).
SliverGridDelegate productGrid(double w, {bool store = false}) {
  final n = gridCols(w);
  final col = (w - 12 * (n - 1)) / n;
  return SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: n, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: col + (store ? 112 : 96));
}
