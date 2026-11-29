import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:toast/toast.dart';

import '../componentes/card_comentario.dart';
import '../componentes/card_item.dart';
import '../componentes/rodape_lista.dart';
import '../estilo_status.dart';
import '../gerenciador_estado.dart';
import '../servicos.dart';

/// Detalhes de uma requisição: itens pedidos, justificativa, status e
/// comentários. Os botões que aparecem dependem de quem está logado.
class TelaDetalhes extends StatefulWidget {
  const TelaDetalhes({super.key});

  @override
  State<TelaDetalhes> createState() => _TelaDetalhesState();
}

class _TelaDetalhesState extends State<TelaDetalhes> {
  final TextEditingController _controladorComentario = TextEditingController();

  // Verdadeiro enquanto uma alteração está sendo enviada ao back-end.
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    ToastContext().init(context);
  }

  @override
  void dispose() {
    _controladorComentario.dispose();
    super.dispose();
  }

  /// Monta o texto enviado pelo botão de compartilhar.
  String _resumo(dynamic requisicao) {
    DateTime data = DateTime.parse(requisicao['data']);
    String texto = 'Requisição ${requisicao['numero']}\n';
    texto = '$texto Obra: ${requisicao['obra']['nome']}\n';
    texto = '$texto Solicitante: ${requisicao['solicitante']['nome']}\n';
    texto = '$texto Data: ${DateFormat('dd/MM/yyyy HH:mm').format(data)}\n';
    texto = '$texto Status: ${rotuloStatus(requisicao['status'])}\n';
    texto = '$texto Itens:\n';

    for (dynamic item in requisicao['itens']) {
      dynamic material = item['material'];
      texto = '$texto - ${material['nome']}: '
          '${item['quantidade']} ${material['unidade']}\n';
    }

    return '$texto\nEnviado pelo AlmoxApp.';
  }

  void _avisar(String mensagem) {
    Toast.show(
      mensagem,
      duration: Toast.lengthShort,
      gravity: Toast.bottom,
    );
  }

  /// Envia uma alteração ao back-end com os botões desabilitados e avisa o
  /// resultado. Devolve verdadeiro se o serviço aceitou.
  Future<bool> _enviar(Future<void> Function() acao, String aviso) async {
    setState(() {
      _enviando = true;
    });

    bool aceito = true;
    String mensagem = aviso;
    try {
      await acao();
    } on ServicoException catch (falha) {
      aceito = false;
      mensagem = falha.mensagem;
    }

    if (mounted) {
      setState(() {
        _enviando = false;
      });
      _avisar(mensagem);
    }
    return aceito;
  }

  Future<void> _enviarComentario() async {
    String texto = _controladorComentario.text.trim();

    if (texto.isEmpty) {
      _avisar('Escreva o comentário antes de enviar');
      return;
    }

    FocusScope.of(context).unfocus();
    bool aceito = await _enviar(
      () => estadoApp.adicionarComentario(estadoApp.idRequisicao, texto),
      'Comentário enviado',
    );
    if (aceito && mounted) {
      _controladorComentario.clear();
    }
  }

  /// Caixa de SIM/NÃO usada antes de apagar comentário e de cancelar.
  Future<bool> _confirmar(String pergunta) async {
    bool? resposta = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmação'),
          content: Text(pergunta),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('NÃO'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('SIM'),
            ),
          ],
        );
      },
    );

    return resposta == true;
  }

  /// Só deixa o comentário sair da tela depois que o back-end o apagou.
  Future<bool> _apagarComentario(int id) async {
    bool confirmado = await _confirmar('Deseja apagar este comentário?');

    if (!confirmado || !mounted) {
      return false;
    }
    return _enviar(
      () => estadoApp.apagarComentario(id),
      'Comentário apagado',
    );
  }

  Future<void> _cancelarRequisicao() async {
    bool confirmado = await _confirmar('Deseja cancelar esta requisição?');

    if (!confirmado || !mounted) {
      return;
    }

    bool aceito = await _enviar(
      () => estadoApp.cancelarRequisicao(estadoApp.idRequisicao),
      'Requisição cancelada',
    );
    if (aceito && mounted) {
      estadoApp.exibirRequisicoes();
    }
  }

  void _mudarStatus(String status) {
    _enviar(
      () => estadoApp.alterarStatus(estadoApp.idRequisicao, status),
      'Requisição ${rotuloStatus(status).toLowerCase()}',
    );
  }

  /// Botões do almoxarife, que mudam conforme o status atual.
  List<Widget> _botoesAlmoxarife(String status) {
    if (status == 'pendente') {
      return [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _enviando ? null : () => _mudarStatus('aprovada'),
                icon: const Icon(Icons.thumb_up),
                label: const Text('Aprovar'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _enviando ? null : () => _mudarStatus('recusada'),
                icon: const Icon(Icons.block),
                label: const Text('Recusar'),
              ),
            ),
          ],
        ),
      ];
    }

    if (status == 'aprovada') {
      return [
        ElevatedButton.icon(
          onPressed: _enviando ? null : () => _mudarStatus('entregue'),
          icon: const Icon(Icons.local_shipping),
          label: const Text('Marcar como entregue'),
        ),
      ];
    }

    return [];
  }

  @override
  Widget build(BuildContext context) {
    // A própria tela observa o estado global: assim ela se reconstrói sozinha
    // quando o GerenciadorEstado avisa que algo mudou.
    estadoApp = context.watch<GerenciadorEstado>();
    dynamic requisicao = estadoApp.requisicao;

    if (requisicao == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              estadoApp.exibirRequisicoes();
            },
          ),
          title: const Text('Detalhes'),
        ),
        body: Center(
          child: estadoApp.erroRequisicao == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, color: Colors.black54),
                    const SizedBox(height: 8),
                    Text(estadoApp.erroRequisicao!),
                    TextButton(
                      onPressed: estadoApp.carregarRequisicao,
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                ),
        ),
      );
    }

    String status = requisicao['status'];
    DateTime data = DateTime.parse(requisicao['data']);
    bool ehMinha = estadoApp.logado &&
        requisicao['solicitante']['email'] == estadoApp.usuario!.email;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            estadoApp.exibirRequisicoes();
          },
        ),
        title: Text(requisicao['numero']),
        actions: [
          IconButton(
            tooltip: 'Compartilhar',
            icon: const Icon(Icons.share),
            onPressed: () {
              Share.share(_resumo(requisicao));
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: corStatus(status),
                child: Icon(iconeStatus(status), color: Colors.white),
              ),
              title: Text(requisicao['obra']['nome']),
              subtitle: Text(
                '${requisicao['solicitante']['nome']}\n'
                '${DateFormat('dd/MM/yyyy HH:mm').format(data)}',
              ),
              isThreeLine: true,
              trailing: Text(
                rotuloStatus(status),
                style: TextStyle(
                  color: corStatus(status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Materiais solicitados',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Card(
            child: Column(
              children: [
                for (dynamic item in requisicao['itens'])
                  CardItem(item),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Justificativa',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(requisicao['justificativa']),
            ),
          ),
          const SizedBox(height: 12),
          if (estadoApp.ehAlmoxarife) ..._botoesAlmoxarife(status),
          if (ehMinha && status == 'pendente')
            OutlinedButton.icon(
              onPressed: _enviando ? null : _cancelarRequisicao,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Cancelar requisição'),
            ),
          const SizedBox(height: 12),
          const Text(
            'Comentários',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          if (estadoApp.logado)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controladorComentario,
                      decoration: const InputDecoration(
                        labelText: 'Escreva um comentário',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Enviar',
                    icon: const Icon(Icons.send),
                    onPressed: _enviando ? null : _enviarComentario,
                  ),
                ],
              ),
            ),
          // Do mais novo para o mais antigo: rolar para baixo busca os antigos.
          for (dynamic comentario in estadoApp.comentarios.itens)
            if (estadoApp.logado &&
                comentario['user']['email'] == estadoApp.usuario!.email)
              Dismissible(
                key: ValueKey(comentario['_id']),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direcao) {
                  return _apagarComentario(comentario['_id']);
                },
                onDismissed: (direcao) {
                  estadoApp.removerComentario(comentario['_id']);
                },
                child: CardComentario(comentario),
              )
            else
              CardComentario(comentario),
          RodapeLista(
            estadoApp.comentarios,
            mensagemVazia: 'Nenhum comentário ainda.',
          ),
        ],
      ),
    );
  }
}
