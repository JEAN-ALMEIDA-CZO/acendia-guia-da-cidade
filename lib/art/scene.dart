import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Cenas animadas: os mesmos desenhos do site (balcão das telas de entrar, aberturas da Central), separados em camadas
/// por design/cenas/gerar.py. Cada camada é um SVG do tamanho da cena inteira; o que se mexe ganha uma transformação
/// (girar, subir, piscar...) em volta do ponto de giro que o CSS do site usa. Os passos abaixo repetem os @keyframes de
/// assets/css/acesso.css e assets/css/conta-cenas.css.
///
/// Estados (as classes do site): oops (entrada que não deu certo), er:senha|codigo|espera|acesso|rede|outro (o motivo),
/// secret (digitando a senha: olhos fechados). Com "reduzir movimento" no aparelho, a cena fica parada.

class Step {
  final String name;
  final double x, y;
  final String? on;
  const Step(this.name, this.x, this.y, {this.on});
}

class SceneLayer {
  final String svg;
  final List<List<Step>> anims;
  final List<String> when;
  const SceneLayer(this.svg, {this.anims = const [], this.when = const []});
}

class SceneDef {
  final double w, h;
  final List<SceneLayer> layers;
  const SceneDef(this.w, this.h, this.layers);
}

typedef Keys = List<(double, double)>;

class Motion {
  final double dur;
  final double delay;
  final bool loop;
  final Curve curve;
  final Map<String, Keys> tracks;
  const Motion(this.dur, this.tracks, {this.delay = 0, this.loop = true, this.curve = _ease});

  double _at(Keys kf, double p) {
    if (p <= kf.first.$1) return kf.first.$2;
    for (var i = 1; i < kf.length; i++) {
      final (t1, v1) = kf[i];
      if (p <= t1) {
        final (t0, v0) = kf[i - 1];
        final u = t1 == t0 ? 1.0 : (p - t0) / (t1 - t0);
        return v0 + (v1 - v0) * curve.transform(u.clamp(0.0, 1.0));
      }
    }
    return kf.last.$2;
  }

  /// Progresso (0..1) no tempo [t] (segundos desde a referência). Antes de começar, um passo único fica no início.
  double progress(double t) {
    final x = t - delay;
    if (loop) {
      final m = x % dur;
      return (m < 0 ? m + dur : m) / dur;
    }
    return (x / dur).clamp(0.0, 1.0);
  }

  double value(String k, double p, double def) => tracks[k] == null ? def : _at(tracks[k]!, p);
}

const _ease = Cubic(0.25, 0.1, 0.25, 1); // "ease" do CSS
const _inOut = Cubic(0.42, 0, 0.58, 1);
const _back = Cubic(0.2, 0.9, 0.25, 1.25);

Keys _sw(double a, double b) => [(0, a), (.5, b), (1, a)];

