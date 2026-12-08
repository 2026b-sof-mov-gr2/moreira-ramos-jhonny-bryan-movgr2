import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fila_cero_crud/data/app_store.dart';
import 'package:fila_cero_crud/data/models.dart';
import 'package:fila_cero_crud/modules/persistencia/pedido_mapper.dart';
import 'package:fila_cero_crud/modules/persistencia/pedido_repository.dart';
import 'package:fila_cero_crud/modules/red/posts_api.dart';
import 'package:fila_cero_crud/modules/red/red_screen.dart';
import 'package:fila_cero_crud/modules/secretos/secretos_screen.dart';
import 'package:fila_cero_crud/modules/secretos/secretos_service.dart';
import 'package:fila_cero_crud/theme/app_theme.dart';

Widget _app(Widget w) => MaterialApp(theme: AppTheme.light, home: w);

void main() {
  // ------------------------------------------------------------ Módulo 1
  group('Módulo 1 · Red', () {
    Map<String, dynamic> post1 = {
      'userId': 1,
      'id': 1,
      'title': 'sunt aut facere',
      'body': 'quia et suscipit',
    };

    testWidgets('GET llena el formulario y PUT confirma con 200', (t) async {
      t.view.physicalSize = const Size(1080, 4800);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      final metodos = <String>[];
      final api = PostsApi(
        cliente: MockClient((req) async {
          metodos.add('${req.method} ${req.url.path}');
          if (req.method == 'GET') {
            return http.Response(jsonEncode(post1), 200);
          }
          expect(req.headers['Content-Type'], contains('application/json'));
          // Eco en UTF-8, como JSONPlaceholder.
          return http.Response.bytes(utf8.encode(req.body), 200, headers: {
            'content-type': 'application/json; charset=utf-8',
          });
        }),
      );
      await t.pumpWidget(_app(RedScreen(api: api)));
      await t.tap(find.byKey(const Key('btnObtener')));
      await t.pumpAndSettle();
      expect(find.text('sunt aut facere'), findsOneWidget);
      expect(find.textContaining('GET /posts/1 · 200 OK'), findsOneWidget);

      await t.enterText(find.byKey(const Key('campoTitulo')), 'Título nuevo');
      await t.tap(find.byKey(const Key('btnActualizar')));
      await t.pumpAndSettle();
      expect(metodos, ['GET /posts/1', 'PUT /posts/1']);
      expect(find.byKey(const Key('bannerExito')), findsOneWidget);
      expect(find.textContaining('PUT /posts/1 · 200 OK'), findsOneWidget);
      expect(find.textContaining('"title": "Título nuevo"'), findsOneWidget);
    });

    testWidgets('los campos se deshabilitan mientras la petición viaja',
        (t) async {
      final espera = Completer<http.Response>();
      final api = PostsApi(cliente: MockClient((_) => espera.future));
      await t.pumpWidget(_app(RedScreen(api: api)));
      await t.tap(find.byKey(const Key('btnObtener')));
      await t.pump();
      final campoId = t.widget<TextField>(find.byKey(const Key('campoId')));
      final boton = t.widget<FilledButton>(find.byKey(const Key('btnObtener')));
      expect(campoId.enabled, isFalse);
      expect(boton.onPressed, isNull);
      espera.complete(http.Response(jsonEncode(post1), 200));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byKey(const Key('campoTitulo'))).enabled,
          isTrue);
    });

    testWidgets('ID fuera de 1–100 no llama a la API; 404 avisa', (t) async {
      var llamadas = 0;
      final api = PostsApi(cliente: MockClient((_) async {
        llamadas++;
        return http.Response('{}', 404);
      }));
      await t.pumpWidget(_app(RedScreen(api: api)));
      await t.enterText(find.byKey(const Key('campoId')), '150');
      await t.tap(find.byKey(const Key('btnObtener')));
      await t.pumpAndSettle();
      expect(llamadas, 0);
      expect(find.textContaining('solo tiene 100 posts'), findsOneWidget);

      await t.enterText(find.byKey(const Key('campoId')), '7');
      await t.tap(find.byKey(const Key('btnObtener')));
      await t.pumpAndSettle();
      expect(llamadas, 1);
      expect(find.textContaining('(404)'), findsOneWidget);
    });
  });

  // ------------------------------------------------------------ Módulo 2
  group('Módulo 2 · Persistencia dual', () {
    late MemoriaPedidoRepository sql;
    late MemoriaPedidoRepository nosql;

    setUp(() async {
      store.reloj = () => DateTime(2026, 11, 27, 11, 40); // viernes
      store.reiniciar();
      sql = MemoriaPedidoRepository('SQLite');
      nosql = MemoriaPedidoRepository('Hive CE');
      store.configurarPersistencia(
          {OrigenDatos.sql: sql, OrigenDatos.nosql: nosql});
      await store.usarOrigen(OrigenDatos.sql);
      store.login('jhonny.moreira@epn.edu.ec', 'filacero123');
    });

    Pedido crear() => store.crearPedido(
          items: [
            ItemPedido(
                store.platos.firstWhere((p) => p.nombre == 'Jugo natural'), 2)
          ],
          retiro: DateTime(2026, 11, 27, 12, 30),
          metodoPago: metodosPago.first,
          paraLlevar: true,
          nota: 'sin hielo',
        ).valor!;

    test('cada origen tiene sus propios pedidos', () async {
      expect(store.pedidos.map((p) => p.codigo), ['S-26']); // semilla
      final p = crear();
      expect(p.codigo, 'S-27');
      await store.esperarEscrituras();
      expect(sql.datos.keys, containsAll(['S-26', 'S-27']));
      expect(nosql.datos, isEmpty);

      await store.usarOrigen(OrigenDatos.nosql);
      expect(store.pedidos.map((p) => p.codigo), ['N-26']);
      expect(crear().codigo, 'N-27');
      await store.esperarEscrituras();
      expect(nosql.datos.keys, containsAll(['N-26', 'N-27']));
      expect(sql.datos.containsKey('N-27'), isFalse);

      await store.usarOrigen(OrigenDatos.sql);
      expect(store.pedidos.map((p) => p.codigo).toSet(), {'S-26', 'S-27'});
    });

    test('editar, cambiar estado y eliminar llegan a la base', () async {
      final p = crear();
      store.actualizarPedido(p,
          items: [ItemPedido(p.items.first.plato, 4)],
          retiro: DateTime(2026, 11, 27, 13, 0),
          metodoPago: metodosPago.first,
          paraLlevar: false,
          nota: '');
      await store.esperarEscrituras();
      expect((sql.datos['S-27']!['items'] as List).first['cantidad'], 4);

      store.avanzarEstado(p);
      await store.esperarEscrituras();
      expect(sql.datos['S-27']!['estado'], 'enPreparacion');

      final q = crear();
      expect(store.eliminarPedido(q), isNull);
      await store.esperarEscrituras();
      expect(sql.datos.containsKey(q.codigo), isFalse);
    });

    test('el mapeo ida y vuelta conserva el pedido', () {
      final p = crear();
      final copia = pedidoDesdeMapa(pedidoAMapa(p), store.platos);
      expect(copia.codigo, p.codigo);
      expect(copia.total, closeTo(p.total, 1e-9));
      expect(copia.retiro, p.retiro);
      expect(copia.paraLlevar, isTrue);
      expect(copia.nota, 'sin hielo');
      expect(copia.items.single.plato, same(p.items.single.plato));
    });
  });

  // ------------------------------------------------------------ Módulo 3
  group('Módulo 3 · Secretos', () {
    final cifrado = <String, String>{};

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      cifrado.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SecretosService.canal, (call) async {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        switch (call.method) {
          case 'guardar':
            cifrado[args['llave'] as String] = args['valor'] as String;
            return true;
          case 'leer':
            return cifrado[args['llave']];
        }
        return null;
      });
    });

    test('cada compartimento está aislado', () async {
      final s = SecretosService();
      await s.guardar(Mecanismo.encrypted, 'token_sesion', 'eyJhbGci');
      expect(
          await s.recuperar(Mecanismo.encrypted, 'token_sesion'), 'eyJhbGci');
      expect(await s.recuperar(Mecanismo.sharedPreferences, 'token_sesion'),
          isNull);
      await s.guardar(Mecanismo.sharedPreferences, 'tema', 'oscuro');
      expect(await s.recuperar(Mecanismo.sharedPreferences, 'tema'), 'oscuro');
      expect(await s.recuperar(Mecanismo.encrypted, 'tema'), isNull);
    });

    test('valida la llave', () {
      expect(SecretosService.validarLlave(''), isNotNull);
      expect(SecretosService.validarLlave('con espacio'), isNotNull);
      expect(SecretosService.validarLlave('token_sesion'), isNull);
    });

    testWidgets('pantalla: guardar, recuperar y "no encontrado"', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const SecretosScreen()));
      await t.enterText(find.byKey(const Key('campoLlave')), 'api_key');
      await t.enterText(find.byKey(const Key('campoValor')), 'abc123');
      await t.tap(find.byKey(const Key('btnGuardar')));
      await t.pumpAndSettle();
      expect(
          find.text('Guardado en EncryptedSharedPreferences'), findsOneWidget);

      // Espera a que se cierre el toast de "guardado".
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('btnRecuperar')));
      await t.pumpAndSettle();
      expect(find.text('Recuperado de EncryptedSharedPreferences'),
          findsOneWidget);
      await t.tap(find.byKey(const Key('btnVerRecuperado')));
      await t.pump();
      expect(find.text('abc123'), findsOneWidget);

      await t.tap(find.text('SharedPrefs'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('btnRecuperar')));
      await t.pumpAndSettle();
      expect(find.text('Secreto no encontrado'), findsOneWidget);
    });
  });
}
