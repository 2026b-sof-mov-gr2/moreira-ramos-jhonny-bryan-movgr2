import 'package:flutter/material.dart';

/// Origen de datos de toda la app (Módulo 2: persistencia dual).
enum OrigenDatos { sql, nosql }

extension OrigenDatosX on OrigenDatos {
  String get corto => this == OrigenDatos.sql ? 'SQL' : 'NoSQL';
  String get etiqueta =>
      this == OrigenDatos.sql ? 'SQL · SQLite' : 'NoSQL · Hive CE';
  Color get color => this == OrigenDatos.sql
      ? const Color(0xFF1D4ED8) // azul
      : const Color(0xFFC2410C); // naranja
  Color get fondo => this == OrigenDatos.sql
      ? const Color(0xFFDCE7FD)
      : const Color(0xFFFDE7D9);
  IconData get icono => this == OrigenDatos.sql
      ? Icons.table_chart_rounded
      : Icons.data_object_rounded;
}

/// Contrato común: la vista y el store nunca saben qué base hay detrás.
/// Los pedidos viajan como Map (ver pedido_mapper.dart).
abstract class PedidoRepository {
  /// Nombre del motor, p. ej. "SQLite".
  String get nombre;

  /// Dónde queda el archivo dentro de la carpeta de la app.
  String get ubicacion;

  Future<void> abrir();
  Future<List<Map<String, dynamic>>> listar();

  /// Inserta o reemplaza el pedido completo (con sus ítems).
  Future<void> guardar(Map<String, dynamic> pedido);
  Future<void> eliminar(String codigo);
}

/// Implementación en memoria, usada en las pruebas.
class MemoriaPedidoRepository implements PedidoRepository {
  final String _nombre;
  MemoriaPedidoRepository([this._nombre = 'Memoria']);
  final Map<String, Map<String, dynamic>> datos = {};

  @override
  String get nombre => _nombre;
  @override
  String get ubicacion => 'memoria';
  @override
  Future<void> abrir() async {}
  @override
  Future<List<Map<String, dynamic>>> listar() async =>
      datos.values.map((m) => Map<String, dynamic>.from(m)).toList();
  @override
  Future<void> guardar(Map<String, dynamic> pedido) async =>
      datos[pedido['codigo'] as String] = Map<String, dynamic>.from(pedido);
  @override
  Future<void> eliminar(String codigo) async => datos.remove(codigo);
}
