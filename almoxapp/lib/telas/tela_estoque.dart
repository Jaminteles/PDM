import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../componentes/card_material.dart';
import '../componentes/rodape_lista.dart';
import '../gerenciador_estado.dart';
import '../lista_paginada.dart';

/// Consulta do estoque do almoxarifado, aberta a qualquer pessoa, com filtro
/// pelo nome do material.
class TelaEstoque extends StatefulWidget {
  const TelaEstoque({super.key});

  @override
  State<TelaEstoque> createState() => _TelaEstoqueState();
}

class _TelaEstoqueState extends State<TelaEstoque> {
  final TextEditingController _controladorFiltro = TextEditingController();

  bool _filtrando = false;

  @override
  void initState() {
    super.initState();
    // O filtro fica guardado na lista e sobrevive à troca de telas.
    _controladorFiltro.text = estadoApp.materiais.filtro;
    _filtrando = estadoApp.materiais.filtro.isNotEmpty;
  }

  @override
  void dispose() {
    _controladorFiltro.dispose();
    super.dispose();
  }

  void _alternarFiltro() {
    setState(() {
      _filtrando = !_filtrando;
      _controladorFiltro.clear();
    });
    if (estadoApp.materiais.filtro.isNotEmpty) {
      estadoApp.materiais.recarregar(filtro: '');
    }
  }

  @override
  Widget build(BuildContext context) {
    // A própria tela observa o estado global: assim ela se reconstrói sozinha
    // quando o GerenciadorEstado avisa que algo mudou.
    estadoApp = context.watch<GerenciadorEstado>();
    ListaPaginada materiais = estadoApp.materiais;
    Widget rodape = RodapeLista(
      materiais,
      mensagemVazia: 'Nenhum material encontrado.',
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            estadoApp.exibirRequisicoes();
          },
        ),
        title: _filtrando
            ? TextField(
                controller: _controladorFiltro,
                autofocus: materiais.filtro.isEmpty,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Nome do material...',
                  border: InputBorder.none,
                ),
                onSubmitted: (texto) {
                  materiais.recarregar(filtro: texto.trim());
                },
              )
            : const Text('Estoque'),
        actions: [
          IconButton(
            tooltip: _filtrando ? 'Limpar filtro' : 'Filtrar',
            icon: Icon(_filtrando ? Icons.close : Icons.search),
            onPressed: _alternarFiltro,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: materiais.recarregar,
        child: materiais.itens.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [rodape],
              )
            : GridView.builder(
                key: PageStorageKey('materiais-${materiais.geracao}'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  childAspectRatio: 1.2,
                ),
                itemCount: materiais.itens.length + 1,
                itemBuilder: (context, indice) {
                  if (indice == materiais.itens.length) {
                    return rodape;
                  }
                  return CardMaterial(materiais.itens[indice]);
                },
              ),
      ),
    );
  }
}
