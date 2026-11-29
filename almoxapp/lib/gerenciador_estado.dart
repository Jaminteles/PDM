import 'package:flutter/material.dart';

import 'lista_paginada.dart';
import 'servicos.dart';
import 'usuario.dart';

/// Telas que o aplicativo sabe exibir. A troca de tela é feita trocando
/// este valor, e não com Navigator.
enum EmExibicao {
  telaRequisicoes,
  telaDetalhes,
  telaNovaRequisicao,
  telaEstoque,
}

/// Estado global do aplicativo: tela em exibição, usuário logado e os dados já
/// trazidos do back-end. Toda alteração é feita primeiro no serviço web e só
/// depois aparece aqui; se o serviço falhar, sobe uma ServicoException.
class GerenciadorEstado extends ChangeNotifier {
  EmExibicao _exibicao = EmExibicao.telaRequisicoes;
  int _idRequisicao = 0;
  Usuario? _usuario;

  // Listas alimentadas por lazy-loading.
  final ListaPaginada requisicoes = ListaPaginada(ServicoRequisicoes.listar);
  final ListaPaginada materiais = ListaPaginada(ServicoMateriais.listar);
  late final ListaPaginada comentarios = ListaPaginada(
    (ultimoId, tamanho, filtro) =>
        ServicoComentarios.listar(_idRequisicao, ultimoId, tamanho),
  );

  // Requisição aberta na tela de detalhes.
  dynamic _requisicao;
  String? _erroRequisicao;

  GerenciadorEstado() {
    requisicoes.addListener(notifyListeners);
    materiais.addListener(notifyListeners);
    comentarios.addListener(notifyListeners);
  }

  EmExibicao get exibicao => _exibicao;
  int get idRequisicao => _idRequisicao;
  Usuario? get usuario => _usuario;

  bool get logado => _usuario != null;
  bool get ehAlmoxarife => _usuario != null && _usuario!.ehAlmoxarife;

  dynamic get requisicao => _requisicao;
  String? get erroRequisicao => _erroRequisicao;

  // ---------------------------------------------------------------- navegação

  void exibirRequisicoes() {
    _exibicao = EmExibicao.telaRequisicoes;
    notifyListeners();
  }

  void exibirDetalhes(int id) {
    _idRequisicao = id;
    _exibicao = EmExibicao.telaDetalhes;
    carregarRequisicao();
  }

  void exibirNovaRequisicao() {
    _exibicao = EmExibicao.telaNovaRequisicao;
    notifyListeners();
  }

  void exibirEstoque() {
    _exibicao = EmExibicao.telaEstoque;
    notifyListeners();
  }

  // ---------------------------------------------------------------- acesso

  void login(Usuario usuario) {
    _usuario = usuario;
    notifyListeners();
  }

  void logout() {
    _usuario = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------- dados

  /// Busca a requisição aberta e a primeira página dos comentários dela.
  Future<void> carregarRequisicao() async {
    int id = _idRequisicao;
    _requisicao = null;
    _erroRequisicao = null;
    comentarios.recarregar();
    notifyListeners();

    dynamic requisicao;
    String? erro;
    try {
      requisicao = await ServicoRequisicoes.detalhar(id);
    } on ServicoException catch (falha) {
      erro = falha.mensagem;
    }

    // O usuário pode ter aberto outra requisição enquanto esta carregava.
    if (id == _idRequisicao) {
      _requisicao = requisicao;
      _erroRequisicao = erro;
      if (requisicao != null) {
        requisicoes.substituir(requisicao);
      }
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- alterações

  /// Cria a requisição em nome do usuário logado e devolve o número gerado.
  Future<String> adicionarRequisicao(
    int obraId,
    List<dynamic> itens,
    String justificativa,
  ) async {
    dynamic requisicao = await ServicoRequisicoes.criar(
        _usuario!, obraId, itens, justificativa);
    requisicoes.recarregar(filtro: '');
    return requisicao['numero'];
  }

  Future<void> adicionarComentario(int requisicaoId, String texto) async {
    dynamic comentario =
        await ServicoComentarios.criar(_usuario!, requisicaoId, texto);
    if (requisicaoId == _idRequisicao) {
      comentarios.inserirNoInicio(comentario);
    }
  }

  /// Apaga no back-end. Para tirar da tela, chame depois [removerComentario].
  Future<void> apagarComentario(int idComentario) {
    return ServicoComentarios.apagar(_usuario!, idComentario);
  }

  void removerComentario(int idComentario) {
    comentarios.remover(idComentario);
  }

  Future<void> alterarStatus(int idRequisicao, String status) async {
    dynamic requisicao = await ServicoRequisicoes.alterarStatus(
        _usuario!, idRequisicao, status);
    requisicoes.substituir(requisicao);
    if (idRequisicao == _idRequisicao) {
      _requisicao = requisicao;
      notifyListeners();
    }
  }

  /// Cancelar apaga a requisição e os comentários ligados a ela.
  Future<void> cancelarRequisicao(int idRequisicao) async {
    await ServicoRequisicoes.cancelar(_usuario!, idRequisicao);
    requisicoes.remover(idRequisicao);
  }
}

/// Instância única do estado, preenchida pela TelaPrincipal a cada build.
late GerenciadorEstado estadoApp;
