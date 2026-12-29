import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../art/cenas.g.dart';
import '../art/scene.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state.dart';
import '../theme.dart';

/// Abre um endereço: loja e produto num navegador dentro do app; WhatsApp, mapa e lojas de app fora dele.
Future<void> openUrl(BuildContext context, String? url, {bool outside = false}) async {
  if (url == null || url.isEmpty) return;
  final u = Uri.parse(url);
  final ext = outside || u.host.contains('wa.me') || u.host.contains('google.com') || u.scheme != 'https' && u.scheme != 'http';
  final ok = await launchUrl(u, mode: ext ? LaunchMode.externalApplication : LaunchMode.inAppBrowserView).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não deu para abrir esse endereço agora.')));
  }
}

void copyCode(BuildContext context, String code) {
  Clipboard.setData(ClipboardData(text: code));
  HapticFeedback.selectionClick();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Código $code copiado. É só colar no carrinho da loja.')));
}

class NetImg extends StatelessWidget {
  const NetImg(this.url, {super.key, this.fit = BoxFit.cover, this.color});
  final String? url;
  final BoxFit fit;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final bg = color ?? Theme.of(context).colorScheme.surfaceContainerHighest;
    if (url == null || url!.isEmpty) return ColoredBox(color: bg);
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 220),
      placeholder: (_, _) => ColoredBox(color: bg),
      errorWidget: (_, _, _) => ColoredBox(color: bg),
    );
  }
}

/// Desenho do ramo (forma cheia em 100×100, a mesma dos ícones do site).
class SegMark extends StatelessWidget {
  const SegMark(this.path, {super.key, this.size = 22, this.color = Colors.white});
  final String? path;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final d = (path == null || path!.isEmpty) ? _chama : path!;
    final hex = '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    return SvgPicture.string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><path fill="$hex" d="$d"/></svg>', width: size, height: size);
  }
}

const _chama = 'M50 4C62 20 80 38 80 60C80 80 66 96 50 96C34 96 20 82 20 63C20 50 27 41 33 34C34 42 37 47 41 50C40 34 43 18 50 4Z';

/// Chama-folha da Acendia, com a nervura que se desenha (abertura e telas vazias).
class AcendiaMark extends StatefulWidget {
  const AcendiaMark({super.key, this.size = 64, this.animate = true});
  final double size;
  final bool animate;
  @override
  State<AcendiaMark> createState() => _AcendiaMarkState();
}

class _AcendiaMarkState extends State<AcendiaMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _c.repeat();
    } else {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(size: Size.square(widget.size), painter: _MarkPainter(reduce ? 1 : _c.value)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    // A chama respira de leve; a nervura se desenha e fica
    final breath = 1 + 0.025 * sin(t * 2 * pi);
    canvas.save();
    canvas.translate(50, 96);
    canvas.scale(breath, 1 + 0.04 * sin(t * 2 * pi));
    canvas.translate(-50, -96);
    final flame = Path()
      ..moveTo(50, 4)
      ..cubicTo(62, 20, 80, 38, 80, 60)
      ..cubicTo(80, 80, 66, 96, 50, 96)
      ..cubicTo(34, 96, 20, 82, 20, 63)
      ..cubicTo(20, 50, 27, 41, 33, 34)
      ..cubicTo(34, 42, 37, 47, 41, 50)
      ..cubicTo(40, 34, 43, 18, 50, 4)
      ..close();
    canvas.drawPath(flame, Paint()..color = Ac.chama);
    final draw = (t * 2.2).clamp(0.0, 1.0);
    final vein = Path()
      ..moveTo(49, 91)
      ..cubicTo(47, 72, 49, 52, 55, 32);
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    for (final m in vein.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * draw), p);
    }
    if (draw >= 1) {
      p.strokeWidth = 4;
      canvas.drawLine(const Offset(48.6, 74), const Offset(37, 64), p);
      canvas.drawLine(const Offset(50.2, 58), const Offset(61, 48), p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.t != t;
}

/// Logo da loja (ou as iniciais na cor dela).
class StoreLogo extends StatelessWidget {
  const StoreLogo(this.s, {super.key, this.size = 48});
  final Map<String, dynamic> s;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = Ac.hex(s['color'] as String?);
    final logo = s['logo'] as String?;
    final name = (s['name'] ?? '') as String;
    final ini = name.trim().split(RegExp(r'\s+')).where((w) => w.length > 2 || name.split(' ').length == 1).take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: logo != null ? Colors.white : c,
        borderRadius: BorderRadius.circular(size * .28),
        border: Border.all(color: Colors.black.withValues(alpha: .06)),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: logo != null
          ? Padding(
              padding: EdgeInsets.all(size * .06),
              child: NetImg(logo, fit: BoxFit.contain, color: Colors.white),
            )
          : Text(
              ini.isEmpty ? '•' : ini,
              style: TextStyle(color: Ac.on(c), fontFamily: Ac.display, fontWeight: FontWeight.w700, fontSize: size * .36),
            ),
    );
  }
}

