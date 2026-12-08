import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/app_store.dart';
import 'hive_pedido_repository.dart';
import 'pedido_repository.dart';
import 'preferencias_app.dart';
import 'sqlite_pedido_repository.dart';

/// Abre las dos bases locales y carga el último origen usado.
/// En web (o si algo falla) la app sigue funcionando solo en memoria.
Future<void> iniciarPersistencia() async {
  if (kIsWeb) return;
  try {
    // Hive CE escribe sus archivos en la carpeta de documentos de la app
    // (en Android: /data/data/<paquete>/app_flutter).
    Hive.init((await getApplicationDocumentsDirectory()).path);
    store.configurarPersistencia({
      OrigenDatos.sql: SqlitePedidoRepository(),
      OrigenDatos.nosql: HivePedidoRepository(),
    });
    await store.usarOrigen(await PreferenciasApp.leerOrigen());
  } catch (e) {
    debugPrint('Persistencia no disponible: $e');
    store.configurarPersistencia({});
  }
}
