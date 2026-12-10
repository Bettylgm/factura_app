import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'config.dart';
import 'session.dart';


class ApiException implements Exception {
  final String mensaje;
  final int? status;
  final String? codigo;

  final int? reintentarEn;

  ApiException(this.mensaje,{this.status,this.codigo,this.reintentarEn});

  bool get esLimite => status == 429;

  @override
    String toString() => mensaje;
}
class ApiClient {
  ApiClient._(){
    dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
      contentType: Headers.jsonContentType,
    ));

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: _alEnviar,
      onError: _alFallar,
    ));
  }

  static final ApiClient instance =ApiClient._();

  static final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

  late final Dio dio;

  static const _rutasSinSesion = {'/auth/login','/auth/reset','/usuarios'};

  void _alEnviar(RequestOptions o,RequestInterceptorHandler h) {
    final token = Session.instance.token;
    o.headers['Authorization'] = token ?? AppConfig.matricula;
    h.next(o);
  }
  Future<void> _alFallar(DioException e, ErrorInterceptorHandler h) async {
    final status = e.response?.statusCode;
    final ruta = e.requestOptions.path;
    if (status == 401 &&
        Session.instance.iniciada &&
        !_rutasSinSesion.contains(ruta)) {
      await Session.instance.cerrar();
      navigatorKey.currentState
          ?.pushNamedAndRemoveUntil('/login', (_) => false);
      final ctx = navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
            content: Text('Tu sesión expiró. Inicia sesión de nuevo.')));
      }
    }
    h.next(e);
  }


Future<Map<String, dynamic>> get(String ruta,
    {Map<String, dynamic>? query}) =>
    _ejecutar(() => dio.get(ruta, queryParameters: _limpiar(query)));

Future<Map<String, dynamic>> post(String ruta, [Object? cuerpo]) =>
    _ejecutar(() => dio.post(ruta, data: cuerpo));

Future<Map<String, dynamic>> put(String ruta, Object? cuerpo) =>
    _ejecutar(() => dio.put(ruta, data: cuerpo));

Future<Map<String, dynamic>> delete(String ruta) =>
    _ejecutar(() => dio.delete(ruta));


Future<Map<String, dynamic>> postForm(String ruta, FormData form) =>
    _ejecutar(() => dio.post(ruta,
        data: form,
        options: Options(contentType: 'multipart/form-data')));

Future<List<int>> getBytes(String ruta) async {
  try {
    final r = await dio.get<List<int>>(ruta,
        options: Options(responseType: ResponseType.bytes));
    return r.data ?? [];
  } on DioException catch (e) {
    throw _aApiException(e);
  }
}

Future<Map<String, dynamic>> _ejecutar(
    Future<Response> Function() llamada) async {
  try {
    final r = await llamada();
    final data = r.data;
    if (data is Map) return data.cast<String, dynamic>();
    return {'ok': true, 'data': data};
  } on DioException catch (e) {
    throw _aApiException(e);
  }
}

Map<String, dynamic>? _limpiar(Map<String, dynamic>? q) {
  if (q == null) return null;
  return Map.of(q)..removeWhere((_, v) => v == null || v == '');
}

ApiException _aApiException(DioException e) {
  final r = e.response;
  if (r == null) {
    return ApiException(
        'No hay conexión con el servidor. Revisa tu internet e intenta de nuevo.');
  }
  final status = r.statusCode;
  var mensaje = 'Error $status del servidor';
  String? codigo;
  int? reintentar;

  final data = r.data;
  if (data is Map) {
    mensaje = data['error']?.toString() ?? mensaje;
    codigo = data['codigo']?.toString();
    reintentar = (data['reintentar_en'] as num?)?.toInt();
  }
  if (status == 429) {
    reintentar ??= int.tryParse(r.headers.value('retry-after') ?? '');
    if (data is! Map) {
      mensaje =
      'Demasiadas solicitudes. Espera ${reintentar ?? 60} s antes de reintentar.';
    }
  }
  return ApiException(mensaje,
      status: status, codigo: codigo, reintentarEn: reintentar);
}
}


