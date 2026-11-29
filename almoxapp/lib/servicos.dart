import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'usuario.dart';

/// Endereço da máquina que roda os containers. 10.0.2.2 é como o emulador do
/// Android enxerga o computador; em um aparelho físico, informe o IP com
/// --dart-define=SERVIDOR=192.168.0.10
const String servidor =
    String.fromEnvironment('SERVIDOR', defaultValue: '10.0.2.2');

/// Cada serviço web está em um container, publicado na sua própria porta.
const int _portaUsuarios = 5001;
const int _portaObras = 5002;
const int _portaMateriais = 5003;
const int _portaRequisicoes = 5004;
const int _portaComentarios = 5005;

const Duration _limiteEspera = Duration(seconds: 10);

/// Falha ao falar com o back-end, com a mensagem pronta para o usuário.
class ServicoException implements Exception {
  final String mensagem;

  const ServicoException(this.mensagem);

  @override
  String toString() => mensagem;
}

/// Faz a requisição HTTP e devolve o JSON decodificado (ou null, se a resposta
/// vier sem corpo). Qualquer problema vira uma [ServicoException].
Future<dynamic> _chamar(
  String metodo,
  int porta,
  String caminho, {
  Map<String, String>? parametros,
  Object? corpo,
  Usuario? usuario,
}) async {
  Uri endereco = Uri(
    scheme: 'http',
    host: servidor,
    port: porta,
    path: caminho,
    queryParameters: parametros,
  );
  http.Request pedido = http.Request(metodo, endereco);

  if (usuario != null) {
    pedido.headers['X-Usuario'] = usuario.email;
  }
  if (corpo != null) {
    pedido.headers['Content-Type'] = 'application/json; charset=utf-8';
    pedido.body = json.encode(corpo);
  }

  http.Client cliente = http.Client();
  try {
    http.Response resposta = await cliente
        .send(pedido)
        .then(http.Response.fromStream)
        .timeout(_limiteEspera);
    dynamic dados = resposta.bodyBytes.isEmpty
        ? null
        : json.decode(utf8.decode(resposta.bodyBytes));

    if (resposta.statusCode >= 400) {
      throw ServicoException(
        dados is Map && dados['erro'] is String
            ? dados['erro']
            : 'O servidor respondeu com erro ${resposta.statusCode}',
      );
    }
    return dados;
  } on TimeoutException {
    throw const ServicoException('O servidor demorou para responder');
  } on FormatException {
    throw const ServicoException('O servidor enviou uma resposta inválida');
  } on http.ClientException {
    throw const ServicoException('Não foi possível acessar o servidor');
  } finally {
    cliente.close();
  }
}

/// Parâmetros comuns a todas as consultas paginadas.
Map<String, String> _pagina(int? ultimoId, int tamanho, String filtro) {
  return {
    'tamanho': '$tamanho',
    if (ultimoId != null) 'ultimo_id': '$ultimoId',
    if (filtro.isNotEmpty) 'filtro': filtro,
  };
}

class ServicoUsuarios {
  static Future<dynamic> login(String perfil) {
    return _chamar('POST', _portaUsuarios, '/login', corpo: {'perfil': perfil});
  }
}

class ServicoObras {
  static Future<List<dynamic>> listar(
    int? ultimoId,
    int tamanho,
    String filtro,
  ) async {
    dynamic dados = await _chamar('GET', _portaObras, '/obras',
        parametros: _pagina(ultimoId, tamanho, filtro));
    return dados['obras'];
  }
}

class ServicoMateriais {
  static Future<List<dynamic>> listar(
    int? ultimoId,
    int tamanho,
    String filtro,
  ) async {
    dynamic dados = await _chamar('GET', _portaMateriais, '/materiais',
        parametros: _pagina(ultimoId, tamanho, filtro));
    return dados['materiais'];
  }
}

class ServicoRequisicoes {
  static Future<List<dynamic>> listar(
    int? ultimoId,
    int tamanho,
    String filtro,
  ) async {
    dynamic dados = await _chamar('GET', _portaRequisicoes, '/requisicoes',
        parametros: _pagina(ultimoId, tamanho, filtro));
    return dados['requisicoes'];
  }

  static Future<dynamic> detalhar(int id) {
    return _chamar('GET', _portaRequisicoes, '/requisicoes/$id');
  }

  static Future<dynamic> criar(
    Usuario usuario,
    int obraId,
    List<dynamic> itens,
    String justificativa,
  ) {
    return _chamar('POST', _portaRequisicoes, '/requisicoes',
        usuario: usuario,
        corpo: {
          'obraId': obraId,
          'itens': itens,
          'justificativa': justificativa,
        });
  }

  static Future<dynamic> alterarStatus(Usuario usuario, int id, String status) {
    return _chamar('PUT', _portaRequisicoes, '/requisicoes/$id/status',
        usuario: usuario, corpo: {'status': status});
  }

  static Future<void> cancelar(Usuario usuario, int id) async {
    await _chamar('DELETE', _portaRequisicoes, '/requisicoes/$id',
        usuario: usuario);
  }
}

class ServicoComentarios {
  static Future<List<dynamic>> listar(
    int requisicaoId,
    int? ultimoId,
    int tamanho,
  ) async {
    dynamic dados = await _chamar('GET', _portaComentarios, '/comentarios',
        parametros: {
          ..._pagina(ultimoId, tamanho, ''),
          'requisicao_id': '$requisicaoId',
        });
    return dados['comentarios'];
  }

  static Future<dynamic> criar(
    Usuario usuario,
    int requisicaoId,
    String texto,
  ) {
    return _chamar('POST', _portaComentarios, '/comentarios',
        usuario: usuario,
        corpo: {'requisicaoId': requisicaoId, 'content': texto});
  }

  static Future<void> apagar(Usuario usuario, int id) async {
    await _chamar('DELETE', _portaComentarios, '/comentarios/$id',
        usuario: usuario);
  }
}
