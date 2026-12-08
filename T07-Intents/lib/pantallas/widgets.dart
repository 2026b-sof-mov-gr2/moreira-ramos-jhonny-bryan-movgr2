import 'package:flutter/material.dart';

class Encabezado extends StatelessWidget {
  const Encabezado({super.key, required this.titulo, required this.subtitulo});

  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo.toUpperCase(),
          style: tema.textTheme.labelLarge?.copyWith(
            color: tema.colorScheme.secondary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitulo, style: tema.textTheme.bodyMedium),
      ],
    );
  }
}

/// Tarjeta numerada para cada panel del taller.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.numero,
    required this.titulo,
    required this.accion,
    required this.child,
  });

  final int numero;
  final String titulo;
  final String accion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: tema.colorScheme.primary,
                  child: Text(
                    '$numero',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        accion,
                        style: tema.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          color: tema.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
