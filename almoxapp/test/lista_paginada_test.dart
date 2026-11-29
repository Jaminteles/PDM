import 'dart:async';

import 'package:almoxapp/componentes/rodape_lista.dart';
import 'package:almoxapp/lista_paginada.dart';
import 'package:almoxapp/servicos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Back-end de mentira com [total] registros; anota cada página pedida.
BuscarPagina servidorFalso(int total, List<int?> pedidos) {
  return (ultimoId, tamanho, filtro) async {
    pedidos.add(ultimoId);
    int inicio = (ultimoId ?? 0) + 1;
    return [
      for (int id = inicio; id < inicio + tamanho && id <= total; id = id + 1)
        {'_id': id},
    ];
  };
}

void main() {
  test('busca página por página até o fim, sem repetir', () async {
    List<int?> pedidos = [];
    ListaPaginada lista = ListaPaginada(servidorFalso(25, pedidos));

    for (int vez = 0; vez < 5; vez = vez + 1) {
      await lista.carregarMais();
    }

    expect(pedidos, [null, 10, 20]);
    expect(lista.itens.length, 25);
    expect(lista.temMais, false);
  });

  test('resposta antiga é descartada quando o filtro muda', () async {
    Map<String, Completer<List<dynamic>>> respostas = {
      '': Completer(),
      'b': Completer(),
    };
    ListaPaginada lista =
        ListaPaginada((ultimoId, tamanho, filtro) => respostas[filtro]!.future);

    Future<void> antiga = lista.carregarMais();
    Future<void> nova = lista.recarregar(filtro: 'b');
    respostas['b']!.complete([
      {'_id': 2},
    ]);
    await nova;
    respostas['']!.complete([
      {'_id': 1},
    ]);
    await antiga;

    expect(lista.itens, [
      {'_id': 2},
    ]);
  });

  test('erro preserva o que já foi carregado e permite tentar de novo',
      () async {
    bool foraDoAr = false;
    BuscarPagina servidor = servidorFalso(15, []);
    ListaPaginada lista = ListaPaginada((ultimoId, tamanho, filtro) {
      if (foraDoAr) {
        throw const ServicoException('fora do ar');
      }
      return servidor(ultimoId, tamanho, filtro);
    });

    await lista.carregarMais();
    foraDoAr = true;
    await lista.carregarMais();
    expect(lista.erro, 'fora do ar');
    expect(lista.itens.length, 10);

    foraDoAr = false;
    await lista.carregarMais();
    expect(lista.erro, null);
    expect(lista.itens.length, 15);
  });

  testWidgets('só busca a próxima página quando a rolagem chega ao fim',
      (testador) async {
    List<int?> pedidos = [];
    ListaPaginada lista = ListaPaginada(servidorFalso(35, pedidos));

    await testador.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: lista,
          builder: (context, _) => ListView.builder(
            itemCount: lista.itens.length + 1,
            itemBuilder: (context, indice) => indice == lista.itens.length
                ? RodapeLista(lista, mensagemVazia: 'Nada.')
                : SizedBox(height: 150, child: Text('item $indice')),
          ),
        ),
      ),
    ));
    await testador.pump();
    await testador.pump();
    expect(pedidos, [null]);

    await testador.drag(find.byType(ListView), const Offset(0, -900));
    await testador.pump();
    await testador.pump();
    expect(pedidos, [null, 10]);
  });
}
