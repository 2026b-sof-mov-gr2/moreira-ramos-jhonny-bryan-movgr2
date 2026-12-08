import 'package:hive_ce/hive_ce.dart';

import 'pedido_repository.dart';

/// Posición B · No relacional: Hive CE (Dart puro, sin API de Android).
/// Cada pedido es un documento completo (con sus ítems embebidos) en la
/// caja "pedidos", guardado con su código como llave.
class HivePedidoRepository implements PedidoRepository {
  static const caja = 'pedidos';
  Box<Map>? _box;

  @override
  String get nombre => 'Hive CE';
  @override
  String get ubicacion => 'app_flutter/$caja.hive';

  Box<Map> get _b =>
      _box ?? (throw StateError('La caja de Hive todavía no está abierta'));

  @override
  Future<void> abrir() async {
    _box ??= await Hive.openBox<Map>(caja);
  }

  @override
  Future<List<Map<String, dynamic>>> listar() async =>
      _b.values.map(_aDart).toList();

  @override
  Future<void> guardar(Map<String, dynamic> pedido) =>
      _b.put(pedido['codigo'] as String, pedido);

  @override
  Future<void> eliminar(String codigo) => _b.delete(codigo);

  /// Hive devuelve Map<dynamic, dynamic>; lo pasamos a Map<String, dynamic>.
  static Map<String, dynamic> _aDart(Map m) => {
        for (final e in m.entries)
          e.key.toString(): e.value is List
              ? [for (final x in e.value as List) x is Map ? _aDart(x) : x]
              : e.value,
      };
}
