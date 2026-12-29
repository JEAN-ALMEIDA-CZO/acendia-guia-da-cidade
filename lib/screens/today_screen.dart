import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Peças para reservar no app da loja e buscar no mesmo dia (ou no próximo dia aberto).
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  ApiResult? _r;
  ApiError? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool fresh = false}) async {
    try {
      final r = await Api.i.get('hoje', q: {'cidade': AppState.i.city}, fresh: fresh, maxAge: const Duration(minutes: 1));
      if (mounted) setState(() => (_r = r, _err = null));
    } on ApiError catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _r?.list('items') ?? const [];
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Reserve e busque hoje')),
      body: _r == null
          ? (_err == null
                ? const SingleChildScrollView(child: ListSkeleton())
                : EmptyState(title: 'A lista não abriu', text: _err!.message, action: 'Tentar de novo', onAction: () => _load(fresh: true)))
          : items.isEmpty
          ? const EmptyState(title: 'Nada para hoje por enquanto', text: 'As lojas que separam peça no mesmo dia aparecem aqui assim que abrirem.')
          : RefreshIndicator(
              color: Ac.brasa,
              onRefresh: () => _load(fresh: true),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, k) {
                  if (k == 0) {
                    return Text(
                      'Você reserva no site da loja, ela separa e avisa. Paga na hora de buscar, do jeito que a loja aceita.',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    );
                  }
                  final p = items[k - 1];
                  final slot = p['slot'] as Map? ?? {};
                  return Card(
                    child: InkWell(
                      onTap: () {
                        Api.i.click(p['store'] as String, 'produto');
                        openUrl(context, p['reserve'] as String?);
                      },
                      child: Row(
                        children: [
                          SizedBox(width: 104, height: 104, child: NetImg(p['image'] as String?)),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p['name'] as String,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(p['store_name'] as String, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.schedule_rounded, size: 15, color: slot['today'] == true ? Ac.aberta : cs.onSurfaceVariant),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          (slot['text'] ?? '').toString(),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: slot['today'] == true ? Ac.aberta : cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Text(money((p['promo'] ?? p['price']) as num?), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