/// "Aberta agora · fecha às 19h" com o ponto na cor da situação.
class OpenLine extends StatelessWidget {
  const OpenLine(this.open, {super.key, this.small = true});
  final Map? open;
  final bool small;
  @override
  Widget build(BuildContext context) {
    if (open == null) return const SizedBox.shrink();
    final st = open!['state'];
    final c = st == 'open' ? Ac.aberta : (st == 'closed' ? Ac.fechada : const Color(0xFFB7791F));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            open!['text'].toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: small ? 12.5 : 14, color: c, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class Stars extends StatelessWidget {
  const Stars(this.rating, this.n, {super.key});
  final num? rating;
  final int n;
  @override
  Widget build(BuildContext context) {
    if (rating == null || n == 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: Color(0xFFE0A100)),
        const SizedBox(width: 2),
        Text(rating!.toStringAsFixed(1).replaceAll('.', ','), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        Text(' ($n)', style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.action, this.onAction, this.sub});
  final String title;
  final String? sub;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (sub != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(sub!, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ),
              ],
            ),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

/// Tela vazia ou com erro: desenho em cima, texto no meio, ação embaixo.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.text, this.action, this.onAction, this.art, this.scene, this.sceneState});
  final String title;
  final String? text;
  final String? action;
  final VoidCallback? onAction;
  final Widget? art;
  final SceneDef? scene;
  final Set<String>? sceneState;
  @override
  Widget build(BuildContext context) {
    // sem desenho próprio: erro vira o balcão com o motivo (tomada solta sem internet, recado no resto); vazio vira o quadro de chaves
    final err = action == 'Tentar de novo';
    final off = '${text ?? ''} $title'.contains('internet') || (text ?? '').contains('conexão');
    final sc = scene ?? (err ? axEntrar : czLojas);
    final stt = sceneState ?? (err ? {'oops', off ? 'er:rede' : 'er:outro'} : const <String>{});
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              art ?? ConstrainedBox(constraints: BoxConstraints(maxWidth: sc.w > sc.h ? 380 : 230), child: SceneView(sc, state: stt, crop: sc.h > sc.w ? const Rect.fromLTRB(0, 112, 520, 560) : null)),
              const SizedBox(height: 18),
              Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              if (text != null) ...[
                const SizedBox(height: 8),
                Text(
                  text!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 20), FilledButton(onPressed: onAction, child: Text(action!))],
            ],
          ),
        ),
      ),
    );
  }
}

/// Faixa "sem internet: mostrando o que estava salvo".
class StaleBar extends StatelessWidget {
  const StaleBar({super.key, this.savedAt});
  final DateTime? savedAt;
  @override
  Widget build(BuildContext context) {
    final h = savedAt == null
        ? ''
        : ' de ${savedAt!.day.toString().padLeft(2, '0')}/${savedAt!.month.toString().padLeft(2, '0')} às ${savedAt!.hour}h${savedAt!.minute.toString().padLeft(2, '0')}';
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 17),
          const SizedBox(width: 8),
          Expanded(child: Text('Sem internet. Mostrando a lista salva$h.', style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

/// Bloco cinza que pulsa enquanto carrega.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.h = 16, this.w, this.r = 10});
  final double h;
  final double? w;
  final double r;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return FadeTransition(
      opacity: Tween(begin: .45, end: 1.0).animate(_c),
      child: Container(
        height: widget.h,
        width: widget.w,
        decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(widget.r)),
      ),
    );
  }
}

class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.n = 4});
  final int n;
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: n,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (_, _) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Skeleton(h: 150, r: 18), SizedBox(height: 12), Skeleton(h: 16, w: 180), SizedBox(height: 8), Skeleton(h: 12, w: 120)],
      ),
    );
  }
}

/// Distância até a loja quando a pessoa deixou usar a localização.
String? distanceTo(Map<String, dynamic> s) {
  final h = AppState.i.here;
  if (h == null || s['lat'] == null || s['lng'] == null) return null;
  return fmtKm(km(h.lat, h.lng, (s['lat'] as num).toDouble(), (s['lng'] as num).toDouble()));
}