/// Os passos, com o nome que o gerador escreve. Ângulos em graus; deslocamentos nas medidas do desenho.
final Map<String, Motion> motions = {
  'lamp': Motion(6.4, {'rot': _sw(-1.4, 1.4)}, curve: _inOut),
  'nod': Motion(7, {'rot': _sw(-.8, 1.2), 'ty': _sw(0, -1.5)}, curve: _inOut),
  'no': Motion(.8, {
    'tx': [(0, 0), (.15, -9), (.35, 9), (.55, -9), (.75, 9), (1, 0)],
    'rot': [(0, 0), (.15, -3), (.35, 3), (.55, -3), (.75, 3), (1, 0)],
  }, loop: false, curve: _inOut),
  'sigh': Motion(.9, {'ty': [(0, 0), (.4, -4), (1, 5)]}, delay: .5, loop: false, curve: Cubic(.22, .8, .24, 1)),
  'blink': Motion(5.2, {'sy': [(0, 1), (.955, 1), (.975, .08), (1, 1)]}, curve: Curves.linear),
  'flame': Motion(3.4, {
    'sx': [(0, 1), (.3, 1.03), (.6, .98), (1, 1)],
    'sy': [(0, 1), (.3, .98), (.6, 1.03), (1, 1)],
    'skx': [(0, 0), (.3, -1.6), (.6, 1.2), (1, 0)],
  }, curve: _inOut),
  'weak': Motion(.9, {'op': [(0, 1), (.12, .35), (.22, 1), (.34, .35), (.48, 1), (.62, .72), (1, .72)]}, loop: false, curve: Curves.linear),
  'glow': Motion(3.4, {'s': _sw(1, 1.07), 'op': _sw(1, .58)}, curve: _inOut),
  'dim': Motion(.9, {'op': [(0, 1), (.12, .16), (.22, .84), (.34, .1), (.48, .58), (.62, .32), (1, .32)]}, loop: false, curve: Curves.linear),
  'float': Motion(5.4, {'ty': _sw(0, -9)}, curve: _inOut),
  'swing': Motion(3.8, {'rot': _sw(-5, 5)}, curve: _inOut),
  'key': Motion(3.8, {'rot': _sw(-4, 4)}, delay: -.5, curve: _inOut),
  'leaf': Motion(5, {'rot': _sw(-2, 3)}, curve: _inOut),
  'letter': Motion(1, {'ty': [(0, 66), (1, 0)]}, delay: .7, loop: false, curve: Cubic(.22, .8, .24, 1)),
  'shackle': Motion(.7, {'ty': [(0, -18), (1, 0)]}, delay: 1, loop: false, curve: Cubic(.2, .9, .25, 1.3)),
  'awn': Motion(.8, {'sy': [(0, .15), (1, 1)]}, delay: .8, loop: false, curve: Cubic(.2, .9, .25, 1.2)),
  'drop': Motion(.5, {'ty': [(0, -26), (1, 0)]}, loop: false, curve: _back),
  'jam': Motion(1, {'rot': [(0, 0), (.125, -5), (.375, 5), (.5, 0), (.625, -5), (.875, 5), (1, 0)]}, delay: .5, loop: false, curve: _inOut),
  'try': Motion(1, {'ty': [(0, 0), (.225, -7), (.5, 0), (.725, -7), (1, 0)]}, delay: .5, loop: false, curve: _inOut),
  'noin': Motion(.4, {'s': [(0, 0), (1, 1)]}, delay: .35, loop: false, curve: Cubic(.2, .9, .25, 1.5)),
  'spin': Motion(5, {'rot': [(0, 0), (1, 360)]}, curve: Curves.linear),
  'plate': Motion(2.6, {'rot': [(0, 16), (.25, -11), (.5, 7), (.72, -4), (1, 0)]}, loop: false, curve: _inOut),
  'plug': Motion(1.9, {'tx': [(0, 0), (.32, 9), (.4, -3), (.6, 0), (1, 0)]}, delay: .3, curve: _inOut),
  'zap': Motion(1.9, {'op': [(0, 0), (.28, 0), (.34, 1), (.52, 1), (.62, 0), (1, 0)]}, delay: .3, curve: Curves.linear),
  // Central (conta-cenas.css)
  'bell': Motion(6, {'rot': [(0, 0), (.04, 13), (.11, -11), (.18, 9), (.25, -6), (.32, 3), (.39, -1), (.46, 0), (1, 0)]}, curve: _inOut),
  'ring': Motion(6, {'op': [(0, 0), (.06, .6), (.3, .6), (.5, 0), (1, 0)]}),
  'card': Motion(12, {'s': [(0, .3), (.05, 1), (.93, 1), (.98, .8), (1, .8)], 'op': [(0, 0), (.05, 1), (.93, 1), (.98, 0), (1, 0)], 'ty': [(0, 0), (.05, 0), (.5, -5), (.93, 0), (1, 0)]}),
  'card_b': Motion(12, {'s': [(0, .3), (.05, 1), (.93, 1), (.98, .8), (1, .8)], 'op': [(0, 0), (.05, 1), (.93, 1), (.98, 0), (1, 0)], 'ty': [(0, 0), (.05, 0), (.5, -5), (.93, 0), (1, 0)]}, delay: .5),
  'card_c': Motion(12, {'s': [(0, .3), (.05, 1), (.93, 1), (.98, .8), (1, .8)], 'op': [(0, 0), (.05, 1), (.93, 1), (.98, 0), (1, 0)], 'ty': [(0, 0), (.05, 0), (.5, -5), (.93, 0), (1, 0)]}, delay: .25),
  'card_d': Motion(12, {'s': [(0, .3), (.05, 1), (.93, 1), (.98, .8), (1, .8)], 'op': [(0, 0), (.05, 1), (.93, 1), (.98, 0), (1, 0)], 'ty': [(0, 0), (.05, 0), (.5, -5), (.93, 0), (1, 0)]}, delay: .75),
  'hang': Motion(5, {'rot': _sw(-2.6, 2.6)}, curve: _inOut),
  'hang_b': Motion(3.6, {'rot': _sw(-2.6, 2.6)}, curve: _inOut),
  'hang_c': Motion(6.2, {'rot': _sw(-2.6, 2.6)}, delay: -2, curve: _inOut),
  'hang_d': Motion(7, {'rot': _sw(-2.6, 2.6)}, delay: -3, curve: _inOut),
  'shutter': Motion(11, {'ty': [(0, -104), (.1, -104), (.45, -42), (.8, -42), (1, -104)]}, curve: Cubic(.5, 0, .3, 1)),
  'tail': Motion(3.6, {'rot': _sw(0, 16)}, curve: _inOut),
  'sway': Motion(5.6, {'rot': _sw(-3, 4)}, curve: _inOut),
  'walk': Motion(17, {'tx': [(0, -30), (1, 510)]}, delay: -6, curve: Curves.linear),
  'walkb': Motion(23, {'tx': [(0, 510), (1, -30)], 'sx': [(0, -1), (1, -1)]}, delay: -9, curve: Curves.linear),
  'bob': Motion(.55, {'ty': _sw(0, -1.6)}, curve: _inOut),
  'leg': Motion(1.1, {'rot': _sw(-20, 20)}, curve: _inOut),
  'leg_b': Motion(1.1, {'rot': _sw(-20, 20)}, delay: -.55, curve: _inOut),
  'spot': Motion(6, {'op': [(0, 1), (.02, 1), (.04, 0), (.06, 1), (1, 1)]}, delay: 1.2, curve: Curves.linear),
  'poster': Motion(1.3, {'ty': [(0, -100), (1, 0)]}, loop: false, curve: Cubic(.3, 1.1, .4, 1)),
};

