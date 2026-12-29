import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A rua do guia, a mesma do site (central/_guia_rua.php): cada loja da cidade vira uma fachada com o nome na placa,
/// as cores dela no toldo e a vitrine acesa quando está aberta. O céu segue a hora (dia, tarde, noite), as nuvens
/// andam, a entrega passa de bicicleta. Toque na fachada abre a loja.

String streetPeriod([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  return h >= 19 || h < 6 ? 'noite' : (h >= 17 ? 'tarde' : 'dia');
}

class StreetColors {
  final Color sky1, sky2, far, walk, road, sun;
  const StreetColors(this.sky1, this.sky2, this.far, this.walk, this.road, this.sun);
  static StreetColors of(String p) => switch (p) {
        'noite' => const StreetColors(Color(0xFF141413), Color(0xFF2B221F), Color(0xFF362B27), Color(0xFF40342E), Color(0xFF241D1A), Color(0xFFF3E9D6)),
        'tarde' => const StreetColors(Color(0xFFFAF9F7), Color(0xFFFAD9C0), Color(0xFFF0C3A5), Color(0xFFE6D2C1), Color(0xFFCDB5A3), Color(0xFFEE8A52)),
        _ => const StreetColors(Color(0xFFFAF9F7), Color(0xFFF8EADB), Color(0xFFEFDFCD), Color(0xFFE6DBCD), Color(0xFFCFC2B3), Color(0xFFF6C36B)),
      };
}

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
Color _c(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));
Color _mix(Color a, Color b, double pa) => Color.lerp(b, a, pa)!;
Color _dim(Color c, bool night, [double k = .5]) {
  if (!night) return c;
  final hsl = HSLColor.fromColor(c);
  final s = hsl.withSaturation((hsl.saturation * .85).clamp(0, 1)).toColor();
  return Color.from(alpha: 1, red: s.r * k, green: s.g * k, blue: s.b * k);
}

String _n(num v) => (v is int || v == v.roundToDouble()) ? v.round().toString() : v.toStringAsFixed(1);

/// Nome na placa: uma linha quando cabe em letra boa; senão duas, cortadas onde as duas ficam parecidas.
(List<String>, double) signLines(String name) {
  name = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  double size(String t) => 180 / math.max(1, t.length) / .55;
  if (size(name) >= 17.5 || !name.contains(' ')) return ([name], math.min(21, size(name)));
  final w = name.split(' ');
  var best = [name, ''];
  var min = 1 << 30;
  for (var k = 1; k < w.length; k++) {
    final a = w.sublist(0, k).join(' '), b = w.sublist(k).join(' ');
    final m = math.max(a.length, b.length) + (w[k - 1].length < 3 ? 2 : 0);
    if (m < min) {
      min = m;
      best = [a, b];
    }
  }
  return (best, math.min(17.5, size(best[0].length > best[1].length ? best[0] : best[1])));
}

