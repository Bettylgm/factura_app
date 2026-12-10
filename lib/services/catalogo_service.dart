import '../core/api_client.dart';


class CatalogoService {
final _api = ApiClient.instance;

Future<Map<String, dynamic>> clientes(
{String? q, int pagina = 1, int porPagina = 20}) =>
_api.get('/clientes',
query: {'q': q, 'pagina': pagina, 'por_pagina': porPagina});

Future<Map<String, dynamic>> crearCliente(Map<String, dynamic> datos) async =>
(await _api.post('/clientes', datos))['cliente'];

Future<Map<String, dynamic>> editarCliente(
String id, Map<String, dynamic> cambios) =>
_api.put('/clientes/$id', cambios);

Future<void> eliminarCliente(String id) => _api.delete('/clientes/$id');

Future<Map<String, dynamic>> consultarRnc(String rnc) async =>
(await _api.get('/rnc/${rnc.replaceAll('-', '').trim()}'))[
'contribuyente'];


Future<Map<String, dynamic>> productos(
      {String? q,
      String? categoria,
      String? tipo,
      int pagina = 1,
      int porPagina = 20}) =>
_api.get('/productos', query: {
    'q': q,
    'categoria': categoria,
    'tipo': tipo,
    'pagina': pagina,
    'por_pagina': porPagina,
});

Future<Map<String, dynamic>> crearProducto(Map<String, dynamic> datos) async =>
(await _api.post('/productos', datos))['producto'];

Future<Map<String, dynamic>> editarProducto(
String id, Map<String, dynamic> cambios) =>
_api.put('/productos/$id', cambios);

Future<void> eliminarProducto(String id) => _api.delete('/productos/$id');

Future<List<Map<String, dynamic>>> catalogo(String nombre,
    {String? provincia}) async {
  final r =
  await _api.get('/catalogos/$nombre', query: {'provincia': provincia});
  return (r['items'] as List).cast<Map<String, dynamic>>();
}
}