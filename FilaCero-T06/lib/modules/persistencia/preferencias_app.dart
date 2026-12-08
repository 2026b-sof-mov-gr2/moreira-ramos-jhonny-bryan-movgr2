import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pedido_repository.dart';

/// Recuerda el origen de datos elegido usando DataStore
/// (SharedPreferencesAsync en Android usa Jetpack DataStore Preferences).
class PreferenciasApp {
  static const llaveOrigen = 'origen_datos';

  static Future<OrigenDatos> leerOrigen() async {
    try {
      final v = await SharedPreferencesAsync().getString(llaveOrigen);
      return v == OrigenDatos.nosql.name ? OrigenDatos.nosql : OrigenDatos.sql;
    } catch (e) {
      debugPrint('No se pudo leer el origen: $e');
      return OrigenDatos.sql;
    }
  }

  static Future<void> guardarOrigen(OrigenDatos o) async {
    try {
      await SharedPreferencesAsync().setString(llaveOrigen, o.name);
    } catch (e) {
      debugPrint('No se pudo guardar el origen: $e');
    }
  }
}
