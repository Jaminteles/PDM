import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:toast/toast.dart';

import '../componentes/seletor_paginado.dart';
import '../gerenciador_estado.dart';
import '../servicos.dart';

/// Formulário de uma nova requisição, disponível apenas para quem está logado:
/// escolhe a obra, monta a lista de materiais e escreve a justificativa.
class TelaNovaRequisicao extends StatefulWidget {
  const TelaNovaRequisicao({super.key});

  @override
  State<TelaNovaRequisicao> createState() => _TelaNovaRequisicaoState();
}

class _TelaNovaRequisicaoState extends State<TelaNovaRequisicao> {
  final TextEditingController _controladorQuantidade = TextEditingController();
  final TextEditingController _controladorJustificativa =
      TextEditingController();

  dynamic _obraEscolhida;
  dynamic _materialEscolhido;
  final List<dynamic> _itens = [];
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    ToastContext().init(context);
  }

  @override
  void dispose() {
    _controladorQuantidade.dispose();
    _controladorJustificativa.dispose();
    super.dispose();
  }

  void _avisar(String mensagem) {
    Toast.show(
      mensagem,
      duration: Toast.lengthShort,
      gravity: Toast.bottom,
    );
  }

  /// Acrescenta o material escolhido à lista de itens da requisição.
  void _adicionarItem() {
    if (_materialEscolhido == null) {
      _avisar('Escolha um material');
      return;
    }

    int quantidade = int.tryParse(_controladorQuantidade.text.trim()) ?? 0;
    if (quantidade <= 0) {
      _avisar('Informe uma quantidade maior que zero');
      return;
    }

    for (dynamic item in _itens) {
      if (item['material']['_id'] == _materialEscolhido['_id']) {
        _avisar('Esse material já está na lista');
        return;
      }
    }

    setState(() {
      _itens.add({
        'material': _materialEscolhido,
        'quantidade': quantidade,
      });
      _materialEscolhido = null;
      _controladorQuantidade.clear();
    });
    FocusScope.of(context).unfocus();
  }

  void _removerItem(int indice) {
    setState(() {
      _itens.removeAt(indice);
    });
  }

  Future<void> _enviar() async {
    if (_obraEscolhida == null) {
      _avisar('Escolha a obra');
      return;
    }

    if (_itens.isEmpty) {
      _avisar('Acrescente pelo menos um material');
      return;
    }

    String justificativa = _controladorJustificativa.text.trim();
    if (justificativa.isEmpty) {
      _avisar('Escreva a justificativa');
      return;
    }

    setState(() {
      _enviando = true;
    });

    String mensagem;
    bool aceita = false;
    try {
      String numero = await estadoApp.adicionarRequisicao(
        _obraEscolhida['_id'],
        [
          for (dynamic item in _itens)
            {
              'materialId': item['material']['_id'],
              'quantidade': item['quantidade'],
            },
        ],
        justificativa,
      );
      aceita = true;
      mensagem = 'Requisição $numero enviada';
    } on ServicoException catch (falha) {
      mensagem = falha.mensagem;
    }

    if (!mounted) {
      return;
    }
    _avisar(mensagem);
    if (aceita) {
      estadoApp.exibirRequisicoes();
    } else {
      // Mantém o formulário preenchido para o usuário tentar de novo.
      setState(() {
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // A própria tela observa o estado global: assim ela se reconstrói sozinha
    // quando o GerenciadorEstado avisa que algo mudou.
    estadoApp = context.watch<GerenciadorEstado>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            estadoApp.exibirRequisicoes();
          },
        ),
        title: const Text('Nova requisição'),
      ),
      body: _enviando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Obra',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                SeletorPaginado(
                  rotulo: 'Escolha a obra',
                  escolhido: _obraEscolhida,
                  buscar: ServicoObras.listar,
                  descrever: (obra) => obra['nome'],
                  aoEscolher: (obra) {
                    setState(() {
                      _obraEscolhida = obra;
                    });
                  },
                ),
                const SizedBox(height: 20),
                const Text(
                  'Materiais',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                SeletorPaginado(
                  rotulo: 'Escolha o material',
                  escolhido: _materialEscolhido,
                  buscar: ServicoMateriais.listar,
                  descrever: (material) =>
                      '${material['nome']} (${material['unidade']})',
                  aoEscolher: (material) {
                    setState(() {
                      _materialEscolhido = material;
                    });
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controladorQuantidade,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Quantidade',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _adicionarItem,
                      icon: const Icon(Icons.add),
                      label: const Text('Incluir'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_itens.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Nenhum material incluído.'),
                  ),
                for (int indice = 0; indice < _itens.length; indice = indice + 1)
                  Card(
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.inventory_2),
                      title: Text(_itens[indice]['material']['nome']),
                      subtitle: Text(
                        'Quantidade: ${_itens[indice]['quantidade']} '
                        '${_itens[indice]['material']['unidade']}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          _removerItem(indice);
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                TextField(
                  controller: _controladorJustificativa,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Justificativa',
                    hintText: 'Para que o material será usado?',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _enviar,
                  icon: const Icon(Icons.send),
                  label: const Text('Enviar requisição'),
                ),
              ],
            ),
    );
  }
}
