import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';

/// Escolha da cidade (folha que sobe de baixo). "Usar minha localização" acha a cidade do guia mais perto; a conta é feita no aparelho.
Future<void> pickCity(BuildContext context) async {
  if (AppState.i.cities.isEmpty) {
    try {
      AppState.i.setCatalog(await Api.i.get('cidades', maxAge: const Duration(hours: 6)));
    } on ApiError catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => const CityList(),
  );
}

class CityList extends StatefulWidget {
  const CityList({super.key, this.onDone});
  final VoidCallback? onDone;
  @override
  State<CityList> createState() => _CityListState();
}

class _CityListState extends State<CityList> {
  bool _finding = false;
  String? _msg;

  Future<void> _choose(String slug, String name) async {
    await AppState.i.setCity(slug, name);
    if (widget.onDone != null) {
      widget.onDone!();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _near() async {
    setState(() => (_finding = true, _msg = null));
    final h = await AppState.i.locate();
    if (!mounted) return;
    if (h == null) {
      setState(() => (_finding = false, _msg = 'Sem a localização. Escolha a cidade na lista.'));
      return;
    }
    final c = AppState.i.nearestCity(h.lat, h.lng);
    if (c == null) {
      setState(() => (_finding = false, _msg = 'Ainda não tem loja do guia perto de você. Veja as cidades que já têm.'));
      return;
    }
    await _choose(c['slug'] as String, '${c['name']}/${c['uf']}');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = AppState.i;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Text('Em qual cidade você está?', style: Theme.of(context).textTheme.headlineSmall),
        ),
        ListTile(
          leading: _finding
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))
              : const Icon(Icons.near_me_rounded, color: Ac.brasa),
          title: const Text('Usar minha localização', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(_msg ?? 'Fica só no aparelho, para achar a cidade e as lojas mais perto.'),
          onTap: _finding ? null : _near,
        ),
        const Divider(indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.public_rounded),
          title: const Text('Todas as cidades'),
          trailing: st.city.isEmpty ? const Icon(Icons.check_rounded, color: Ac.brasa) : null,
          onTap: () => _choose('', ''),
        ),
        for (final c in st.cities)
          ListTile(
            leading: const Icon(Icons.location_city_rounded),
            title: Text('${c['name']}/${c['uf']}'),
            subtitle: Text(c['n'] == 1 ? '1 loja' : '${c['n']} lojas', style: TextStyle(color: cs.onSurfaceVariant)),
            trailing: st.city == c['slug'] ? const Icon(Icons.check_rounded, color: Ac.brasa) : null,
            onTap: () => _choose(c['slug'] as String, '${c['name']}/${c['uf']}'),
          ),
      ],
    );
  }
}
