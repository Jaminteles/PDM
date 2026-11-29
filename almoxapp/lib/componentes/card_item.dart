import 'package:flutter/material.dart';

/// Item pedido dentro de uma requisição: material, quantidade e unidade.
class CardItem extends StatelessWidget {
  final dynamic item;

  const CardItem(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    dynamic material = item['material'];

    return ListTile(
      dense: true,
      leading: const Icon(Icons.chevron_right),
      title: Text(material['nome']),
      trailing: Text(
        '${item['quantidade']} ${material['unidade']}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