String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// Uma fachada (260 × 320). [p]/[s] = cores da loja, [i] varia o prédio e a parede, [mark] = símbolo do ramo (100 × 100).
String facadeSvg({required String name, required Color p, required Color s, required int i, required String mark, required bool night, required bool open}) {
  const walls = ['#F3E1CB', '#E6CBB4', '#F1D8C6', '#DDE0D0', '#EBDCC0', '#E8D3CC'];
  final w0 = _c(walls[i % 6]);
  String col(Color c, [double k = .5]) => _hex(_dim(c, night, k));
  final wall = col(w0), wall2 = col(_mix(w0, _c('#7a5a40'), .88)), trim = col(_mix(w0, _c('#7a5a40'), .70)), trim2 = col(_mix(w0, _c('#7a5a40'), .84));
  final roof2 = col(_mix(w0, _c('#6b4630'), .56)), disc = col(_mix(w0, Colors.white, .45)), bars = col(_mix(w0, _c('#6b4630'), .60));
  final frame = _hex(_mix(p, _c('#1d1410'), .72)), kick = _hex(_mix(p, _c('#1d1410'), .86));
  final on = p.computeLuminance() > .35 ? '#1D1A17' : '#FFFFFF';
  final leaf = col(_c('#6F8F63'), .58), box = col(_c('#B9714E'), .58), step = col(_c('#B9AA9A'), .58), aw2 = col(Colors.white, .58);
  final winOff = night ? '#56606A' : '#C9D3D2', winOn = night ? '#FFF0C4' : '#C9D3D2';
  String win(int x, int y, int ww, int hh, bool lit) =>
      '<rect x="$x" y="$y" width="$ww" height="$hh" rx="3" fill="${lit ? winOn : winOff}" stroke="#FFFFFF" stroke-width="3"/>'
      '<path d="M${_n(x + ww / 2)} ${y}v${hh}M$x ${_n(y + hh * .42)}h$ww" fill="none" stroke="#FFFFFF" stroke-width="2.5"/>'
      '<path fill="$trim" d="M${x - 4} ${y + hh}h${ww + 8}v5H${x - 4}Z"/>';
  String flowers(int x, int y, int ww) {
    var o = '<path fill="$leaf" d="M$x ${y}q${_n(ww * .1)}-12 ${_n(ww * .25)}-7 ${_n(ww * .12)}-9 ${_n(ww * .28)}-4 ${_n(ww * .16)}-7 ${_n(ww * .25)}-1 ${_n(ww * .14)} 1 ${_n(ww * .22)} 12Z"/>';
    const f = [.16, .42, .68, .88];
    for (var k = 0; k < 4; k++) {
      o += '<circle fill="${k % 2 == 0 ? col(_c('#E8936F'), .58) : col(_c('#F3D9C9'), .58)}" cx="${_n(x + ww * f[k])}" cy="${y - 6 - k % 2 * 2}" r="3"/>';
    }
    return '$o<path fill="$box" d="M${x - 2} ${y}h${ww + 4}l-3 9H${x + 1}Z"/>';
  }

  final b = switch (i % 4) {
    0 => '<path fill="$wall2" d="M72 86c10-40 106-40 116 0Z"/><path fill="$wall" d="M8 92h244v228H8Z"/><path fill="$trim" d="M0 82h260v13H0Z"/><path fill="$trim2" d="M8 95h244v5H8Z"/><circle fill="$disc" cx="130" cy="69" r="10"/>',
    1 => '<path fill="$trim" d="M-2 104 130 26l132 78Z"/><path fill="$roof2" d="M-2 104 130 26l132 78h-14L130 38 12 104Z"/><path fill="$wall" d="M10 104h240v216H10Z"/><path fill="$trim2" d="M10 104h240v6H10Z"/><circle fill="$disc" cx="130" cy="78" r="13"/><path d="M130 65v26M117 78h26" fill="none" stroke="$bars" stroke-width="2.5"/>',
    2 => '<path fill="$wall" d="M8 32h244v288H8Z"/><path fill="$trim" d="M0 20h260v14H0Z"/><path fill="$trim2" d="M8 34h244v5H8Z"/>${win(34, 56, 42, 54, true)}${win(109, 56, 42, 54, false)}${win(184, 56, 42, 54, true)}${flowers(109, 118, 42)}',
    _ => '<path fill="$wall2" d="M20 48c0-18 18-28 40-28h140c22 0 40 10 40 28Z"/><path fill="$wall" d="M8 48h244v272H8Z"/><path fill="$trim" d="M0 42h260v10H0Z"/>${win(50, 66, 52, 50, false)}${win(158, 66, 52, 50, true)}${flowers(50, 122, 52)}${flowers(158, 122, 52)}',
  };
  final (lines, fs) = signLines(name);
  final two = lines.length > 1;
  final y0 = two ? 125 : 137;
  final cy = (y0 + 173) / 2;
  final lx = i % 4 == 3 ? [40, 220] : [78, 182];
  final lit = !night || open;
  final glass = lit ? 'url(#g)' : '#4A3E37';
  final sb = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 260 320"><defs>'
      '<clipPath id="c"><path d="M26 210h142v94H26Z"/></clipPath>'
      '<linearGradient id="m" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE3A6" stop-opacity=".62"/><stop offset="1" stop-color="#FFE3A6" stop-opacity=".04"/></linearGradient>'
      '<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF4DF"/><stop offset="1" stop-color="#FFDFAC"/></linearGradient></defs>');
  sb.write(b);
  // vitrine: luz, prateleiras, o símbolo do ramo e as caixinhas no balcão
  sb.write('<path fill="$frame" d="M20 204h154v106H20Z"/><g clip-path="url(#c)"><path fill="$glass" d="M26 210h142v94H26Z"/>');
  sb.write('<path fill="#C98F5E" d="M26 243h38v4H26ZM130 243h38v4h-38Z"/>');
  sb.write('<g transform="translate(77 214) scale(.4)"><circle cx="50" cy="50" r="46" fill="#FFFFFF" fill-opacity=".7"/><path fill="${_hex(p)}" fill-rule="evenodd" transform="translate(18 18) scale(.64)" d="$mark"/></g>');
  sb.write('<path fill="#A8683C" d="M26 280h142v24H26Z"/>');
  const hs = [24, 30, 26, 32];
  final g0 = '#FFFFFF', g1 = _hex(_mix(s, Colors.white, .45)), g2 = _hex(_mix(p, Colors.white, .16));
  for (var k = 0; k < 4; k++) {
    final x = 32 + k * 34, h = hs[(k + i) % 4];
    sb.write('<rect fill="${[g0, g1, g2][(k + i) % 3]}" x="$x" y="${304 - h}" width="28" height="$h" rx="4"/>');
  }
  if (!lit) sb.write('<path fill="#2B211C" opacity=".55" d="M26 210h142v94H26Z"/>');
  sb.write('<path fill="#FFFFFF" opacity=".2" d="M44 210h18L36 304H26v-30ZM74 210h8L56 304h-8Z"/></g><path fill="$kick" d="M16 304h162v16H16Z"/>');
  // porta com a plaquinha de aberto/fechado
  sb.write('<path fill="$frame" d="M182 204h58v116h-58Z"/><path fill="$glass" d="M188 210h46v104h-46Z"/>');
  sb.write('<path fill="$frame" d="M188 210h46v104h-46Z"/><path fill="$glass" d="M191 213h40v98h-40Z"/>${lit ? '' : '<path fill="#2B211C" opacity=".4" d="M191 213h40v98h-40Z"/>'}');
  sb.write('<path fill="#FFFFFF" opacity=".2" d="M206 213h10l-17 98h-8v-10Z"/><path fill="#F1C27A" d="M225 262h3v22h-3Z"/>');
  sb.write('<path d="M197 234 211 224l14 10" fill="none" stroke="#5b4a3f" stroke-width="1.5"/><rect x="187.5" y="233" width="47" height="17" rx="4" fill="#FFFFFF"/>');
  sb.write('<path fill="$step" d="M176 314h70v6h-70Z"/>');
  // toldo de 9 gomos
  sb.write('<path fill="#2A1A13" opacity=".14" d="M14 206h232v9H14Z"/>');
  final aw = 248 / 9;
  for (var k = 0; k < 9; k++) {
    final t = 14 + k * 232 / 9;
    sb.write('<path fill="${k.isOdd ? aw2 : _hex(_dim(p, night, .8))}" d="M${_n(t)} 176h${_n(232 / 9)}L${_n(6 + (k + 1) * aw)} 206a${_n(aw / 2)} 9 0 0 1-${_n(aw)} 0Z"/>');
  }
  sb.write('<path fill="$trim" d="M10 172h240v6H10Z"/>');
  // placa com o símbolo e o nome inteiro
  sb.write('<path fill="${_hex(p)}" d="M24 ${y0}h212a6 6 0 0 1 6 6V167a6 6 0 0 1-6 6H24a6 6 0 0 1-6-6v-${161 - y0}a6 6 0 0 1 6-6Z"/>');
  if (night || open) {
    sb.write('<g fill="url(#m)">${lx.map((x) => '<path d="M${x - 7} ${y0}h14l16 ${173 - y0}h-46Z"/>').join()}</g>');
  }
  sb.write('<circle fill="#FFFFFF" cx="38" cy="${_n(cy)}" r="13.5"/><path fill="${_hex(p)}" fill-rule="evenodd" transform="translate(30 ${_n(cy - 8)}) scale(.16)" d="$mark"/>');
  for (var k = 0; k < lines.length; k++) {
    final y = cy + fs * .34 + (two ? (k - .5) * fs * 1.12 : 0);
    sb.write('<text x="146" y="${_n(y)}" text-anchor="middle" font-family="Fraunces" font-weight="600" font-size="${_n(fs)}" fill="$on">${_esc(lines[k])}</text>');
  }
  sb.write('<g transform="translate(0 ${y0 - 137})">');
  for (final x in lx) {
    sb.write('<path d="M$x 126v8" stroke="${night ? '#6d5d52' : '#3a2c24'}" stroke-width="2"/><path fill="${night ? '#FFE3A6' : '#3a2c24'}" d="M${x - 8} 137c0-6 4-9 8-9s8 3 8 9Z"/>');
  }
  sb.write('</g>');
  sb.write('<path fill="$leaf" d="M247 296c-9-5-11-16-6-24 6 5 9 13 6 24ZM249 296c-4-10-1-20 6-25 4 9 2 19-6 25ZM248 297c-1-12 0-22 1-30 5 8 5 20-1 30Z"/><path fill="$box" d="M238 296h20l-3 24h-14Z"/></svg>');
  return sb.toString();
}

