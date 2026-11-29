import 'package:flutter/material.dart';

import '../lista_paginada.dart';

/// Último elemento de toda lista com lazy-loading. Como as listas só constroem
/// o que está perto de aparecer na tela, o rodapé ser construído significa que
/// a rolagem chegou ao fim: é a hora de buscar a próxima página.
class RodapeLista extends StatefulWidget {
  final ListaPaginada lista;
  final String mensagemVazia;

  RodapeLista(this.lista, {required this.mensagemVazia})
      // Chave nova a cada página: se o rodapé continuar visível depois da
      // carga (tela grande), o initState roda de novo e busca mais uma.
      : super(key: ValueKey('${lista.geracao}-${lista.itens.length}'));

  @override
  State<RodapeLista> createState() => _RodapeListaState();
}

class _RodapeListaState extends State<RodapeLista> {
  @override
  void initState() {
    super.initState();
    // Depois de um erro quem decide tentar de novo é o usuário, no botão.
    if (widget.lista.erro == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.lista.carregarMais();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ListaPaginada lista = widget.lista;

    if (lista.erro != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: Colors.black54),
            const SizedBox(height: 8),
            Text(lista.erro!, textAlign: TextAlign.center),
            TextButton(
              onPressed: lista.carregarMais,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
    }

    if (lista.temMais) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          lista.itens.isEmpty ? widget.mensagemVazia : 'Fim da lista',
          style: const TextStyle(color: Colors.black54),
        ),
      ),
    );
  }
}
