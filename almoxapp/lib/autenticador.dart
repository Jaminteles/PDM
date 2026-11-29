import 'servicos.dart';
import 'usuario.dart';

/// Login simulado: não há senha, o usuário de cada perfil vem do serviço web.
class Autenticador {
  static Future<Usuario> login(String perfil) async {
    dynamic dados = await ServicoUsuarios.login(perfil);
    return Usuario(dados['nome'], dados['email'], dados['perfil']);
  }
}
