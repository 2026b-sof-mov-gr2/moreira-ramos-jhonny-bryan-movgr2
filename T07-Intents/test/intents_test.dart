import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intents_nativos/intents/dato_compartido.dart';
import 'package:intents_nativos/intents/intents_service.dart';
import 'package:intents_nativos/main.dart';

const _canal = MethodChannel('epn/intents');
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Simula la parte de Kotlin. Guarda las llamadas recibidas.
class _Nativo {
  final llamadas = <MethodCall>[];
  Object? Function(MethodCall c)? responder;

  void instalar() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _canal,
      (c) async {
        llamadas.add(c);
        return responder?.call(c);
      },
    );
  }

  /// Kotlin → Dart (onNewIntent).
  Future<void> compartir(Map<String, Object?> datos) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'epn/intents',
      const StandardMethodCodec().encodeMethodCall(MethodCall('compartido', datos)),
      (_) {},
    );
  }
}

Future<void> _abrir(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(IntentsApp(servicio: IntentsService()));
  await t.pumpAndSettle();
}

Future<void> _irAEntrantes(WidgetTester t) async {
  await t.tap(find.byKey(const Key('tabEntrantes')));
  await t.pumpAndSettle();
}

Future<void> _cerrarSnack(WidgetTester t) async {
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
}

void main() {
  late _Nativo nativo;

  setUp(() {
    nativo = _Nativo()..instalar();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _canal,
      null,
    );
  });

  group('Sección A · Salientes', () {
    testWidgets('Iniciar DIAL envía tel: con el número', (t) async {
      nativo.responder = (c) => c.method == 'marcar' ? 'tel:${c.arguments['numero']}' : null;
      await _abrir(t);
      await t.tap(find.byKey(const Key('btnDial')));
      await t.pumpAndSettle();
      final marcar = nativo.llamadas.where((c) => c.method == 'marcar').single;
      expect(marcar.arguments['numero'], '0987654321');
      expect(find.text('Enviado: Intent(ACTION_DIAL, tel:0987654321)'), findsOneWidget);
    });

    testWidgets('Número inválido no llama a Android', (t) async {
      await _abrir(t);
      await t.enterText(find.byKey(const Key('campoTelefono')), '12ab');
      await t.tap(find.byKey(const Key('btnDial')));
      await t.pumpAndSettle();
      expect(nativo.llamadas.where((c) => c.method == 'marcar'), isEmpty);
      expect(find.textContaining('7 a 15 dígitos'), findsOneWidget);
    });

    testWidgets('Tomar foto muestra la miniatura devuelta', (t) async {
      nativo.responder = (c) => c.method == 'tomarFoto'
          ? {'bytes': Uint8List.fromList(_png), 'ancho': 1, 'alto': 1}
          : null;
      await _abrir(t);
      await t.tap(find.byKey(const Key('btnFoto')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('imagenMiniatura')), findsOneWidget);
      expect(find.textContaining('Miniatura recibida: 1×1 px'), findsOneWidget);
    });

    testWidgets('Foto cancelada y cámara inexistente', (t) async {
      nativo.responder = (c) => null;
      await _abrir(t);
      await t.tap(find.byKey(const Key('btnFoto')));
      await t.pumpAndSettle();
      expect(find.textContaining('Captura cancelada'), findsOneWidget);

      nativo.responder = (c) => throw PlatformException(
        code: 'SIN_CAMARA',
        message: 'No hay una app de cámara en este dispositivo.',
      );
      await t.tap(find.byKey(const Key('btnFoto')));
      await t.pumpAndSettle();
      expect(find.text('No hay una app de cámara en este dispositivo.'), findsOneWidget);
    });
  });

  group('Sección B · Entrantes', () {
    testWidgets('Arranque en frío con texto compartido', (t) async {
      nativo.responder = (c) => c.method == 'datosIniciales'
          ? {
              'tipo': 'texto',
              'texto': 'https://www.epn.edu.ec',
              'mime': 'text/plain',
              'origen': 'arranque',
            }
          : null;
      await _abrir(t);
      expect(find.byKey(const Key('textoRecibido')), findsOneWidget);
      expect(find.text('https://www.epn.edu.ec'), findsOneWidget);
      expect(find.text('Enlace'), findsOneWidget);
      expect(find.textContaining('Arranque en frío'), findsWidgets);
      await _cerrarSnack(t);
    });

    testWidgets('En caliente: imagen limpia el texto y viceversa', (t) async {
      await _abrir(t);
      await _irAEntrantes(t);
      expect(find.text('Estado: Esperando datos externos…'), findsOneWidget);

      await nativo.compartir({
        'tipo': 'texto',
        'texto': 'Chisme del día',
        'mime': 'text/plain',
        'origen': 'en_caliente',
      });
      await t.pumpAndSettle();
      expect(find.text('Chisme del día'), findsOneWidget);
      expect(find.text('El dato actual es texto: no hay imagen.'), findsOneWidget);

      await nativo.compartir({
        'tipo': 'imagen',
        'bytes': Uint8List.fromList(_png),
        'uri': 'content://media/external/images/media/42',
        'mime': 'image/jpeg',
        'ancho': 1,
        'alto': 1,
        'nombre': 'foto.jpg',
        'tamano': 2048,
        'origen': 'en_caliente',
      });
      await t.pumpAndSettle();
      expect(find.text('Chisme del día'), findsNothing);
      expect(find.byKey(const Key('avisoBinario')), findsOneWidget);
      expect(find.byKey(const Key('imagenRecibida')), findsOneWidget);
      expect(find.text('content://media/external/images/media/42'), findsOneWidget);
      expect(find.textContaining('App abierta (onNewIntent)'), findsWidgets);
      await _cerrarSnack(t);
    });

    testWidgets('Dato inválido muestra el error y Limpiar vuelve a esperar', (t) async {
      await _abrir(t);
      await nativo.compartir({
        'tipo': 'error',
        'mensaje': 'Tipo no soportado: application/pdf',
        'mime': 'application/pdf',
        'origen': 'en_caliente',
      });
      await t.pumpAndSettle();
      expect(find.text('Estado: Tipo no soportado: application/pdf'), findsOneWidget);
      await _cerrarSnack(t);
      await t.tap(find.byKey(const Key('btnLimpiar')));
      await t.pumpAndSettle();
      expect(find.text('Estado: Esperando datos externos…'), findsOneWidget);
    });
  });

  group('Lógica', () {
    test('validarNumero', () {
      expect(IntentsService.validarNumero('098 765-4321'), '0987654321');
      expect(IntentsService.validarNumero('+593987654321'), '+593987654321');
      expect(IntentsService.validarNumero('123'), isNull);
      expect(IntentsService.validarNumero('09a7654321'), isNull);
    });

    test('Imagen sin bytes se convierte en error', () {
      final d = DatoCompartido.desdeMapa({'tipo': 'imagen', 'mime': 'image/png'});
      expect(d, isA<ErrorCompartido>());
    });
  });
}
