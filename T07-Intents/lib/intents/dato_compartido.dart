import 'dart:typed_data';

/// Cómo llegó el Intent ACTION_SEND a la app.
enum OrigenIntent {
  /// La app estaba cerrada: Android la arrancó con el Intent (onCreate).
  arranque,

  /// La app ya estaba abierta: Android entregó el Intent en onNewIntent.
  enCaliente;

  static OrigenIntent desde(Object? valor) =>
      valor == 'en_caliente' ? OrigenIntent.enCaliente : OrigenIntent.arranque;

  String get etiqueta => switch (this) {
    OrigenIntent.arranque => 'Arranque en frío (onCreate)',
    OrigenIntent.enCaliente => 'App abierta (onNewIntent)',
  };
}

/// Dato recibido desde otra app mediante un intent-filter.
sealed class DatoCompartido {
  const DatoCompartido({required this.mime, required this.origen, required this.recibido});

  final String mime;
  final OrigenIntent origen;
  final DateTime recibido;

  /// Convierte el mapa que envía MainActivity.kt.
  static DatoCompartido? desdeMapa(Map<Object?, Object?>? mapa, {DateTime? ahora}) {
    if (mapa == null) return null;
    final hora = ahora ?? DateTime.now();
    final mime = (mapa['mime'] as String?) ?? '';
    final origen = OrigenIntent.desde(mapa['origen']);
    switch (mapa['tipo']) {
      case 'texto':
        return TextoCompartido(
          texto: (mapa['texto'] as String?) ?? '',
          asunto: mapa['asunto'] as String?,
          mime: mime,
          origen: origen,
          recibido: hora,
        );
      case 'imagen':
        final bytes = mapa['bytes'];
        if (bytes is! Uint8List || bytes.isEmpty) {
          return ErrorCompartido(
            mensaje: 'La imagen llegó vacía.',
            mime: mime,
            origen: origen,
            recibido: hora,
          );
        }
        return ImagenCompartida(
          bytes: bytes,
          uri: (mapa['uri'] as String?) ?? '',
          nombre: mapa['nombre'] as String?,
          ancho: (mapa['ancho'] as int?) ?? 0,
          alto: (mapa['alto'] as int?) ?? 0,
          tamano: (mapa['tamano'] as num?)?.toInt(),
          mime: mime,
          origen: origen,
          recibido: hora,
        );
      default:
        return ErrorCompartido(
          mensaje: (mapa['mensaje'] as String?) ?? 'Dato no reconocido.',
          mime: mime,
          origen: origen,
          recibido: hora,
        );
    }
  }
}

class TextoCompartido extends DatoCompartido {
  const TextoCompartido({
    required this.texto,
    this.asunto,
    required super.mime,
    required super.origen,
    required super.recibido,
  });

  final String texto;
  final String? asunto;

  bool get esEnlace => RegExp(r'^https?://\S+$').hasMatch(texto.trim());
}

class ImagenCompartida extends DatoCompartido {
  const ImagenCompartida({
    required this.bytes,
    required this.uri,
    this.nombre,
    required this.ancho,
    required this.alto,
    this.tamano,
    required super.mime,
    required super.origen,
    required super.recibido,
  });

  final Uint8List bytes;
  final String uri;
  final String? nombre;
  final int ancho;
  final int alto;
  final int? tamano;
}

class ErrorCompartido extends DatoCompartido {
  const ErrorCompartido({
    required this.mensaje,
    required super.mime,
    required super.origen,
    required super.recibido,
  });

  final String mensaje;
}

/// Miniatura devuelta por la cámara (ACTION_IMAGE_CAPTURE).
class Miniatura {
  const Miniatura({required this.bytes, required this.ancho, required this.alto});

  final Uint8List bytes;
  final int ancho;
  final int alto;
}

String formatoBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