/// Plaquinha da porta (texto à parte para usar a fonte do app).
String _tagText(bool open) => open ? 'Aberto' : 'Fechado';

String propSvg(String k, bool night, [int i = 0]) {
  String col(String h, [double kk = .58]) => _hex(_dim(_c(h), night, kk));
  switch (k) {
    case 'arvore':
      return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 320"><path fill="${col('#8A6549')}" d="M44 320c2-40 1-70-2-96h12c-3 30-3 60 0 96Z"/>'
          '<g fill="${col('#7F9E70')}"><circle cx="48" cy="196" r="38"/><circle cx="26" cy="216" r="24"/><circle cx="70" cy="214" r="26"/></g>'
          '<g fill="${col('#92AF83')}"><circle cx="38" cy="186" r="12"/><circle cx="60" cy="204" r="9"/></g></svg>';
    case 'poste':
      final post = night ? '#6d5d52' : '#54463D';
      return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 60 320"><path fill="$post" d="M28 320V160h4v160ZM22 320h16v-8H22Z"/><path fill="$post" d="M30 162c0-14 8-20 18-20v4c-8 0-14 4-14 16Z"/>'
          '${night ? '<circle fill="#FFE3A6" opacity=".22" cx="49" cy="154" r="34"/>' : ''}<path fill="$post" d="M40 146h18l-4-8H44Z"/><path fill="#FFE3A6" d="M42 146h14a7 7 0 0 1-14 0Z"/></svg>';
    default: // casa
      final w0 = _c(['#EAD9C6', '#E3DCCB', '#EBD5C4'][i % 3]);
      final wall = _hex(_dim(w0, night)), trim = _hex(_dim(_mix(w0, _c('#7a5a40'), .70), night)), chim = _hex(_dim(_mix(w0, _c('#6b4630'), .56), night));
      final door = _hex(_dim(_mix(w0, _c('#6b3f2b'), .34), night));
      final wo = night ? '#56606A' : '#C9D3D2', wl = night ? '#FFF0C4' : '#C9D3D2';
      String w(int x, int y, bool on) => '<rect x="$x" y="$y" width="26" height="34" rx="2.5" fill="${on ? wl : wo}" stroke="#FFFFFF" stroke-width="3"/><path d="M${x + 13} ${y}v34M$x ${y + 14}h26" fill="none" stroke="#FFFFFF" stroke-width="2.5"/>';
      return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 170 320"><path fill="$trim" d="M0 176 85 118l85 58Z"/><path fill="$chim" d="M122 118h16v36h-16Z"/><path fill="$wall" d="M12 176h146v144H12Z"/>'
          '${w(32, 202, true)}${w(112, 202, false)}<path fill="$door" d="M66 246a19 19 0 0 1 38 0v74H66Z"/><circle cx="97" cy="284" r="2" fill="#F1C27A"/>'
          '<path fill="${col('#6F8F63')}" d="M14 320c-4-16 6-26 14-20 4-10 18-8 20 2 8 0 10 12 6 18ZM112 320c-4-14 6-22 14-17 6-8 18-4 18 4 8 2 8 10 4 13Z"/></svg>';
  }
}

