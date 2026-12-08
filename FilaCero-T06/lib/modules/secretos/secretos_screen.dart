import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'secretos_service.dart';

/// Módulo 3 · Gestión de Secretos y Configuración.
/// Funciona por conocimiento previo de la llave: no hay listas.
class SecretosScreen extends StatefulWidget {
  final SecretosService? servicio;
  const SecretosScreen({super.key, this.servicio});

  @override
  State<SecretosScreen> createState() => _SecretosScreenState();
}

class _SecretosScreenState extends State<SecretosScreen> {
  late final SecretosService _srv = widget.servicio ?? SecretosService();
  final _llave = TextEditingController();
  final _valor = TextEditingController();
  Mecanismo _mecanismo = Mecanismo.encrypted;
  bool _verValor = false;
  bool _ocupado = false;

  // Resultado de la última operación
  String? _titulo;
  String? _detalle;
  bool _ok = true;
  String? _valorRecuperado;
  bool _verRecuperado = false;

  @override
  void dispose() {
    _llave.dispose();
    _valor.dispose();
    super.dispose();
  }

  void _limpiarResultado() {
    _titulo = null;
    _detalle = null;
    _valorRecuperado = null;
    _verRecuperado = false;
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    final err = SecretosService.validarLlave(_llave.text);
    if (err != null) return toast(context, err, error: true);
    if (_valor.text.isEmpty) {
      return toast(context, 'Escribe el valor que quieres guardar',
          error: true);
    }
    setState(() {
      _ocupado = true;
      _limpiarResultado();
    });
    try {
      await _srv.guardar(_mecanismo, _llave.text, _valor.text);
      if (!mounted) return;
      setState(() {
        _ok = true;
        _titulo = 'Guardado en ${_mecanismo.nombre}';
        _detalle = 'Llave «${_llave.text.trim()}». Si ya existía, se '
            'reemplazó su valor.';
        _valor.clear();
      });
      toast(context, 'Secreto guardado en ${_mecanismo.nombre}');
    } on SecretoException catch (e) {
      if (!mounted) return;
      setState(() {
        _ok = false;
        _titulo = 'No se pudo guardar';
        _detalle = e.mensaje;
      });
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _recuperar() async {
    FocusScope.of(context).unfocus();
    final err = SecretosService.validarLlave(_llave.text);
    if (err != null) return toast(context, err, error: true);
    setState(() {
      _ocupado = true;
      _limpiarResultado();
    });
    try {
      final v = await _srv.recuperar(_mecanismo, _llave.text);
      if (!mounted) return;
      setState(() {
        if (v == null) {
          _ok = false;
          _titulo = 'Secreto no encontrado';
          _detalle = 'No hay un valor con la llave «${_llave.text.trim()}» '
              'en ${_mecanismo.nombre}.';
        } else {
          _ok = true;
          _titulo = 'Recuperado de ${_mecanismo.nombre}';
          _valorRecuperado = v;
        }
      });
    } on SecretoException catch (e) {
      if (!mounted) return;
      setState(() {
        _ok = false;
        _titulo = 'No se pudo recuperar';
        _detalle = e.mensaje;
      });
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Secretos y configuración')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const Text(
            'Guarda un valor con una llave y recupéralo después escribiendo '
            'la misma llave. La app nunca muestra la lista de llaves.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SectionTitle('Compartimento de Android'),
          SegmentedButton<Mecanismo>(
            key: const Key('selectorMecanismo'),
            showSelectedIcon: false,
            segments: [
              for (final m in Mecanismo.values)
                ButtonSegment(value: m, label: Text(m.corto)),
            ],
            selected: {_mecanismo},
            onSelectionChanged: _ocupado
                ? null
                : (s) => setState(() {
                      _mecanismo = s.first;
                      _limpiarResultado();
                    }),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _mecanismo == Mecanismo.encrypted
                  ? AppColors.primaryLight
                  : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                    _mecanismo == Mecanismo.encrypted
                        ? Icons.lock_rounded
                        : Icons.settings_rounded,
                    color: AppColors.primary,
                    size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '${_mecanismo.nombre}\n',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(
                        text: _mecanismo.descripcion,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ])),
                ),
              ],
            ),
          ),
          const SectionTitle('Llave y valor'),
          TextField(
            key: const Key('campoLlave'),
            controller: _llave,
            enabled: !_ocupado,
            decoration: const InputDecoration(
              labelText: 'Llave (Key)',
              hintText: 'Ej. token_sesion',
              prefixIcon: Icon(Icons.key_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('campoValor'),
            controller: _valor,
            enabled: !_ocupado,
            obscureText: !_verValor,
            decoration: InputDecoration(
              labelText: 'Valor (Value) · solo para Guardar',
              prefixIcon: const Icon(Icons.password_rounded),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _verValor = !_verValor),
                icon: Icon(_verValor
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('btnGuardar'),
                  onPressed: _ocupado ? null : _guardar,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Guardar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('btnRecuperar'),
                  onPressed: _ocupado ? null : _recuperar,
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Recuperar'),
                ),
              ),
            ],
          ),
          if (_ocupado)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: LinearProgressIndicator(),
            ),
          if (_titulo != null) ...[
            const SizedBox(height: 20),
            Container(
              key: Key(_ok ? 'resultadoOk' : 'resultadoError'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:
                    (_ok ? AppColors.success : AppColors.danger).withAlpha(22),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: (_ok ? AppColors.success : AppColors.danger)
                        .withAlpha(90)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                          _ok
                              ? Icons.check_circle_rounded
                              : Icons.search_off_rounded,
                          color: _ok ? AppColors.success : AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_titulo!,
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _ok
                                    ? AppColors.success
                                    : AppColors.danger)),
                      ),
                    ],
                  ),
                  if (_detalle != null) ...[
                    const SizedBox(height: 6),
                    Text(_detalle!),
                  ],
                  if (_valorRecuperado != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _verRecuperado
                                ? _valorRecuperado!
                                : '•' * _valorRecuperado!.length.clamp(4, 24),
                            key: const Key('valorRecuperado'),
                            style: const TextStyle(
                                fontFamily: 'monospace', fontSize: 16),
                          ),
                        ),
                        IconButton(
                          key: const Key('btnVerRecuperado'),
                          onPressed: () =>
                              setState(() => _verRecuperado = !_verRecuperado),
                          icon: Icon(_verRecuperado
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
