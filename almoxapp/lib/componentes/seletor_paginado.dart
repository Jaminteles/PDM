import 'package:flutter/material.dart';

import '../lista_paginada.dart';
import 'rodape_lista.dart';

/// Campo que abre uma lista com filtro e lazy-loading para escolher um
/// registro do back-end (obra ou material).
class SeletorPaginado extends StatelessWidget {
  final String rotulo;
  final dynamic escolhido;
  final BuscarPagina buscar;
  final String Function(dynamic) descrever;
  final void Function(dynamic) aoEscolher;

  const SeletorPaginado({
    super.key,
    required this.rotulo,
    required this.escolhido,
    required this.buscar,
    required this.descrever,
    required this.aoEscolher,
  });

  Future<void> _abrir(BuildContext context) async {
    FocusScope.of(context).unfocus();
    dynamic item = await showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _ListaSeletor(rotulo, buscar, descrever),
    );

    if (item != null) {
      aoEscolher(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        _abrir(context);
      },
      child: InputDecorator(
        isEmpty: escolhido == null,
        decoration: InputDecoration(
          hintText: rotulo,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: escolhido == null
            ? null
            : Text(descrever(escolhido), overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _ListaSeletor extends StatefulWidget {
  final String titulo;
  final BuscarPagina buscar;
  final String Function(dynamic) descrever;

  const _ListaSeletor(this.titulo, this.buscar, this.descrever);

  @override
  State<_ListaSeletor> createState() => _ListaSeletorState();
}

class _ListaSeletorState extends State<_ListaSeletor> {
  late final ListaPaginada _lista = ListaPaginada(widget.buscar);

  @override
  void dispose() {
    _lista.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                labelText: widget.titulo,
                prefixIcon: const Icon(Icons.search),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (texto) {
                _lista.recarregar(filtro: texto.trim());
              },
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _lista,
              builder: (context, _) {
                return ListView.builder(
                  itemCount: _lista.itens.length + 1,
                  itemBuilder: (context, indice) {
                    if (indice == _lista.itens.length) {
                      return RodapeLista(
                        _lista,
                        mensagemVazia: 'Nada encontrado.',
                      );
                    }
                    dynamic item = _lista.itens[indice];
                    return ListTile(
                      title: Text(widget.descrever(item)),
                      onTap: () {
                        Navigator.pop(context, item);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
