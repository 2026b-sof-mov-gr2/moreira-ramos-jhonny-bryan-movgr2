import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'post.dart';
import 'posts_api.dart';

enum EstadoRed { inactivo, cargando, exito, error }

/// Módulo 1 · Comunicación de red con JSONPlaceholder (GET y PUT).
class RedScreen extends StatefulWidget {
  final PostsApi? api;
  const RedScreen({super.key, this.api});

  @override
  State<RedScreen> createState() => _RedScreenState();
}

class _RedScreenState extends State<RedScreen> {
  late final PostsApi _api = widget.api ?? PostsApi();
  final _id = TextEditingController(text: '1');
  final _titulo = TextEditingController();
  final _cuerpo = TextEditingController();

  EstadoRed _estado = EstadoRed.inactivo;
  String? _operacion; // 'GET' o 'PUT' en curso o último
  String? _mensaje;
  Post? _post; // último post cargado con GET
  RespuestaPost? _respuestaPut;
  DateTime? _hora;

  bool get _cargando => _estado == EstadoRed.cargando;

  @override
  void dispose() {
    _id.dispose();
    _titulo.dispose();
    _cuerpo.dispose();
    if (widget.api == null) _api.cerrar();
    super.dispose();
  }

  Future<void> _obtener() async {
    FocusScope.of(context).unfocus();
    final id = int.tryParse(_id.text.trim());
    if (id == null || id < PostsApi.minId || id > PostsApi.maxId) {
      setState(() {
        _estado = EstadoRed.error;
        _operacion = 'GET';
        _mensaje = 'Escribe un ID entre ${PostsApi.minId} y ${PostsApi.maxId}: '
            'JSONPlaceholder solo tiene 100 posts.';
      });
      return;
    }
    setState(() {
      _estado = EstadoRed.cargando;
      _operacion = 'GET';
      _mensaje = null;
      _respuestaPut = null;
    });
    try {
      final r = await _api.obtener(id);
      if (!mounted) return;
      setState(() {
        _post = r.post;
        _titulo.text = r.post.title;
        _cuerpo.text = r.post.body;
        _estado = EstadoRed.exito;
        _hora = DateTime.now();
        _mensaje = 'GET /posts/$id · ${r.codigo} OK';
      });
    } on RedException catch (e) {
      if (!mounted) return;
      setState(() {
        _estado = EstadoRed.error;
        _mensaje = e.mensaje;
        if (e.codigo == 404) {
          _post = null;
          _titulo.clear();
          _cuerpo.clear();
        }
      });
    }
  }

  Future<void> _actualizar() async {
    FocusScope.of(context).unfocus();
    final p = _post;
    if (p == null) return;
    if (_titulo.text.trim().isEmpty) {
      toast(context, 'El título no puede quedar vacío', error: true);
      return;
    }
    setState(() {
      _estado = EstadoRed.cargando;
      _operacion = 'PUT';
      _mensaje = null;
    });
    try {
      final r = await _api.actualizar(
          p.copyWith(title: _titulo.text.trim(), body: _cuerpo.text.trim()));
      if (!mounted) return;
      setState(() {
        _respuestaPut = r;
        _post = r.post;
        // La vista se actualiza con lo que confirmó el servidor.
        _titulo.text = r.post.title;
        _cuerpo.text = r.post.body;
        _estado = EstadoRed.exito;
        _hora = DateTime.now();
        _mensaje =
            'PUT /posts/${r.post.id} · ${r.codigo} OK · post actualizado';
      });
      toast(context, 'Servidor respondió ${r.codigo} OK: post actualizado');
    } on RedException catch (e) {
      if (!mounted) return;
      setState(() {
        _estado = EstadoRed.error;
        _mensaje = e.mensaje;
      });
    }
  }

  String _hhmmss(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:'
      '${d.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final hayPost = _post != null;
    final editable = hayPost && !_cargando;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Red · JSONPlaceholder'),
        bottom: _cargando
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(minHeight: 4),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const Text(
            'Consulta y actualiza un post de la API de pruebas '
            'jsonplaceholder.typicode.com.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SectionTitle('Consulta'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('campoId'),
                  controller: _id,
                  enabled: !_cargando,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onSubmitted: (_) => _obtener(),
                  decoration: const InputDecoration(
                    labelText: 'ID del post (1–100)',
                    prefixIcon: Icon(Icons.tag_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  key: const Key('btnObtener'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: _cargando ? null : _obtener,
                  icon: _cargando && _operacion == 'GET'
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.download_rounded),
                  label: const Text('Obtener'),
                ),
              ),
            ],
          ),
          if (_mensaje != null) ...[
            const SizedBox(height: 14),
            _Banner(
              exito: _estado == EstadoRed.exito,
              texto: _mensaje!,
              hora: _estado == EstadoRed.exito && _hora != null
                  ? _hhmmss(_hora!)
                  : null,
            ),
          ],
          const SectionTitle('Post'),
          if (hayPost)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('id ${_post!.id} · userId ${_post!.userId}',
                  style: const TextStyle(color: AppColors.textMuted)),
            ),
          TextField(
            key: const Key('campoTitulo'),
            controller: _titulo,
            enabled: editable,
            maxLines: 2,
            minLines: 1,
            decoration: const InputDecoration(
              labelText: 'title',
              prefixIcon: Icon(Icons.title_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('campoCuerpo'),
            controller: _cuerpo,
            enabled: editable,
            maxLines: 6,
            minLines: 3,
            decoration: const InputDecoration(
              labelText: 'body',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('btnActualizar'),
            onPressed: editable ? _actualizar : null,
            icon: _cargando && _operacion == 'PUT'
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.cloud_upload_rounded),
            label: Text(_cargando && _operacion == 'PUT'
                ? 'Enviando PUT…'
                : 'Actualizar'),
          ),
          if (!hayPost)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Primero obtén un post para poder editarlo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ),
          if (_respuestaPut != null) ...[
            const SectionTitle('Respuesta del servidor (PUT)'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                const JsonEncoder.withIndent('  ')
                    .convert(jsonDecode(_respuestaPut!.cuerpo)),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  color: Color(0xFFE9E4FF),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'JSONPlaceholder no guarda el cambio: si vuelves a pedir el '
              'mismo ID, regresa el texto original.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final bool exito;
  final String texto;
  final String? hora;
  const _Banner({required this.exito, required this.texto, this.hora});

  @override
  Widget build(BuildContext context) {
    final color = exito ? AppColors.success : AppColors.danger;
    return Container(
      key: Key(exito ? 'bannerExito' : 'bannerError'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Row(
        children: [
          Icon(exito ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto,
                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
          if (hora != null)
            Text(hora!,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }
}
