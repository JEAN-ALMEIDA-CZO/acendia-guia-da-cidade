import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../art/icons.g.dart';
import '../art/scene.dart';
import '../theme.dart';
import 'common.dart';

/// Peças da identidade da Acendia no app, as mesmas da Central do cliente: ícones de linha com a chama-folha,
/// o lettering "acendia", as aberturas cor de pêssego com a cena em cima do rodapé e o menu de baixo próprio.

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Ícone de linha da Acendia (includes/icones.php do site): traço na cor do texto e a chama-folha na cor de destaque.
class AcIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  final Color? mark;
  const AcIcon(this.name, {super.key, this.size = 24, this.color, this.mark});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    final m = mark ?? c;
    final svg = (acIconSvg[name] ?? acIconSvg['info']!).replaceAll('{{c}}', _hex(c)).replaceAll('{{m}}', _hex(m));
    return SvgPicture.string(svg, width: size, height: size, excludeFromSemantics: true);
  }
}

/// "acendia" em curvas (assets/brand do site).
class AcWordmark extends StatelessWidget {
  final double height;
  final bool light;
  const AcWordmark({super.key, this.height = 22, this.light = false});
  @override
  Widget build(BuildContext context) {
    final dark = light || Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: 'acendia',
      child: SvgPicture.asset(dark ? 'assets/brand/acendia-logo-claro.svg' : 'assets/brand/acendia-logo.svg', height: height, excludeFromSemantics: true),
    );
  }
}

/// O balcão (520 × 640) tem céu vazio em cima e o pé do balcão embaixo: num cartão, só o meio.
Rect? sceneCrop(SceneDef s) => s.h > s.w ? const Rect.fromLTRB(0, 112, 520, 560) : null;

/// Cores da Central do cliente.
class Cz {
  static const peach = Color(0xFFF9E7DC);
  static const floor = Color(0xFFE5BFA8);
  static const ink2 = Color(0xFF5F5048);
  static const night = Color(0xFF1F1E1D);
  static const nightFloor = Color(0xFF2E2622);
}

/// Abertura de tela no jeito da Central: parede cor de pêssego, rodapé e a cena que se mexe em cima dele.
class HeroCard extends StatelessWidget {
  final String title;
  final String? text;
  final Widget? lead;
  final List<Widget> actions;
  final SceneDef? scene;
  final Widget? art;
  final Map<String, String> vars;
  final Set<String> state;
  final bool dark;
  final double artMax;
  const HeroCard({
    super.key,
    required this.title,
    this.text,
    this.lead,
    this.actions = const [],
    this.scene,
    this.art,
    this.vars = const {},
    this.state = const {},
    this.dark = false,
    this.artMax = 420,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = dark || Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Cz.night : Cz.peach;
    final floor = isDark ? Cz.nightFloor : Cz.floor;
    final ink = isDark ? Colors.white : Ac.carvao;
    final ink2 = isDark ? const Color(0xFFCFC6BD) : Cz.ink2;
    final pic = art ?? (scene != null ? SceneView(scene!, vars: vars, state: state, crop: sceneCrop(scene!)) : null);
    final tx = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lead != null) ...[lead!, const SizedBox(height: 10)],
        Text(title, style: TextStyle(fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: 28, height: 1.08, letterSpacing: -.6, color: ink)),
        if (text != null) ...[
          const SizedBox(height: 8),
          Text(text!, style: TextStyle(fontSize: 15, height: 1.45, color: ink2)),
        ],
        if (actions.isNotEmpty) ...[const SizedBox(height: 16), Wrap(spacing: 10, runSpacing: 10, children: actions)],
      ],
    );
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 640 && pic != null;
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(
          color: bg,
          child: Stack(children: [
            Positioned(left: 0, right: 0, bottom: 0, height: 16, child: DecoratedBox(decoration: BoxDecoration(color: floor, border: Border(top: BorderSide(color: Colors.white.withValues(alpha: isDark ? .06 : .38), width: 3))))),
            if (wide)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 24, 0),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(0, 28, 0, 42), child: tx)),
                  const SizedBox(width: 24),
                  ConstrainedBox(constraints: BoxConstraints(maxWidth: artMax), child: Padding(padding: const EdgeInsets.only(top: 10, bottom: 13), child: pic)),
                ]),
              )
            else
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: EdgeInsets.fromLTRB(22, 24, 22, pic == null ? 40 : 6), child: tx),
                if (pic != null) Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 13), child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: artMax), child: pic))),
              ]),
          ]),
        ),
      );
    });
  }
}

