import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'api.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/more_screen.dart';
import 'screens/offers_screen.dart';
import 'screens/onboarding.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/common.dart';

/// Endereços das lojas de app para o aviso de versão nova (o id da App Store entra depois da primeira publicação).
const appStoreId = String.fromEnvironment('APPSTORE_ID');
const playUrl = 'https://play.google.com/store/apps/details?id=br.com.acendia.guia';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppState.i.load();
  runApp(const GuiaApp());
}

class GuiaApp extends StatelessWidget {
  const GuiaApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guia da cidade',
      debugShowCheckedModeBanner: false,
      theme: acTheme(Brightness.light),
      darkTheme: acTheme(Brightness.dark),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Root(),
    );
  }
}

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  late bool _onb = AppState.i.onboarded;
  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      child: _onb ? const Shell(key: ValueKey('s')) : Onboarding(key: const ValueKey('o'), onDone: () => setState(() => _onb = true)),
    );
  }
}

/// Abas: Início, Ofertas, Mapa, Favoritas e Mais. Barra embaixo no celular; trilho ao lado no tablet e no Mac.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _keys = List.generate(5, (_) => GlobalKey<NavigatorState>());
  bool _update = false;

  @override
  void initState() {
    super.initState();
    _checkVersion();
  }

  Future<void> _checkVersion() async {
    try {
      final r = await Api.i.get('cidades', maxAge: const Duration(hours: 6));
      AppState.i.setCatalog(r);
      final p = await PackageInfo.fromPlatform();
      if (mounted && versionLess(p.version, Api.i.appMin)) setState(() => _update = true);
    } catch (_) {}
  }

  void _go(int k) {
    if (k == _tab) {
      _keys[k].currentState?.popUntil((r) => r.isFirst);
    } else {
      HapticFeedback.selectionClick();
      setState(() => _tab = k);
    }
  }

  static const _dest = [
    (Icons.storefront_outlined, Icons.storefront_rounded, 'Início'),
    (Icons.local_offer_outlined, Icons.local_offer_rounded, 'Ofertas'),
    (Icons.map_outlined, Icons.map_rounded, 'Mapa'),
    (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Favoritas'),
    (Icons.menu_rounded, Icons.menu_rounded, 'Mais'),
  ];

  Widget _page(int k) => switch (k) {
    0 => HomeScreen(onOffers: () => _go(1)),
    1 => const OffersScreen(),
    2 => const MapScreen(),
    3 => const FavoritesScreen(),
    _ => const MoreScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final stack = IndexedStack(
      index: _tab,
      children: [
        for (var k = 0; k < 5; k++)
          Navigator(
            key: _keys[k],
            onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _page(k)),
          ),
      ],
    );
    final body = Column(
      children: [
        if (_update) _UpdateBar(onClose: () => setState(() => _update = false)),
        Expanded(child: stack),
      ],
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final nav = _keys[_tab].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_tab != 0) {
          setState(() => _tab = 0);
        } else {
          await SystemNavigator.pop();
        }
      },
      child: wide
          ? Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: _tab,
                    onDestinationSelected: _go,
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: AcendiaMark(size: 36, animate: false)),
                    destinations: [
                      for (final d in _dest)
                        NavigationRailDestination(
                          icon: Icon(d.$1),
                          selectedIcon: Icon(d.$2, color: Ac.brasa),
                          label: Text(d.$3),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              ),
            )
          : Scaffold(
              body: body,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: _go,
                height: 66,
                destinations: [
                  for (final d in _dest)
                    NavigationDestination(
                      icon: Icon(d.$1),
                      selectedIcon: Icon(d.$2, color: Ac.brasa),
                      label: d.$3,
                    ),
                ],
              ),
            ),
    );
  }
}

class _UpdateBar extends StatelessWidget {
  const _UpdateBar({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    final url = Platform.isAndroid
        ? playUrl
        : (appStoreId.isEmpty ? null : (Platform.isMacOS ? 'macappstore://apps.apple.com/app/id$appStoreId' : 'https://apps.apple.com/app/id$appStoreId'));
    return Material(
      color: Ac.brilho,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
          child: Row(
            children: [
              const Icon(Icons.system_update_rounded, color: Ac.brasa),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Tem uma versão nova do app. Atualize para continuar vendo as lojas certinho.', style: TextStyle(color: Ac.carvao, fontSize: 13.5)),
              ),
              if (url != null) TextButton(onPressed: () => openUrl(context, url, outside: true), child: const Text('Atualizar')),
              IconButton(
                tooltip: 'Fechar',
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, color: Ac.carvao),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
