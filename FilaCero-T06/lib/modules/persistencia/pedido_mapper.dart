import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/app_theme.dart';

/// Convierte un Pedido a un Map neutro (sin tipos de Flutter) y de vuelta.
/// SQLite lo reparte en dos tablas; Hive lo guarda tal cual como documento.
Map<String, dynamic> pedidoAMapa(Pedido p) => {
      'codigo': p.codigo,
      'usuarioId': p.usuarioId,
      'retiro': p.retiro.toIso8601String(),
      'metodoPago': p.metodoPago,
      'paraLlevar': p.paraLlevar,
      'nota': p.nota,
      'estado': p.estado.name,
      'motivoRechazo': p.motivoRechazo,
      'creado': p.creado.toIso8601String(),
      'actualizado': p.actualizado.toIso8601String(),
      'items': [
        for (final i in p.items)
          {
            'platoId': i.plato.id,
            'platoNombre': i.plato.nombre,
            'cantidad': i.cantidad,
            'precio': i.precio,
          }
      ],
    };

Pedido pedidoDesdeMapa(Map<String, dynamic> m, List<Plato> platos) {
  final items = <ItemPedido>[];
  for (final raw in (m['items'] as List? ?? const [])) {
    final it = Map<String, dynamic>.from(raw as Map);
    final id = it['platoId'] as String;
    final precio = (it['precio'] as num).toDouble();
    final plato = platos.where((p) => p.id == id).firstOrNull ??
        Plato(
          id: id,
          nombre: it['platoNombre'] as String? ?? 'Plato',
          descripcion: 'Ya no está en el menú',
          categoria: categorias.first,
          precio: precio,
          stock: 0,
          disponible: false,
          color: AppColors.border,
          icon: Icons.no_meals_rounded,
        );
    items.add(
        ItemPedido(plato, (it['cantidad'] as num).toInt(), precio: precio));
  }
  final estado =
      EstadoPedido.values.where((e) => e.name == m['estado']).firstOrNull ??
          EstadoPedido.pendiente;
  final p = Pedido(
    codigo: m['codigo'] as String,
    usuarioId: m['usuarioId'] as String,
    items: items,
    retiro: DateTime.parse(m['retiro'] as String),
    metodoPago: m['metodoPago'] as String,
    paraLlevar: m['paraLlevar'] == true || m['paraLlevar'] == 1,
    nota: m['nota'] as String? ?? '',
    estado: estado,
    creado: DateTime.parse(m['creado'] as String),
  );
  p
    ..motivoRechazo = m['motivoRechazo'] as String?
    ..actualizado = DateTime.parse((m['actualizado'] ?? m['creado']) as String);
  return p;
}
