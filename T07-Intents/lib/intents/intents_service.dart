import 'dart:async';

import 'package:flutter/services.dart';

import 'dato_compartido.dart';

/// Error controlado al hablar con la parte nativa.
class IntentException implements Exception {
  const IntentException(this.codigo, this.mensaje);

  final String codigo;
  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Puente con MainActivity.kt por el MethodChannel "epn/intents".
///
/// Dart → Kotlin: marcar, tomarFoto, datosIniciales.
/// Kotlin → Dart: compartido (Intent recibido con la app abierta).
class IntentsService {
  IntentsService({MethodChannel? canal}) : _canal = canal ?? const MethodChannel('epn/intents') {
    _canal.setMethodCallHandler(_alRecibir);
  }

  final MethodChannel _canal;
  final _compartidos = StreamController<DatoCompartido>.broadcast();

  /// Datos que llegan por onNewIntent mientras la app está abierta.
  Stream<DatoCompartido> get compartidos => _compartidos.stream;

  Future<dynamic> _alRecibir(MethodCall llamada) async {
    if (llamada.method == 'compartido') {
      final dato = DatoCompartido.desdeMapa((llamada.arguments as Map?)?.cast<Object?, Object?>());
      if (dato != null) _compartidos.add(dato);
    }
    return null;
  }

  /// Normaliza y valida un número para el esquema tel:.
  static String? validarNumero(String entrada) {
    final limpio = entrada.replaceAll(RegExp(r'[\s\-().]'), '');
    if (limpio.isEmpty) return null;
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(limpio)) return null;
    return limpio;
  }

  /// Intent.ACTION_DIAL con tel:numero. Devuelve el URI usado.
  Future<String> marcar(String numero) async {
    try {
      final uri = await _canal.invokeMethod<String>('marcar', {'numero': numero});
      return uri ?? 'tel:$numero';
    } on PlatformException catch (e) {
      throw IntentException(e.code, e.message ?? 'No se pudo abrir el marcador.');
    } on MissingPluginException {
      throw const IntentException('SIN_ANDROID', 'Esta función solo existe en Android.');
    }
  }

  /// MediaStore.ACTION_IMAGE_CAPTURE. Devuelve null si el usuario cancela.
  Future<Miniatura?> tomarFoto() async {
    try {
      final r = await _canal.invokeMapMethod<String, Object?>('tomarFoto');
      if (r == null) return null;
      return Miniatura(
        bytes: r['bytes']! as Uint8List,
        ancho: (r['ancho'] as int?) ?? 0,
        alto: (r['alto'] as int?) ?? 0,
      );
    } on PlatformException catch (e) {
      throw IntentException(e.code, e.message ?? 'No se pudo abrir la cámara.');
    } on MissingPluginException {
      throw const IntentException('SIN_ANDROID', 'Esta función solo existe en Android.');
    }
  }

  /// Intent con el que Android arrancó la app (si vino de "Compartir").
  Future<DatoCompartido?> datosIniciales() async {
    try {
      final r = await _canal.invokeMethod<Map<Object?, Object?>>('datosIniciales');
      return DatoCompartido.desdeMapa(r);
    } on MissingPluginException {
      return null;
    }
  }

  void dispose() {
    _canal.setMethodCallHandler(null);
    _compartidos.close();
  }
}
