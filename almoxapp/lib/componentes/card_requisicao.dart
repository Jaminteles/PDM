import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../estilo_status.dart';
import '../gerenciador_estado.dart';

/// Linha da lista de requisições. Ao ser tocada, abre os detalhes.
class CardRequisicao extends StatelessWidget {
  final dynamic requisicao;

  const CardRequisicao(this.requisicao, {super.key});

  @override
  Widget build(BuildContext context) {
    String status = requisicao['status'];
    DateTime data = DateTime.parse(requisicao['data']);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: corStatus(status),
          child: Icon(iconeStatus(status), color: Colors.white),
        ),
        title: Text(
          requisicao['numero'],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${requisicao['obra']['nome']}\n'
          '${requisicao['solicitante']['nome']}\n'
          '${DateFormat('dd/MM/yyyy HH:mm').format(data)}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              rotuloStatus(status),
              style: TextStyle(
                color: corStatus(status),
                fontWeight: FontWeight.bold,
              ),
            ),
            Text('${requisicao['totalItens']} item(ns)'),
          ],
        ),
        onTap: () {
          estadoApp.exibirDetalhes(requisicao['_id']);
        },
      ),
    );
  }
}