String _far(Color c) {
  final sb = StringBuffer();
  var x = 0;
  const b = [[70, 92], [54, 128], [88, 74], [46, 150], [96, 100], [60, 66], [78, 134], [50, 96], [104, 80], [44, 142], [84, 106], [62, 70], [90, 120], [56, 90], [98, 64], [48, 136], [80, 98], [66, 76]];
  for (var k = 0; k < b.length; k++) {
    final w = b[k][0], h = b[k][1], y = 180 - h;
    sb.write(k % 3 == 1 ? 'M$x 180V${y}l${w / 2}-20 ${w / 2} 20V180Z' : 'M$x 180V${y}h${w}V180Z');
    x += w + 6;
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1300 180" preserveAspectRatio="xMidYMax slice"><path fill="${_hex(c)}" d="$sb"/></svg>';
}

const _cloud = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 50"><path fill="#FFFFFF" d="M22 46a18 18 0 0 1 2-36 28 28 0 0 1 52-4 22 22 0 0 1 34 12 15 15 0 0 1 4 28Z"/></svg>';

String _rider(bool night) {
  final wc = night ? '#a08f82' : '#3a2c24';
  String wheel(int x) => '<circle cx="$x" cy="76" r="17" fill="none" stroke="$wc" stroke-width="3.5"/>';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 130 96">${wheel(28)}${wheel(100)}'
      '<path d="M28 76 46 50h36L62 76H28M82 50l18 26M62 76 46 50M82 50l-3-10h9" fill="none" stroke="#D97757" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M52 44 66 58l-6 20" fill="none" stroke="#22303d" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/><path fill="#F6E3DA" d="M46 46c-2-10 4-24 14-26 8-1 12 5 11 11l-9 17Z"/>'
      '<path d="M52 45l18 6-3 24" fill="none" stroke="#2d3b4a" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/><path d="M64 78h9" fill="none" stroke="$wc" stroke-width="4" stroke-linecap="round"/>'
      '<path d="M64 27 74 38l12 2" fill="none" stroke="#D99A6C" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path fill="#D99A6C" d="M62 10a8 8 0 0 1 16 0v5a8 8 0 0 1-16 0Z"/><path fill="#D97757" d="M59 11a11 10 0 0 1 21-3l3 3Z"/>'
      '<rect x="16" y="14" width="30" height="30" rx="5" fill="#141413"/><g transform="translate(23 21) scale(.165)"><path fill="#D97757" d="M50 4C62 20 80 38 80 60C80 80 66 96 50 96C34 96 20 82 20 63C20 50 27 41 33 34C34 42 37 47 41 50C40 34 43 18 50 4Z"/></g></svg>';
}

String _spokes() => '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 34 34"><path d="M17 0v34M0 17h34M5 5l24 24M29 5 5 29" fill="none" stroke="#3a2c24" stroke-width="1" opacity=".5"/></svg>';

class StreetShop {
  final String slug, name, mark;
  final Color color, accent;
  final bool open;
  const StreetShop({required this.slug, required this.name, required this.mark, required this.color, required this.accent, required this.open});
}

/// A rua com as lojas. Altura fixa; rola de lado quando não cabe.
class StreetView extends StatefulWidget {
  final List<StreetShop> shops;
  final double height;
  final String period;
  final void Function(StreetShop s)? onTap;
  final Widget? overlay;
  const StreetView({super.key, required this.shops, this.height = 250, required this.period, this.onTap, this.overlay});

  @override
  State<StreetView> createState() => _StreetViewState();
}

class _StreetViewState extends State<StreetView> with SingleTickerProviderStateMixin {
  late final Ticker _t;
  final _now = ValueNotifier<double>(0);
  final _sw = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    _t = createTicker((_) => _now.value = _sw.elapsedMilliseconds / 1000)..start();
  }

  @override
  void dispose() {
    _t.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _t.muted = still;
    final night = widget.period == 'noite';
    final c = StreetColors.of(widget.period);
    const road = 34.0, walk = 10.0;
    final fh = widget.height - road - walk - 18; // altura da fachada
    final fw = fh * 260 / 320;
    final items = <Widget>[];
    void prop(String k, double vw, [int i = 0]) => items.add(SizedBox(width: fh * vw / 320, height: fh, child: SvgPicture.string(propSvg(k, night, i), fit: BoxFit.fill)));
    prop('arvore', 96);
    const between = ['poste', '', 'arvore', '', 'casa', ''];
    for (var i = 0; i < widget.shops.length; i++) {
      final s = widget.shops[i];
      items.add(_Shop(shop: s, i: i, w: fw, h: fh, night: night, now: _now, onTap: widget.onTap));
      final b = between[i % 6];
      if (b.isNotEmpty) prop(b, b == 'poste' ? 60 : (b == 'casa' ? 170 : 96), i);
    }
    prop('casa', 170, 1);
    prop('arvore', 96);
    prop('poste', 60);
    prop('casa', 170, 2);
    return SizedBox(
      height: widget.height,
      child: ClipRect(
        child: Stack(children: [
          Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.sky1, c.sky2], stops: const [.3, 1]))),
          ),
          // sol (ou lua) e nuvens
          Positioned(
            right: 28,
            top: widget.period == 'tarde' ? widget.height * .32 : 18,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.sun,
                boxShadow: night ? [BoxShadow(color: c.sun.withValues(alpha: .25), blurRadius: 24, spreadRadius: 4)] : null,
              ),
            ),
          ),
          ValueListenableBuilder<double>(
            valueListenable: _now,
            builder: (context, t, _) => LayoutBuilder(builder: (context, box) {
              final W = box.maxWidth;
              double cx(double speed, double off) => ((t + off) / speed % 1) * (W + 300) - 150;
              final op = night ? .06 : (widget.period == 'tarde' ? .6 : .85);
              return Stack(children: [
                Positioned(left: cx(70, 30), top: 14, child: Opacity(opacity: op, child: SvgPicture.string(_cloud, width: 130))),
                Positioned(left: cx(95, 60), top: 42, child: Opacity(opacity: op, child: SvgPicture.string(_cloud, width: 96))),
              ]);
            }),
          ),
          Positioned(left: 0, right: 0, bottom: road + walk + 8, height: widget.height * .55, child: SvgPicture.string(_far(c.far), fit: BoxFit.cover, alignment: Alignment.bottomCenter)),
          if (widget.overlay != null) Positioned.fill(child: widget.overlay!),
          Positioned(left: 0, right: 0, bottom: road + walk, height: walk, child: ColoredBox(color: c.walk)),
          Positioned(
            left: 0,
            right: 0,
            bottom: road + walk,
            height: fh + 4,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [for (final w in items) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Align(alignment: Alignment.bottomCenter, child: w))],
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, height: road, child: _Road(color: c.road, night: night)),
          ValueListenableBuilder<double>(
            valueListenable: _now,
            builder: (context, t, _) => LayoutBuilder(builder: (context, box) {
              final W = box.maxWidth;
              final x = (t / 26 % 1) * (W + 200) - 100;
              final spin = t / 1.4 * 2 * math.pi;
              return Stack(children: [
                Positioned(
                  left: x,
                  bottom: 6,
                  width: 64,
                  child: AspectRatio(
                    aspectRatio: 130 / 96,
                    child: LayoutBuilder(builder: (context, b) {
                      final k = b.maxWidth / 130;
                      return Stack(clipBehavior: Clip.none, children: [
                        Positioned.fill(child: SvgPicture.string(_rider(night))),
                        for (final wx in [28.0, 100.0])
                          Positioned(left: (wx - 17) * k, top: (76 - 17) * k, width: 34 * k, height: 34 * k, child: Transform.rotate(angle: spin, child: SvgPicture.string(_spokes()))),
                      ]);
                    }),
                  ),
                ),
              ]);
            }),
          ),
        ]),
      ),
    );
  }
}

