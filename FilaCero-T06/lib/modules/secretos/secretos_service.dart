import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Los tres compartimentos de Android del Módulo 3.
/// (Android Keystore System no se implementa en este taller.)
enum Mecanismo { sharedPreferences, dataStore, encrypted }

extension MecanismoX on Mecanismo {
  String get nombre => switch (this) {
        Mecanismo.sharedPreferences => 'SharedPreferences',
        Mecanismo.dataStore => 'DataStore',
        Mecanismo.encrypted => 'EncryptedSharedPreferences',
      };

  String get corto => switch (this) {
        Mecanismo.sharedPreferences => 'SharedPrefs',
        Mecanismo.dataStore => 'DataStore',
        Mecanismo.encrypted => 'Cifrado',
      };

  String get descripcion => switch (this) {
        Mecanismo.sharedPreferences =>
          'Clave-valor simple en texto plano (shared_prefs/FlutterSharedPreferences.xml). '
              'Para tema, idioma o flags que no son sensibles.',
        Mecanismo.dataStore =>
          'Jetpack DataStore Preferences, asíncrono. Para preferencias del '
              'usuario que no son sensibles.',
        Mecanismo.encrypted =>
          'Cifra la llave (AES-256-SIV) y el valor (AES-256-GCM) antes de '
              'escribirlos. Para tokens JWT o llaves de API.',
      };
}

/// Error con mensaje listo para mostrar.
class SecretoException implements Exception {
  final String mensaje;
  const SecretoException(this.mensaje);
  @override
  String toString() => mensaje;
}

/// Guarda y recupera valores por llave en el compartimento elegido.
/// No ofrece listar llaves: hay que conocer la llave para recuperar.
class SecretosService {
  static const canal = MethodChannel('filacero/secretos');

  SharedPreferencesAsync? _ds;
  SecretosService({SharedPreferencesAsync? dataStore}) : _ds = dataStore;

  /// Se crea al primer uso: en Android escribe en Jetpack DataStore.
  SharedPreferencesAsync get _dataStore => _ds ??= SharedPreferencesAsync();

  /// Prefijo para que nuestras llaves no choquen con las de la app.
  static const _prefijo = 'secreto_';

  static final _llaveValida = RegExp(r'^[A-Za-z0-9_.\-]{1,64}$');

  static String? validarLlave(String llave) {
    if (llave.trim().isEmpty) return 'Escribe la llave';
    if (!_llaveValida.hasMatch(llave.trim())) {
      return 'La llave solo admite letras, números, punto, guion y guion bajo '
          '(máx. 64)';
    }
    return null;
  }

  Future<void> guardar(Mecanismo m, String llave, String valor) async {
    final k = _prefijo + llave.trim();
    try {
      switch (m) {
        case Mecanismo.sharedPreferences:
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(k, valor);
        case Mecanismo.dataStore:
          await _dataStore.setString(k, valor);
        case Mecanismo.encrypted:
          await canal
              .invokeMethod<bool>('guardar', {'llave': k, 'valor': valor});
      }
    } on MissingPluginException {
      throw const SecretoException(
          'Este compartimento solo funciona en Android.');
    } on PlatformException catch (e) {
      throw SecretoException('Android rechazó la operación: ${e.message}');
    }
  }

  /// Devuelve null si la llave no existe en ese compartimento.
  Future<String?> recuperar(Mecanismo m, String llave) async {
    final k = _prefijo + llave.trim();
    try {
      switch (m) {
        case Mecanismo.sharedPreferences:
          final prefs = await SharedPreferences.getInstance();
          await prefs.reload();
          return prefs.getString(k);
        case Mecanismo.dataStore:
          return await _dataStore.getString(k);
        case Mecanismo.encrypted:
          return await canal.invokeMethod<String>('leer', {'llave': k});
      }
    } on MissingPluginException {
      throw const SecretoException(
          'Este compartimento solo funciona en Android.');
    } on PlatformException catch (e) {
      throw SecretoException('Android rechazó la operación: ${e.message}');
    }
  }
}
