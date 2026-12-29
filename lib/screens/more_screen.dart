import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'city_picker.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  String _ver = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) => mounted ? setState(() => _ver = '${p.version} (${p.buildNumber})') : null);
  }

  static const _privacy = 'https://acendia.com.br/central/documento?d=privacidade';
  static const _terms = 'https://acendia.com.br/central/documento?d=termos';
  static const _help = 'https://acendia.com.br/central/ajuda';
  static const _sell = 'https://acendia.com.br/?utm_source=app-guia&utm_medium=app';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mais')),
      body: ListenableBuilder(
        listenable: AppState.i,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.location_city_rounded),
              title: const Text('Cidade'),
              subtitle: Text(AppState.i.city.isEmpty ? 'Todas as cidades' : AppState.i.cityName),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => pickCity(context),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.history_rounded),
              title: const Text('Apagar buscas recentes'),
              enabled: AppState.i.recent.isNotEmpty,
              onTap: () async {
                await AppState.i.clearRecent();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Buscas recentes apagadas.')));
              },
            ),
            const Divider(indent: 20, endIndent: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Card(
                color: Ac.carvao,
                child: InkWell(
                  onTap: () => openUrl(context, _sell),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const AcendiaMark(size: 44, animate: false),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tem uma loja na cidade?',
                                style: TextStyle(color: Colors.white, fontFamily: Ac.display, fontSize: 18, fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Abra a vitrine na Acendia e ela aparece aqui para quem mora perto.',
                                style: TextStyle(color: Color(0xFFD9D4CD), fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: .8)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.help_outline_rounded),
              title: const Text('Central de ajuda'),
              onTap: () => openUrl(context, _help),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacidade'),
              onTap: () => openUrl(context, _privacy),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.description_outlined),
              title: const Text('Termos de uso'),
              onTap: () => openUrl(context, _terms),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('Sobre o app'),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'Guia da cidade',
                applicationVersion: _ver,
                applicationIcon: const AcendiaMark(size: 40, animate: false),
                applicationLegalese: '© 2026 Acendia',
                children: const [
                  SizedBox(height: 12),
                  Text('As lojas do bairro com a vitrine aberta: produtos, ofertas, horário e o caminho até a porta. A compra é feita direto com a loja.'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Text(
                'O app não pede cadastro. A cidade, as favoritas e as buscas ficam só neste aparelho. A localização, quando você deixa, serve só para achar a cidade e as lojas mais perto e não sai do aparelho.',
                style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                'Versão $_ver · API ${Api.base.contains('acendia.com.br') ? '' : Api.base}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
