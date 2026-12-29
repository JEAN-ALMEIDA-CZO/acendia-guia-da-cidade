import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'city_picker.dart';

/// Primeira abertura: a chama acende, uma frase sobre o que o app faz e a escolha da cidade. Só aparece uma vez.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  bool _cities = false;
  String? _err;

  Future<void> _next() async {
    setState(() => _err = null);
    try {
      AppState.i.setCatalog(await Api.i.get('cidades', maxAge: const Duration(hours: 6)));
      if (mounted) setState(() => _cities = true);
    } on ApiError catch (e) {
      if (mounted) setState(() => _err = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cities ? null : Ac.carvao,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        child: _cities
            ? SafeArea(
                key: const ValueKey('c'),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: CityList(onDone: widget.onDone),
                  ),
                ),
              )
            : SafeArea(
                key: const ValueKey('w'),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Spacer(),
                          const AcendiaMark(size: 84),
                          const SizedBox(height: 28),
                          const Text(
                            'A porta da loja\nabre aqui primeiro.',
                            style: TextStyle(color: Colors.white, fontFamily: Ac.display, fontSize: 34, height: 1.1, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Veja o que as lojas da sua cidade têm na vitrine, se estão abertas agora e o cupom da semana. A compra é com a loja, do jeito de sempre.',
                            style: TextStyle(color: Color(0xFFD9D4CD), fontSize: 16, height: 1.45),
                          ),
                          const Spacer(),
                          if (_err != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(_err!, style: const TextStyle(color: Ac.chama)),
                            ),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: Ac.brasa, foregroundColor: Colors.white, minimumSize: const Size(44, 54)),
                              onPressed: _next,
                              child: const Text('Escolher a cidade'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: TextButton(
                              onPressed: () async {
                                await AppState.i.setCity('', '');
                                widget.onDone();
                              },
                              child: const Text('Ver todas as cidades', style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