/// Relógio único das cenas: duas cenas iguais lado a lado (troca de tela) ficam no mesmo passo.
final _clock = Stopwatch()..start();
double get sceneNow => _clock.elapsedMicroseconds / 1e6;

class SceneView extends StatefulWidget {
  final SceneDef def;
  final Set<String> state;
  final Map<String, String> vars;
  /// Brasas subindo da luminária (telas de entrar), no ponto do desenho.
  final Offset? embers;
  final String? semantics;
  /// Recorte do desenho (nas medidas da cena), para tirar o vazio de cima ou o pé do balcão num cartão.
  final Rect? crop;
  const SceneView(this.def, {super.key, this.state = const {}, this.vars = const {}, this.embers, this.semantics, this.crop});

  @override
  State<SceneView> createState() => _SceneViewState();
}

class _SceneViewState extends State<SceneView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(sceneNow);
  late double _inAt = sceneNow;
  double _oopsAt = -100;
  late List<Widget> _pictures;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _time.value = sceneNow)..start();
    _oopsAt = widget.state.contains('oops') ? sceneNow : -100;
    _pictures = _build();
  }

  List<Widget> _build() => [
        for (final l in widget.def.layers)
          RepaintBoundary(child: SvgPicture.string(_fill(l.svg), fit: BoxFit.fill, excludeFromSemantics: true)),
      ];

  String _fill(String s) {
    if (widget.vars.isEmpty || !s.contains('{{')) return s.replaceAll(RegExp(r'\{\{\w+\}\}'), '');
    return s.replaceAllMapped(RegExp(r'\{\{(\w+)\}\}'), (m) => _esc(widget.vars[m[1]] ?? ''));
  }

  String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

  @override
  void didUpdateWidget(SceneView old) {
    super.didUpdateWidget(old);
    if (old.def != widget.def) _inAt = sceneNow;
    if (!old.state.contains('oops') && widget.state.contains('oops')) _oopsAt = sceneNow;
    if (old.def != widget.def || old.vars.toString() != widget.vars.toString()) _pictures = _build();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  bool _visible(SceneLayer l) {
    for (final c in l.when) {
      final neg = c.startsWith('!');
      final has = widget.state.contains(neg ? c.substring(1) : c);
      if (neg == has) return false;
    }
    return true;
  }

  (Matrix4, double) _pose(SceneLayer l, double t, double k) {
    final m = Matrix4.identity();
    var op = 1.0;
    final oops = widget.state.contains('oops');
    for (final g in l.anims) {
      Step? st;
      for (final s in g) {
        if (s.on != null && oops && s.on == 'oops') st = s;
      }
      st ??= g.where((s) => s.on == null).firstOrNull;
      if (st == null) continue;
      final mo = motions[st.name];
      if (mo == null) continue;
      final ref = st.on == 'oops' ? _oopsAt : (mo.loop ? 0.0 : _inAt);
      final p = mo.progress(t - ref);
      final s = mo.value('s', p, 1);
      final ox = st.x * k, oy = st.y * k;
      final g2 = Matrix4.identity()
        ..translateByDouble(ox + mo.value('tx', p, 0) * k, oy + mo.value('ty', p, 0) * k, 0, 1)
        ..rotateZ(mo.value('rot', p, 0) * math.pi / 180)
        ..scaleByDouble(mo.value('sx', p, 1) * s, mo.value('sy', p, 1) * s, 1, 1);
      final skx = mo.value('skx', p, 0);
      if (skx != 0) g2.multiply(Matrix4.skewX(skx * math.pi / 180));
      g2.translateByDouble(-ox, -oy, 0, 1);
      m.multiply(g2);
      op *= mo.value('op', p, 1);
    }
    return (m, op.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _ticker.muted = true;
    } else {
      _ticker.muted = false;
    }
    final d = widget.def;
    return Semantics(
      label: widget.semantics,
      image: widget.semantics != null,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: (widget.crop?.width ?? d.w) / (widget.crop?.height ?? d.h),
        child: LayoutBuilder(builder: (context, box) {
          final cr = widget.crop ?? Rect.fromLTWH(0, 0, d.w, d.h);
          final k = box.maxWidth / cr.width;
          final inner = ValueListenableBuilder<double>(
            valueListenable: _time,
            builder: (context, now, _) {
              final t = still ? _inAt + 3.2 : now;
              return Stack(clipBehavior: Clip.none, children: [
                for (var i = 0; i < d.layers.length; i++)
                  Positioned.fill(child: _layer(d.layers[i], _pictures[i], t, k)),
                if (widget.embers != null && !still)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: widget.state.contains('oops') ? .25 : 1,
                        duration: const Duration(milliseconds: 400),
                        child: CustomPaint(painter: _Embers(widget.embers!, now, k)),
                      ),
                    ),
                  ),
              ]);
            },
          );
          if (widget.crop == null) return inner;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: 0,
              minHeight: 0,
              maxWidth: d.w * k,
              maxHeight: d.h * k,
              child: Transform.translate(offset: Offset(-cr.left * k, -cr.top * k), child: SizedBox(width: d.w * k, height: d.h * k, child: inner)),
            ),
          );
        }),
      ),
    );
  }

  Widget _layer(SceneLayer l, Widget pic, double t, double k) {
    final vis = _visible(l);
    final (m, op) = l.anims.isEmpty ? (Matrix4.identity(), 1.0) : _pose(l, t, k);
    Widget w = l.anims.isEmpty ? pic : Transform(transform: m, child: pic);
    if (op < 1) w = Opacity(opacity: op, child: w);
    if (l.when.isEmpty) return w;
    return AnimatedOpacity(opacity: vis ? 1 : 0, duration: const Duration(milliseconds: 280), child: w);
  }
}

