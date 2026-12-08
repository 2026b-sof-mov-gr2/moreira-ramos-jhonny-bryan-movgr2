import 'package:flutter/material.dart';

import '../intents/dato_compartido.dart';
import '../intents/recepcion_controller.dart';
import 'widgets.dart';

String _hora(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

/// Sección B · Módulo de Intents entrantes (filtros del AndroidManifest).
class EntrantesScreen extends StatelessWidget {
  const EntrantesScreen({super.key, required this.recepcion});

  final RecepcionController recepcion;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: recepcion,
      builder: (context, _) {
        final actual = recepcion.actual;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            const Encabezado(
              titulo: 'Módulo: Intents entrantes',
              subtitulo: 'Comparte un texto o una foto desde otra app y elige "Intents EPN".',
            ),
            const SizedBox(height: 16),
            _Estado(dato: actual, onLimpiar: actual == null ? null : recepcion.limpiar),
            const SizedBox(height: 16),
            _CajaTexto(dato: actual),
            const SizedBox(height: 16),
            _ContenedorImagen(dato: actual),
            if (recepcion.registro.isNotEmpty) ...[
              const SizedBox(height: 16),
              _Registro(registro: recepcion.registro),
            ],
          ],
        );
      },
    );
  }
}

class _Estado extends StatelessWidget {
  const _Estado({required this.dato, required this.onLimpiar});

  final DatoCompartido? dato;
  final VoidCallback? onLimpiar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final (icono, color, titulo) = switch (dato) {
      null => (Icons.hourglass_empty, const Color(0xFF7A74A8), 'Esperando datos externos…'),
      TextoCompartido(:final mime) => (
        Icons.text_snippet_outlined,
        tema.colorScheme.primary,
        'Texto recibido · $mime',
      ),
      ImagenCompartida(:final mime) => (
        Icons.image_outlined,
        tema.colorScheme.secondary,
        'Imagen recibida · $mime',
      ),
      ErrorCompartido(:final mensaje) => (Icons.error_outline, tema.colorScheme.error, mensaje),
    };
    return Card(
      key: const Key('tarjetaEstado'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Icon(icono, color: color, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estado: $titulo',
                    key: const Key('textoEstado'),
                    style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (dato != null)
                    Text(
                      '${dato!.origen.etiqueta} · ${_hora(dato!.recibido)}',
                      key: const Key('textoOrigen'),
                      style: tema.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            IconButton(
              key: const Key('btnLimpiar'),
              tooltip: 'Limpiar',
              onPressed: onLimpiar,
              icon: const Icon(Icons.clear_all),
            ),
          ],
        ),
      ),
    );
  }
}

class _CajaTexto extends StatelessWidget {
  const _CajaTexto({required this.dato});

  final DatoCompartido? dato;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final Widget contenido = switch (dato) {
      TextoCompartido(:final texto, :final asunto, :final esEnlace) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (esEnlace)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Chip(
                avatar: Icon(Icons.link, size: 18),
                label: Text('Enlace'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          if (asunto != null && asunto.isNotEmpty && asunto != texto)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(asunto, style: tema.textTheme.titleSmall),
            ),
          SelectableText(texto, key: const Key('textoRecibido'), style: tema.textTheme.bodyLarge),
        ],
      ),
      ImagenCompartida(:final mime) => _Aviso(
        key: const Key('avisoBinario'),
        icono: Icons.memory,
        texto: 'El dato actual es un archivo binario ($mime). La caja de texto se limpió.',
      ),
      _ => const _Aviso(
        icono: Icons.short_text,
        texto: 'Aquí aparecerá el texto o enlace compartido (text/plain).',
      ),
    };
    return Panel(
      numero: 1,
      titulo: 'Receptor de Chismes',
      accion: 'ACTION_SEND · text/plain',
      child: Container(
        key: const Key('cajaTexto'),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F7FC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE3E0F2)),
        ),
        child: contenido,
      ),
    );
  }
}

class _ContenedorImagen extends StatelessWidget {
  const _ContenedorImagen({required this.dato});

  final DatoCompartido? dato;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final imagen = dato is ImagenCompartida ? dato as ImagenCompartida : null;
    return Panel(
      numero: 2,
      titulo: 'Lector de Imágenes',
      accion: 'ACTION_SEND · image/*',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            key: const Key('contenedorImagen'),
            duration: const Duration(milliseconds: 250),
            height: imagen == null ? 140 : 280,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B3A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: imagen != null
                ? Image.memory(
                    imagen.bytes,
                    key: const Key('imagenRecibida'),
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  )
                : Center(
                    child: Text(
                      dato is TextoCompartido
                          ? 'El dato actual es texto: no hay imagen.'
                          : 'Contenedor dinámico para la imagen recibida',
                      key: const Key('avisoSinImagen'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFC9C4EA)),
                    ),
                  ),
          ),
          if (imagen != null) ...[
            const SizedBox(height: 10),
            Text(
              [
                if (imagen.nombre != null) imagen.nombre!,
                '${imagen.ancho}×${imagen.alto} px',
                if (imagen.tamano != null) formatoBytes(imagen.tamano!),
              ].join(' · '),
              style: tema.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              imagen.uri,
              key: const Key('uriImagen'),
              style: tema.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Registro extends StatelessWidget {
  const _Registro({required this.registro});

  final List<DatoCompartido> registro;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Últimos Intents recibidos',
          style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        for (final d in registro)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Icon(switch (d) {
                  TextoCompartido() => Icons.text_snippet_outlined,
                  ImagenCompartida() => Icons.image_outlined,
                  ErrorCompartido() => Icons.error_outline,
                }, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_hora(d.recibido)} · ${d.mime} · ${d.origen.etiqueta}',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({super.key, required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, color: const Color(0xFF7A74A8)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(texto, style: const TextStyle(color: Color(0xFF5B5680))),
        ),
      ],
    );
  }
}
