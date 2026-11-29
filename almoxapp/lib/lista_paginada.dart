import 'package:flutter/foundation.dart';

import 'servicos.dart';

/// Busca no back-end os registros que vêm depois de [ultimoId]. Na primeira
/// página, [ultimoId] é null.
typedef BuscarPagina = Future<List<dynamic>> Function(
  int? ultimoId,
  int tamanho,
  String filtro,
);

/// Lista com lazy-loading: guarda só o que já foi trazido do back-end e busca
/// a próxima página quando alguém chama [carregarMais]. Quem faz isso nas
/// telas é o RodapeLista, ao aparecer no fim da rolagem.
class ListaPaginada extends ChangeNotifier {
  static const int tamanhoPagina = 10;

  final BuscarPagina _buscar;
  final List<dynamic> _itens = [];

  String _filtro = '';
  bool _carregando = false;
  bool _temMais = true;
  String? _erro;

  // Muda a cada recarga, para descartar respostas pedidas antes dela.
  int _geracao = 0;

  ListaPaginada(this._buscar);

  List<dynamic> get itens => _itens;
  String get filtro => _filtro;
  bool get temMais => _temMais;
  String? get erro => _erro;
  int get geracao => _geracao;

  Future<void> carregarMais() async {
    if (_carregando || !_temMais) {
      return;
    }

    int geracao = _geracao;
    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      int? ultimoId = _itens.isEmpty ? null : _itens.last['_id'];
      List<dynamic> pagina = await _buscar(ultimoId, tamanhoPagina, _filtro);
      if (geracao != _geracao) {
        return;
      }
      for (dynamic item in pagina) {
        // Um item incluído durante a busca pode vir de novo na página.
        if (!_itens.any((existente) => existente['_id'] == item['_id'])) {
          _itens.add(item);
        }
      }
      _temMais = pagina.length == tamanhoPagina;
    } on ServicoException catch (falha) {
      if (geracao != _geracao) {
        return;
      }
      _erro = falha.mensagem;
    }

    _carregando = false;
    notifyListeners();
  }

  /// Esquece tudo e busca de novo a primeira página.
  Future<void> recarregar({String? filtro}) {
    _geracao = _geracao + 1;
    _filtro = filtro ?? _filtro;
    _itens.clear();
    _carregando = false;
    _temMais = true;
    _erro = null;
    return carregarMais();
  }

  void inserirNoInicio(dynamic item) {
    if (!_itens.any((existente) => existente['_id'] == item['_id'])) {
      _itens.insert(0, item);
      notifyListeners();
    }
  }

  void substituir(dynamic item) {
    int indice =
        _itens.indexWhere((existente) => existente['_id'] == item['_id']);
    if (indice >= 0) {
      _itens[indice] = item;
      notifyListeners();
    }
  }

  void remover(int id) {
    _itens.removeWhere((item) => item['_id'] == id);
    notifyListeners();
  }

  @override
  void dispose() {
    _geracao = _geracao + 1;
    super.dispose();
  }
}
