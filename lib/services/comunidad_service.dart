import '../core/api_client.dart';

class ComunidadService {
final _api = ApiClient.instance;

Future<Map<String, dynamic>> noticias({int pagina = 1, int porPagina = 10}) =>
  _api.get('/noticias', query: {'pagina': pagina, 'por_pagina': porPagina});

Future<Map<String, dynamic>> noticia(int id) => _api.get('/noticias/$id');

 Future<List<Map<String, dynamic>>> videos() async =>
      ((await _api.get('/videos'))['videos'] as List)
          .cast<Map<String, dynamic>>();

 Future<Map<String, dynamic>> preguntas(
          {String? buscar, String alcance = 'todos', int pagina = 1}) =>
      _api.get('/foro/preguntas',
          query: {'buscar': buscar, 'alcance': alcance, 'pagina': pagina});

 Future<Map<String, dynamic>> pregunta(String id) async =>
      (await _api.get('/foro/preguntas/$id'))['pregunta'];

Future<void> preguntar(String titulo, String contenido) =>
_api.post('/foro/preguntas', {'titulo': titulo, 'contenido': contenido});


Future<void> responder(String id, String contenido) =>
    _api.post('/foro/preguntas/$id/respuestas', {'contenido': contenido});
}