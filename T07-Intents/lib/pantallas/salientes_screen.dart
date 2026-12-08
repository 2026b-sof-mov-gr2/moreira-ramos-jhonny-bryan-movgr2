import 'package:flutter/material.dart';

import '../intents/dato_compartido.dart';
import '../intents/intents_service.dart';
import 'widgets.dart';

/// Sección A · Módulo de Acciones Salientes (delegación al sistema).
class SalientesScreen extends StatefulWidget {
  const SalientesScreen({super.key, required this.servicio});

  final IntentsService servicio;

  @override
  State<SalientesScreen> createState() => _SalientesScreenState();
}

class _SalientesScreenState extends State<SalientesScreen> with AutomaticKeepAliveClientMixin {
  final _telefono = TextEditingController(text: '0987654321');
  String? _errorTelefono;
  String? _ultimoUri;

  Miniatura? _miniatura;
  bool _esperandoCamara = false;
  String? _estadoFoto;
  bool _fotoConError = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _marcar() async {
    FocusScope.of(context).unfocus();
    final numero = IntentsService.validarNumero(_telefono.text);
    if (numero == null) {
      setState(() => _errorTelefono = 'Ingresa de 7 a 15 dígitos (puede iniciar con +)');
      return;
    }
    setState(() => _errorTelefono = null);
    try {
      final uri = await widget.servicio.marcar(numero);
      if (mounted) setState(() => _ultimoUri = uri);
    } on IntentException catch (e) {
      if (mounted) setState(() => _errorTelefono = e.mensaje);
    }
  }

  Future<void> _tomarFoto() async {
    setState(() {
      _esperandoCamara = true;
      _estadoFoto = 'Esperando a la cámara… (Activity Result)';
      _fotoConError = false;
    });
    try {
      final foto = await widget.servicio.tomarFoto();
      if (!mounted) return;
      setState(() {
        if (foto == null) {
          _estadoFoto = 'Captura cancelada: se conserva la miniatura anterior.';
        } else {
          _miniatura = foto;
          _estadoFoto =
              'Miniatura recibida: ${foto.ancho}×${foto.alto} px · ${formatoBytes(foto.bytes.length)}';
        }
      });
    } on IntentException catch (e) {
      if (mounted) {
        setState(() {
          _estadoFoto = e.mensaje;
          _fotoConError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _esperandoCamara = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        const Encabezado(
          titulo: 'Módulo: Intents salientes',
          subtitulo: 'La app delega la acción a otra app del sistema.',
        ),
        const SizedBox(height: 16),
        // ------------------------- Panel 1 -------------------------
        Panel(
          numero: 1,
          titulo: 'Llamador Misterioso',
          accion: 'Intent.ACTION_DIAL · tel:',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('campoTelefono'),
                controller: _telefono,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Teléfono',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: _errorTelefono,
                ),
                onSubmitted: (_) => _marcar(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('btnDial'),
                onPressed: _marcar,
                icon: const Icon(Icons.dialpad),
                label: const Text('Iniciar DIAL'),
              ),
              if (_ultimoUri != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Enviado: Intent(ACTION_DIAL, $_ultimoUri)',
                  key: const Key('uriDial'),
                  style: tema.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // ------------------------- Panel 2 -------------------------
        Panel(
          numero: 2,
          titulo: 'Foto Express',
          accion: 'MediaStore.ACTION_IMAGE_CAPTURE',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: const Key('contenedorMiniatura'),
                width: 140,
                height: 140,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDEBF8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD5D0EE)),
                ),
                child: _esperandoCamara
                    ? const Center(child: CircularProgressIndicator())
                    : _miniatura == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined, size: 40, color: Color(0xFF7A74A8)),
                          SizedBox(height: 4),
                          Text('Miniatura', style: TextStyle(color: Color(0xFF7A74A8))),
                        ],
                      )
                    : Image.memory(
                        _miniatura!.bytes,
                        key: const Key('imagenMiniatura'),
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      key: const Key('btnFoto'),
                      onPressed: _esperandoCamara ? null : _tomarFoto,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Tomar foto'),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _estadoFoto ?? 'Abre la cámara del sistema y espera el resultado con la miniatura (Bitmap).',
                      key: const Key('estadoFoto'),
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: _fotoConError ? tema.colorScheme.error : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
