import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Lojas salvas neste aparelho. Abrem mesmo sem internet (o cartão fica guardado).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: const Text('Favoritas')),
      body: ListenableBuilder(
        listenable: AppState.i,
        builder: (context, _) {
          final list = AppState.i.favs.values.toList();
          if (list.isEmpty) {
            return const EmptyState(
              art: Icon(Icons.favorite_border_rounded, size: 64, color: Ac.chama),
              title: 'Nenhuma loja salva ainda',
              text: 'Toque no coração de uma loja para guardar aqui. Ela abre até sem internet.',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: w > 1100 ? 3 : (w > 700 ? 2 : 1),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              mainAxisExtent: w > 700 ? 300 : ((w - 40) * 8 / 16 + 96),
            ),
            itemCount: list.length,
            itemBuilder: (_, k) => StoreCard(list[k], compact: w > 700),
          );
        },
      ),
    );
  }
}