/// Brasas da chama: sobem balançando e apagam. Posição calculada pelo tempo (sem estado), uma por semente.
class _Embers extends CustomPainter {
  final Offset at;
  final double t, k;
  _Embers(this.at, this.t, this.k);

  @override
  void paint(Canvas c, Size size) {
    const n = 16;
    for (var i = 0; i < n; i++) {
      final r = math.Random(i * 7919);
      final life = 2.6 + r.nextDouble() * 2.4;
      final ph = ((t + r.nextDouble() * life) % life) / life;
      final dx = (r.nextDouble() - .5) * 46 + math.sin((t + i) * (1.2 + r.nextDouble())) * 10 * ph;
      final dy = -ph * (120 + r.nextDouble() * 120);
      final a = (ph < .15 ? ph / .15 : 1 - (ph - .15) / .85).clamp(0.0, 1.0);
      final rad = (1.3 + r.nextDouble() * 2.2) * (1 - ph * .5);
      final col = Color.lerp(const Color(0xFFFFD27A), const Color(0xFFD97757), r.nextDouble())!;
      final p = Offset((at.dx + dx) * k, (at.dy + dy) * k);
      c.drawCircle(p, rad * k * 1.6, Paint()..color = col.withValues(alpha: a * .22));
      c.drawCircle(p, rad * k, Paint()..color = col.withValues(alpha: a * .9));
    }
  }

  @override
  bool shouldRepaint(_Embers o) => o.t != t || o.k != k;
}