class _Road extends StatelessWidget {
  final Color color;
  final bool night;
  const _Road({required this.color, required this.night});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RoadPainter(color, night));
}

class _RoadPainter extends CustomPainter {
  final Color color;
  final bool night;
  _RoadPainter(this.color, this.night);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = color);
    c.drawRect(Rect.fromLTWH(0, 0, s.width, 3), Paint()..color = Colors.white.withValues(alpha: night ? .06 : .3));
    final p = Paint()..color = Colors.white.withValues(alpha: .55);
    for (double x = 0; x < s.width; x += 76) {
      c.drawRect(Rect.fromLTWH(x, s.height - 12, 34, 3), p);
    }
  }

  @override
  bool shouldRepaint(_RoadPainter o) => o.color != color;
}

class _Shop extends StatelessWidget {
  final StreetShop shop;
  final int i;
  final double w, h;
  final bool night;
  final ValueNotifier<double> now;
  final void Function(StreetShop s)? onTap;
  const _Shop({required this.shop, required this.i, required this.w, required this.h, required this.night, required this.now, this.onTap});

  @override
  Widget build(BuildContext context) {
    final svg = facadeSvg(name: shop.name, p: shop.color, s: shop.accent, i: i, mark: shop.mark, night: night, open: shop.open);
    final k = w / 260;
    return Semantics(
      button: true,
      label: '${shop.name}, ${shop.open ? 'aberta agora' : 'fechada agora'}',
      child: GestureDetector(
        onTap: onTap == null ? null : () => onTap!(shop),
        child: SizedBox(
          width: w,
          height: h,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: SvgPicture.string(svg, fit: BoxFit.fill, excludeFromSemantics: true)),
            // plaquinha da porta balançando
            ValueListenableBuilder<double>(
              valueListenable: now,
              builder: (context, t, child) {
                final a = math.sin((t + i * 1.7) / 4.5 * 2 * math.pi) * 3 * math.pi / 180;
                return Positioned(
                  left: 187.5 * k,
                  top: 233 * k,
                  width: 47 * k,
                  height: 17 * k,
                  child: Transform.rotate(angle: a, alignment: Alignment.topCenter, child: child),
                );
              },
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: Text(_tagText(shop.open),
                      style: TextStyle(fontFamily: Ac.text, fontWeight: FontWeight.w700, fontSize: 11, color: shop.open ? const Color(0xFF1D7A46) : const Color(0xFF9B3A2F))),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
