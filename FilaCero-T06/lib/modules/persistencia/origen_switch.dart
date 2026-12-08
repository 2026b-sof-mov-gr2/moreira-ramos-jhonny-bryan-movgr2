import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../widgets/ui.dart';
import 'pedido_repository.dart';
import 'preferencias_app.dart';

/// Switch de la App Bar: conmuta el origen de datos de toda la app.
class OrigenSwitch extends StatelessWidget {
  const OrigenSwitch({super.key});

  Future<void> _cambiar(BuildContext context, bool nosql) async {
    final o = nosql ? OrigenDatos.nosql : OrigenDatos.sql;
    await store.usarOrigen(o);
    await PreferenciasApp.guardarOrigen(o);
    if (!context.mounted) return;
    final err = store.errorPersistencia;
    toast(context, err ?? 'Origen de datos: ${o.etiqueta}', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final o = store.origen;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('SQL',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: o == OrigenDatos.sql
                          ? OrigenDatos.sql.color
                          : Colors.black38)),
              Switch(
                key: const Key('switchOrigen'),
                value: o == OrigenDatos.nosql,
                onChanged:
                    store.cargandoDatos ? null : (v) => _cambiar(context, v),
                activeThumbColor: OrigenDatos.nosql.color,
                activeTrackColor: OrigenDatos.nosql.fondo,
                inactiveThumbColor: OrigenDatos.sql.color,
                inactiveTrackColor: OrigenDatos.sql.fondo,
              ),
              Text('NoSQL',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: o == OrigenDatos.nosql
                          ? OrigenDatos.nosql.color
                          : Colors.black38)),
            ],
          ),
        );
      },
    );
  }
}

/// Franja de color bajo la App Bar que dice de dónde viene la lista.
class OrigenBanner extends StatelessWidget {
  const OrigenBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final o = store.origen;
        final repo = store.repositorio;
        final texto = repo == null
            ? '${o.etiqueta} · sin almacenamiento (solo memoria)'
            : '${o.etiqueta} · ${repo.ubicacion}';
        return Container(
          key: Key('banner_${o.name}'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: o.fondo,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: o.color.withAlpha(120)),
          ),
          child: Row(
            children: [
              Icon(o.icono, color: o.color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(texto,
                    style: TextStyle(
                        color: o.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
              ),
              if (store.cargandoDatos)
                SizedBox(
                  width: 16,
                  height: 16,
                  child:
                      CircularProgressIndicator(strokeWidth: 2, color: o.color),
                ),
            ],
          ),
        );
      },
    );
  }
}
