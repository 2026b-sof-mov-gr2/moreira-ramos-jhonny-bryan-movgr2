import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'pedido_repository.dart';

/// Posición A · Relacional: SQLite del sistema Android (plugin sqflite).
/// Dos tablas: pedidos y pedido_items (clave foránea con borrado en cascada).
class SqlitePedidoRepository implements PedidoRepository {
  final String archivo;
  SqlitePedidoRepository({this.archivo = 'filacero.db'});

  Database? _db;

  @override
  String get nombre => 'SQLite';
  @override
  String get ubicacion => 'databases/$archivo';

  Database get _d =>
      _db ?? (throw StateError('La base SQLite todavía no está abierta'));

  @override
  Future<void> abrir() async {
    if (_db != null) return;
    _db = await openDatabase(
      p.join(await getDatabasesPath(), archivo),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pedidos(
            codigo TEXT PRIMARY KEY,
            usuario_id TEXT NOT NULL,
            retiro TEXT NOT NULL,
            metodo_pago TEXT NOT NULL,
            para_llevar INTEGER NOT NULL,
            nota TEXT NOT NULL,
            estado TEXT NOT NULL,
            motivo_rechazo TEXT,
            creado TEXT NOT NULL,
            actualizado TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE pedido_items(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            pedido_codigo TEXT NOT NULL
              REFERENCES pedidos(codigo) ON DELETE CASCADE,
            plato_id TEXT NOT NULL,
            plato_nombre TEXT NOT NULL,
            cantidad INTEGER NOT NULL,
            precio REAL NOT NULL
          )''');
      },
    );
  }

  @override
  Future<List<Map<String, dynamic>>> listar() async {
    final filas = await _d.query('pedidos', orderBy: 'creado DESC');
    final items = await _d.query('pedido_items', orderBy: 'id');
    final porPedido = <String, List<Map<String, dynamic>>>{};
    for (final i in items) {
      porPedido.putIfAbsent(i['pedido_codigo'] as String, () => []).add({
        'platoId': i['plato_id'],
        'platoNombre': i['plato_nombre'],
        'cantidad': i['cantidad'],
        'precio': i['precio'],
      });
    }
    return [
      for (final f in filas)
        {
          'codigo': f['codigo'],
          'usuarioId': f['usuario_id'],
          'retiro': f['retiro'],
          'metodoPago': f['metodo_pago'],
          'paraLlevar': f['para_llevar'] == 1,
          'nota': f['nota'],
          'estado': f['estado'],
          'motivoRechazo': f['motivo_rechazo'],
          'creado': f['creado'],
          'actualizado': f['actualizado'],
          'items': porPedido[f['codigo']] ?? const [],
        }
    ];
  }

  @override
  Future<void> guardar(Map<String, dynamic> m) async {
    final codigo = m['codigo'] as String;
    await _d.transaction((txn) async {
      await txn.delete('pedido_items',
          where: 'pedido_codigo = ?', whereArgs: [codigo]);
      await txn.delete('pedidos', where: 'codigo = ?', whereArgs: [codigo]);
      await txn.insert('pedidos', {
        'codigo': codigo,
        'usuario_id': m['usuarioId'],
        'retiro': m['retiro'],
        'metodo_pago': m['metodoPago'],
        'para_llevar': m['paraLlevar'] == true ? 1 : 0,
        'nota': m['nota'],
        'estado': m['estado'],
        'motivo_rechazo': m['motivoRechazo'],
        'creado': m['creado'],
        'actualizado': m['actualizado'],
      });
      for (final i in (m['items'] as List)) {
        await txn.insert('pedido_items', {
          'pedido_codigo': codigo,
          'plato_id': i['platoId'],
          'plato_nombre': i['platoNombre'],
          'cantidad': i['cantidad'],
          'precio': i['precio'],
        });
      }
    });
  }

  @override
  Future<void> eliminar(String codigo) async {
    // Los ítems se borran solos por ON DELETE CASCADE.
    await _d.delete('pedidos', where: 'codigo = ?', whereArgs: [codigo]);
  }
}
