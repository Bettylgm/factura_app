import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../core/session.dart';


class AuthService {
  final _api = ApiClient.instance;

  Future<void> registrar ({
    required String correo,
    required String nombre,
    required String apellido,
    required String clave,
}) async{
    await _api.post('/usuarios',{
      'correo':correo.trim(),
      'nombre' :nombre.trim(),
      'apellido' :apellido.trim(),
      'clave':clave,
    });
  }

  Future<bool> login (String correo, String clave) async{
    final r = await _api.post('/auth/login',{
      'correo':correo.trim(),
      'clave':clave,
    });
    await Session.instance.guardar(
      token: r['token']as String,
      expira: r['expira'] as String?,
      usuario: (r['usuario']as Map?)?.cast<String,dynamic>(),
    );
    return r['Debe_cambiar_la_clave'] == true;
  }


  Future<String> recuperarClave(String correo) async {
    final r = await _api.post('/auth/reset', {'correo': correo.trim()});
    return r['clave_temporal'] as String;
  }

  Future<void> cambiarClave({String? actual, required String nueva}) async {
    await _api.post('/auth/cambiar-clave', {
      if (actual != null && actual.isNotEmpty) 'actual': actual,
      'nueva': nueva,
    });
  }

  Future<Map<String, dynamic>> yo() async {
    final r = await _api.get('/auth/me');
    final u = (r['usuario'] as Map?)?.cast<String, dynamic>() ?? r;
    await Session.instance.actualizarUsuario(u);
    return u;
  }

  Future<String> subirFoto(String rutaArchivo) async {
    final form = FormData.fromMap({
      'foto': await MultipartFile.fromFile(rutaArchivo),
    });
    final r = await _api.postForm('/auth/me/foto', form);
    await yo();
    return r['foto_url'] as String;
  }

  Future<void> eliminarFoto() async {
    await _api.delete('/auth/me/foto');
    await yo();
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
    } finally {
      await Session.instance.cerrar();
    }
  }
}