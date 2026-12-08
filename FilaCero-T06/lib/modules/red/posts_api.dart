import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'post.dart';

/// Error de red con un mensaje listo para mostrar.
class RedException implements Exception {
  final String mensaje;
  final int? codigo;
  const RedException(this.mensaje, {this.codigo});
  @override
  String toString() => mensaje;
}

/// Respuesta de una petición: el post y el código HTTP recibido.
class RespuestaPost {
  final Post post;
  final int codigo;
  final String cuerpo;
  const RespuestaPost(this.post, this.codigo, this.cuerpo);
}

/// Cliente de JSONPlaceholder (Fake REST API) con el paquete http.
class PostsApi {
  static const base = 'https://jsonplaceholder.typicode.com';
  static const tiempoLimite = Duration(seconds: 10);
  static const minId = 1;
  static const maxId = 100;

  final http.Client _cliente;
  PostsApi({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  /// GET /posts/{id}
  Future<RespuestaPost> obtener(int id) => _enviar(
        () => _cliente.get(Uri.parse('$base/posts/$id')),
        id,
      );

  /// PUT /posts/{id}. El servidor responde 200 con el JSON enviado, pero no
  /// lo guarda de verdad (es una API de pruebas).
  Future<RespuestaPost> actualizar(Post post) => _enviar(
        () => _cliente.put(
          Uri.parse('$base/posts/${post.id}'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode(post.toJson()),
        ),
        post.id,
      );

  Future<RespuestaPost> _enviar(
      Future<http.Response> Function() peticion, int id) async {
    try {
      final r = await peticion().timeout(tiempoLimite);
      if (r.statusCode == 404) {
        throw RedException('No existe un post con el ID $id (404).',
            codigo: 404);
      }
      if (r.statusCode < 200 || r.statusCode >= 300) {
        throw RedException('El servidor respondió ${r.statusCode}.',
            codigo: r.statusCode);
      }
      final cuerpo = utf8.decode(r.bodyBytes);
      final json = jsonDecode(cuerpo);
      if (json is! Map<String, dynamic> || json['id'] == null) {
        throw RedException('Respuesta inesperada del servidor.',
            codigo: r.statusCode);
      }
      return RespuestaPost(Post.fromJson(json), r.statusCode, cuerpo);
    } on RedException {
      rethrow;
    } on TimeoutException {
      throw const RedException(
          'Tiempo agotado: el servidor no respondió en 10 segundos.');
    } on SocketException {
      throw const RedException(
          'Sin conexión a internet. Revisa la red e intenta de nuevo.');
    } on http.ClientException catch (e) {
      throw RedException('No se pudo conectar: ${e.message}');
    } on FormatException {
      throw const RedException('La respuesta no es un JSON válido.');
    }
  }

  void cerrar() => _cliente.close();
}
