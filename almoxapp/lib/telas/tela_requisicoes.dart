import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:toast/toast.dart';

import '../autenticador.dart';
import '../componentes/card_requisicao.dart';
import '../componentes/rodape_lista.dart';
import '../gerenciador_estado.dart';
import '../lista_paginada.dart';
import '../servicos.dart';
import '../usuario.dart';

/// Tela inicial: lista das requisições de material, com filtro por número ou
/// por obra. Pode ser consultada sem login; só quem está logado cria uma nova.
class TelaRequisicoes extends StatefulWidget {
  const TelaRequisicoes({super.key});

  @override
  State<TelaRequisicoes> createState() => _TelaRequisicoesState();
}

class _TelaRequisicoesState extends State<TelaRequisicoes> {
  final TextEditingController _controladorFiltro = TextEditingController();

  bool _entrando = false;
  bool _filtrando = false;

  @override
  void initState() {
    super.initState();
    ToastContext().init(context);
    // O filtro fica guardado na lista e sobrevive à troca de telas.
    _controladorFiltro.text = estadoApp.requisicoes.filtro;
    _filtrando = estadoApp.requisicoes.filtro.isNotEmpty;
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
    if (estadoApp.requisicoes.filtro.isNotEmpty) {
      estadoApp.requisicoes.recarregar(filtro: '');
    }
  }

  /// Pergunta o perfil e pede o usuário fixo ao Autenticador.
  void _abrirDialogoLogin() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Entrar como'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('recursos/imagens/logo.png', height: 70),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.engineering),
                title: const Text('Funcionário'),
                subtitle: const Text('Solicita materiais para a obra'),
                onTap: () {
                  Navigator.pop(context);
                  _entrar('funcionario');
                },
              ),
              ListTile(
                leading: const Icon(Icons.warehouse),
                title: const Text('Almoxarife'),
                subtitle: const Text('Aprova, recusa e entrega'),
                onTap: () {
                  Navigator.pop(context);
                  _entrar('almoxarife');
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('CANCELAR'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _entrar(String perfil) async {
    setState(() {
      _entrando = true;
    });

    String mensagem;
    try {
      Usuario usuario = await Autenticador.login(perfil);
      estadoApp.login(usuario);
      mensagem = 'Bem-vindo(a), ${usuario.nome}';
    } on ServicoException catch (falha) {
      mensagem = falha.mensagem;
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _entrando = false;
    });
    Toast.show(
      mensagem,
      duration: Toast.lengthLong,
      gravity: Toast.bottom,
    );
  }

  void _sair() {
    estadoApp.logout();
    Toast.show(
      'Você saiu do aplicativo',
      duration: Toast.lengthShort,
      gravity: Toast.bottom,
    );
  }

  @override
  Widget build(BuildContext context) {
    // A própria tela observa o estado global: assim ela se reconstrói sozinha
    // quando o GerenciadorEstado avisa que algo mudou.
    estadoApp = context.watch<GerenciadorEstado>();
    ListaPaginada requisicoes = estadoApp.requisicoes;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: _filtrando
            ? TextField(
                controller: _controladorFiltro,
                autofocus: requisicoes.filtro.isEmpty,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Número ou obra...',
                  border: InputBorder.none,
                ),
                onSubmitted: (texto) {
                  requisicoes.recarregar(filtro: texto.trim());
                },
              )
            : const Text('Requisições'),
        actions: [
          IconButton(
            tooltip: _filtrando ? 'Limpar filtro' : 'Filtrar',
            icon: Icon(_filtrando ? Icons.close : Icons.search),
            onPressed: _alternarFiltro,
          ),
          IconButton(
            tooltip: 'Estoque',
            icon: const Icon(Icons.inventory_2),
            onPressed: () {
              estadoApp.exibirEstoque();
            },
          ),
          IconButton(
            tooltip: estadoApp.logado ? 'Sair' : 'Entrar',
            icon: Icon(estadoApp.logado ? Icons.logout : Icons.login),
            onPressed: () {
              if (estadoApp.logado) {
                _sair();
              } else {
                _abrirDialogoLogin();
              }
            },
          ),
        ],
      ),
      body: _entrando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: requisicoes.recarregar,
              child: ListView.builder(
                // A chave guarda a rolagem ao ir e voltar dos detalhes.
                key: PageStorageKey('requisicoes-${requisicoes.geracao}'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 72),
                itemCount: requisicoes.itens.length + 1,
                itemBuilder: (context, indice) {
                  if (indice == requisicoes.itens.length) {
                    return RodapeLista(
                      requisicoes,
                      mensagemVazia: 'Nenhuma requisição encontrada.',
                    );
                  }
                  return CardRequisicao(requisicoes.itens[indice]);
                },
              ),
            ),
      floatingActionButton: estadoApp.logado
          ? FloatingActionButton.extended(
              onPressed: () {
                estadoApp.exibirNovaRequisicao();
              },
              icon: const Icon(Icons.add),
              label: const Text('Nova requisição'),
            )
          : null,
    );
  }
}