/// Estado vazio: o desenho do assunto em cima, texto no meio, ação embaixo.
class SceneEmpty extends StatelessWidget {
  final SceneDef scene;
  final String title;
  final String? text;
  final Widget? action;
  final Set<String> state;
  final double maxArt;
  const SceneEmpty({super.key, required this.scene, required this.title, this.text, this.action, this.state = const {}, this.maxArt = 360});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ConstrainedBox(constraints: BoxConstraints(maxWidth: maxArt), child: SceneView(scene, state: state, crop: sceneCrop(scene))),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
            if (text != null) ...[
              const SizedBox(height: 8),
              Text(text!, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, height: 1.45)),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ]),
        ),
      ),
    );
  }
}

/// Item do menu de baixo (e do trilho do lado no tablet e no Mac).
class NavItem {
  final String icon;
  final String label;
  final int badge;
  const NavItem(this.icon, this.label, {this.badge = 0});
}

class _NavIcon extends StatelessWidget {
  final NavItem item;
  final bool on;
  const _NavIcon(this.item, this.on);
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final idle = dark ? const Color(0xFFBDB6AE) : const Color(0xFF54504A);
    return Stack(clipBehavior: Clip.none, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: on ? 56 : 44,
        height: 32,
        decoration: BoxDecoration(color: on ? (dark ? const Color(0xFF3B2A22) : Ac.brilho) : Colors.transparent, borderRadius: BorderRadius.circular(16)),
        alignment: Alignment.center,
        child: AnimatedScale(
          scale: on ? 1.06 : 1,
          duration: const Duration(milliseconds: 260),
          child: AcIcon(item.icon, size: 24, color: on ? (dark ? Ac.chama : Ac.brasa) : idle, mark: on ? Ac.chama : idle),
        ),
      ),
      if (item.badge > 0)
        Positioned(
          right: on ? 6 : 2,
          top: -3,
          child: Container(
            constraints: const BoxConstraints(minWidth: 18),
            height: 18,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(color: Ac.brasa, borderRadius: BorderRadius.circular(9), border: Border.all(color: dark ? Ac.fuligem : Colors.white, width: 2)),
            alignment: Alignment.center,
            child: Text(item.badge > 9 ? '9+' : '${item.badge}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, height: 1)),
          ),
        ),
    ]);
  }
}

