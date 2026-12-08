import 'dart:async';

import 'package:flutter/material.dart';

import '../intents/dato_compartido.dart';
import '../intents/intents_service.dart';
import '../intents/recepcion_controller.dart';
import 'entrantes_screen.dart';
import 'salientes_screen.dart';

/// Dos pestañas: Acciones Salientes (delegación) y Zonas de Recepción.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key, required this.servicio, required this.recepcion});

  final IntentsService servicio;
  final RecepcionController recepcion;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late final StreamSubscription<DatoCompartido> _sub;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (_tabs.index == 1) widget.recepcion.marcarVisto();
    });
    // Datos que llegan con la app abierta: ir a la pestaña de recepción.
    _sub = widget.servicio.compartidos.listen(_mostrarRecepcion);
    // Datos con los que Android arrancó la app.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.recepcion.cargarInicial();
      final dato = widget.recepcion.actual;
      if (dato != null && mounted) _mostrarRecepcion(dato);
    });
  }

  void _mostrarRecepcion(DatoCompartido dato) {
    if (!mounted) return;
    _tabs.animateTo(1);
    widget.recepcion.marcarVisto();
    final que = switch (dato) {
      TextoCompartido() => 'Texto recibido',
      ImagenCompartida() => 'Imagen recibida',
      ErrorCompartido() => 'Dato no válido',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$que · ${dato.origen.etiqueta}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  void dispose() {
    _sub.cancel();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Intents nativos', style: TextStyle(fontWeight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(key: Key('tabSalientes'), icon: Icon(Icons.call_made), text: 'Salientes'),
            Tab(
              key: const Key('tabEntrantes'),
              icon: ListenableBuilder(
                listenable: widget.recepcion,
                builder: (_, _) => Badge(
                  isLabelVisible: widget.recepcion.sinVer > 0,
                  label: Text('${widget.recepcion.sinVer}'),
                  child: const Icon(Icons.call_received),
                ),
              ),
              text: 'Entrantes',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          SalientesScreen(servicio: widget.servicio),
          EntrantesScreen(recepcion: widget.recepcion),
        ],
      ),
    );
  }
}
