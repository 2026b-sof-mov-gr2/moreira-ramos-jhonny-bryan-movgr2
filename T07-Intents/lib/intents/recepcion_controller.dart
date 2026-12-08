import 'dart:async';

import 'package:flutter/foundation.dart';

import 'dato_compartido.dart';
import 'intents_service.dart';

/// Estado de la Sección B: el último dato recibido y un registro de eventos.
class RecepcionController extends ChangeNotifier {
  RecepcionController(this._servicio) {
    _sub = _servicio.compartidos.listen(recibir);
  }

  final IntentsService _servicio;
  late final StreamSubscription<DatoCompartido> _sub;

  DatoCompartido? _actual;
  final List<DatoCompartido> _registro = [];
  int _sinVer = 0;

  /// Último dato. Solo uno a la vez: si llega texto se descarta la imagen
  /// anterior y viceversa (validación de datos del taller).
  DatoCompartido? get actual => _actual;
  TextoCompartido? get texto => _actual is TextoCompartido ? _actual as TextoCompartido : null;
  ImagenCompartida? get imagen => _actual is ImagenCompartida ? _actual as ImagenCompartida : null;
  List<DatoCompartido> get registro => List.unmodifiable(_registro);
  int get sinVer => _sinVer;

  /// Consulta el Intent de arranque (app abierta desde "Compartir").
  Future<void> cargarInicial() async {
    final dato = await _servicio.datosIniciales();
    if (dato != null) recibir(dato);
  }

  void recibir(DatoCompartido dato) {
    _actual = dato;
    _registro.insert(0, dato);
    if (_registro.length > 6) _registro.removeLast();
    _sinVer++;
    notifyListeners();
  }

  void marcarVisto() {
    if (_sinVer == 0) return;
    _sinVer = 0;
    notifyListeners();
  }

  void limpiar() {
    _actual = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
