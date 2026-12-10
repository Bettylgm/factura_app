import 'dart:math';
import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../core/config.dart';

class FacturasService {
  final _api = ApiClient.instance;

static String nuevoUid() =>
  'app-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(99999)}';

Future<Map<String, dynamic>> calcular({
    required String tipoEcf,
    required List<Map<String, dynamic>> items,
    String? clienteId,
    String? rncReceptor,
  }) async {
    final r = await _api.post('/facturas/calcular', {
      'tipo_ecf': tipoEcf,
      'items': items,
      if (clienteId != null) 'cliente_id': clienteId,
      if (rncReceptor != null) 'rnc_receptor': rncReceptor,
    });
    return r['calculo'];
  }

   Future<Map<String, dynamic>> emitir({
    required String tipoEcf,
    required List<Map<String, dynamic>> items,
    required double latitud,
    required double longitud,
    required String uid,
    String? clienteId,
    String? rncReceptor,
    String? razonSocialReceptor,
    int tipoPago = 1,
    int formaPago = 1,
    String? notas,
  }) async {
    final r = await _api.post('/facturas', {
      'tipo_ecf': tipoEcf,
      'items': items,
      'latitud': latitud,
      'longitud': longitud,
      'uid': uid,
      'tipo_pago': tipoPago,
      'forma_pago': formaPago,
      if (clienteId != null) 'cliente_id': clienteId,
      if (rncReceptor != null) 'rnc_receptor': rncReceptor,
      if (razonSocialReceptor != null)
        'razon_social_receptor': razonSocialReceptor,
      if (notas != null) 'notas': notas,
    });
    return r['factura'];
  }

  static bool esEstadoFinal(String? estado) =>
      estado == 'aceptado' || estado == 'aceptado_obs' || estado == 'rechazado';

Stream<Map<String, dynamic>> seguirEstado(String id,
      {int maxIntentos = 40}) async* {
    for (var i = 0; i < maxIntentos; i++) {
      try {
        final r = await _api.get('/facturas/$id/estado');
        yield r;
        if (r['es_final'] == true) return;
      } on ApiException catch (e) {
        if (!e.esLimite) rethrow;
        await Future.delayed(Duration(seconds: e.reintentarEn ?? 30));
        continue;
      }
      await Future.delayed(AppConfig.intervaloEstado);
    }
  }

  Future<Map<String, dynamic>> listar(
          {int pagina = 1, int porPagina = 20, String? tipoEcf}) =>
      _api.get('/facturas', query: {
        'pagina': pagina,
        'por_pagina': porPagina,
        'tipo_ecf': tipoEcf,
      });

Future<Map<String, dynamic>> detalle(String id) async =>
      (await _api.get('/facturas/$id'))['factura'];

Future<List<int>> pdf(String id) => _api.getBytes('/facturas/$id/pdf');

Future<Map<String, dynamic>> compartir(String id, {int horas = 24}) =>
      _api.post('/facturas/$id/compartir', {'horas': horas});

Future<Map<String, dynamic>> estadisticas({String? desde, String? hasta}) =>
      _api.get('/estadisticas', query: {'desde': desde, 'hasta': hasta});

Future<Map<String, dynamic>> adjuntar(String id, String rutaArchivo,
      {String categoria = 'foto', String? descripcion}) async {
    final form = FormData.fromMap({
      'archivo': await MultipartFile.fromFile(rutaArchivo),
      'categoria': categoria,
      if (descripcion != null) 'descripcion': descripcion,
    });
    return (await _api.postForm('/facturas/$id/adjuntos', form))['adjunto'];
  }

  Future<Map<String, dynamic>> verificarQr(String textoQr) =>
      _api.get('/facturas/verificar', query: {'qr': textoQr});

  Future<Map<String, dynamic>> verificarNcf(String ncf) =>
      _api.get('/facturas/verificar', query: {'ncf': ncf.trim().toUpperCase()});
 Future<Map<String, dynamic>> notaCredito(
    String id, {
    required int codigoModificacion,
    required String motivo,
    required double latitud,
    required double longitud,
    List<Map<String, dynamic>>? items,
  }) =>
      _api.post('/facturas/$id/nota-credito', {
        'codigo_modificacion': codigoModificacion,
        'motivo': motivo,
        'latitud': latitud,
        'longitud': longitud,
        'uid': nuevoUid(),
        if (items != null) 'items': items,
      });
}
