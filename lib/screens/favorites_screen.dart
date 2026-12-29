import 'package:material_ui/material_ui.dart';

import '../account.dart';
import '../art/cenas.g.dart';
import '../state.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';

/// Lojas salvas neste aparelho. Abrem mesmo sem internet (o cartão fica guardado).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: const Text('Favoritas')),
      body: ListenableBuilder(
        listenable: Listenable.merge([AppState.i, Account.i]),
        builder: (context, _) {
          final list = AppState.i.favs.values.toList();
          if (list.isEmpty) {
            return EmptyState(
              scene: czLojas,
              title: 'Um gancho para cada loja',
              text: Account.i.signedIn
                  ? 'Toque no coração de uma loja para pendurar a chave dela aqui. Ela fica na sua conta e abre até sem internet.'
                  : 'Toque no coração de uma loja para pendurar a chave dela aqui. Ela abre até sem internet. Com a conta, vai junto para qualquer aparelho.',
              action: Account.i.signedIn ? null : 'Entrar na conta',
              onAction: () => openAuth(context),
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
