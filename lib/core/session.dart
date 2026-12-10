import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';


class Session extends ChangeNotifier{
  Session._ ();
  static final Session instance =Session._();

  static const _storage = FlutterSecureStorage(
    aOptions:AndroidOptions(),
  );

  String? token;
  DateTime? expira;
  Map<String,dynamic>? usuario;

  bool get iniciada => token !=null;

  String get nombreCompleto {
    final u = usuario;
    if (u== null) return '';
    return '${u['nombre'] ?? ''} ${u['apellido']?? ''}'.trim();
  }

  Future<void> cargar() async{
    token = await _storage.read(key: 'token');
    final exp = await _storage.read(key: 'expira');
    expira = exp != null? DateTime.tryParse(exp): null;
    final u = await _storage.read(key:'usuario');
    usuario = u != null ? jsonDecode(u) as Map<String,dynamic> : null;

    if(expira != null && DateTime.now().isAfter(expira!)){
      await cerrar();
    }
  }

  Future<void> guardar({
   required String token,
   String? expira,
   Map<String,dynamic>? usuario,
})async{
    this.token = token;
    this.expira = expira != null ? DateTime.tryParse(expira) : null;
    this.usuario = usuario;
    await _storage.write(key: 'token', value: token);
    if(expira != null ) await _storage.write(key:'expira', value: expira);
    if(usuario !=null){
      await _storage.write(key: 'usuario', value: jsonEncode(usuario));
    }
    notifyListeners();
  }
  Future<void> actualizarUsuario(Map<String,dynamic>u) async {
    usuario = u;
    await _storage.write(key: 'usuario', value: jsonEncode(u));
    notifyListeners();
  }

  Future<void> cerrar() async{
    token =null;
    expira = null;
    usuario = null;
    await _storage.deleteAll();
    notifyListeners();
  }
}