/// Menu de baixo da Acendia: ícones de linha com a chama, a aba ativa em brasa num fundo claro.
class AcNavBar extends StatelessWidget {
  final int index;
  final List<NavItem> items;
  final ValueChanged<int> onTap;
  const AcNavBar({super.key, required this.index, required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? Ac.fuligem : Colors.white,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: dark ? const Color(0xFF2C2A28) : Ac.linha))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (var k = 0; k < items.length; k++)
                Expanded(
                  child: Semantics(
                    selected: k == index,
                    button: true,
                    label: items[k].badge > 0 ? '${items[k].label}, ${items[k].badge} novos' : items[k].label,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => onTap(k),
                      radius: 36,
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        _NavIcon(items[k], k == index),
                        const SizedBox(height: 4),
                        Text(items[k].label,
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: k == index ? FontWeight.w700 : FontWeight.w500,
                                color: k == index ? (dark ? Ac.chama : Ac.brasa) : (dark ? const Color(0xFFBDB6AE) : const Color(0xFF54504A)))),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Trilho do lado (tablet e Mac): o logo em cima e as abas em coluna.
class AcRail extends StatelessWidget {
  final int index;
  final List<NavItem> items;
  final ValueChanged<int> onTap;
  const AcRail({super.key, required this.index, required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? Ac.fuligem : Colors.white,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(right: BorderSide(color: dark ? const Color(0xFF2C2A28) : Ac.linha))),
        child: SafeArea(
          right: false,
          child: SizedBox(
            width: 104,
            child: Column(children: [
              const SizedBox(height: 22),
              const AcendiaMark(size: 34, animate: true),
              const SizedBox(height: 26),
              for (var k = 0; k < items.length; k++)
                Semantics(
                  selected: k == index,
                  button: true,
                  label: items[k].label,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onTap(k),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(children: [
                        _NavIcon(items[k], k == index),
                        const SizedBox(height: 5),
                        Text(items[k].label,
                            style: TextStyle(fontSize: 12, fontWeight: k == index ? FontWeight.w700 : FontWeight.w500, color: k == index ? (dark ? Ac.chama : Ac.brasa) : null)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Bolinha com as iniciais (ou o ícone de pessoa).
class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  const Avatar(this.initials, {super.key, this.size = 36});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: Ac.carvao, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: initials.isEmpty
            ? AcIcon('user', size: size * .56, color: Colors.white, mark: Ac.chama)
            : Text(initials, style: TextStyle(color: Colors.white, fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: size * .38)),
      );
}

/// Botão redondo de ícone da barra de cima (área de toque de 44).
class TopIcon extends StatelessWidget {
  final String icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badge;
  final Color? color;
  const TopIcon(this.icon, {super.key, required this.tooltip, required this.onTap, this.badge = 0, this.color});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: badge > 0 ? '$tooltip, $badge novos' : tooltip,
          excludeSemantics: true,
          child: InkResponse(
            onTap: onTap,
            radius: 24,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                AcIcon(icon, size: 24, color: color, mark: Ac.chama),
                if (badge > 0)
                  Positioned(
                    right: 6,
                    top: 7,
                    child: Container(width: 9, height: 9, decoration: BoxDecoration(color: Ac.brasa, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5))),
                  ),
              ]),
            ),
          ),
        ),
      );
}

/// Aviso que desce do topo (com as iniciais), como o toast das telas de entrar do site.
void topToast(BuildContext context, String text, {String initials = ''}) {
  final ov = Overlay.maybeOf(context, rootOverlay: true);
  if (ov == null) return;
  late OverlayEntry e;
  e = OverlayEntry(builder: (_) => _Toast(text: text, initials: initials, onDone: () => e.remove()));
  ov.insert(e);
  HapticFeedback.lightImpact();
}

class _Toast extends StatefulWidget {
  final String text, initials;
  final VoidCallback onDone;
  const _Toast({required this.text, required this.initials, required this.onDone});
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  @override
  void initState() {
    super.initState();
    _c.forward();
    Timer(const Duration(milliseconds: 3200), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: const Cubic(.22, .8, .24, 1));
    return Positioned(
      left: 16,
      right: 16,
      top: 0,
      child: SafeArea(
        child: FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -.6), end: Offset.zero).animate(a),
            child: Center(
              child: Material(
                color: Ac.carvao,
                elevation: 8,
                borderRadius: BorderRadius.circular(40),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Avatar(widget.initials, size: 30),
                    const SizedBox(width: 10),
                    Flexible(child: Text(widget.text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A luz que sai da luminária e toma a tela quando a entrada dá certo; vira o carregamento com a chama.
class LightFlood extends StatefulWidget {
  final Offset from;
  final VoidCallback onDone;
  const LightFlood({super.key, required this.from, required this.onDone});
  @override
  State<LightFlood> createState() => _LightFloodState();
}

class _LightFloodState extends State<LightFlood> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  static const _msgs = ['Levantando a porta de enrolar', 'Acendendo as luzes da vitrine', 'Conferindo o caixa de ontem'];

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final grow = const Cubic(.45, .03, .4, 1).transform((t / .46).clamp(0, 1));
          final veil = Curves.easeOut.transform(((t - .3) / .2).clamp(0, 1));
          final far = size.longestSide * 1.4;
          final r = 30 + (far - 30) * grow;
          return Stack(children: [
            Positioned(
              left: widget.from.dx - r,
              top: widget.from.dy - r,
              width: r * 2,
              height: r * 2,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Color(0xFFFFF4DF), Color(0xFFFFF4DF), Color(0xFFFFDDAE), Color(0x00FFDDAE)], stops: [0, .58, .8, 1]),
                ),
              ),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: veil,
                child: ColoredBox(
                  color: Ac.papel,
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const AcendiaMark(size: 84),
                      const SizedBox(height: 18),
                      Text(_msgs[(t * 2.2).floor() % _msgs.length], style: const TextStyle(fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: 18, color: Ac.carvao)),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: 160,
                        height: 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(value: ((t - .4) / .6).clamp(0, 1), color: Ac.chama, backgroundColor: const Color(0xFFEADFD6)),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
