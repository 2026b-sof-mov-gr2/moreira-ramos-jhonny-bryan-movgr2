import 'package:flutter/material.dart';

import 'intents/intents_service.dart';
import 'intents/recepcion_controller.dart';
import 'pantallas/inicio_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(IntentsApp(servicio: IntentsService()));
}

/// T.07 · Comunicación inter-app mediante Intents nativos (Flutter + Kotlin).
class IntentsApp extends StatefulWidget {
  const IntentsApp({super.key, required this.servicio});

  final IntentsService servicio;

  @override
  State<IntentsApp> createState() => _IntentsAppState();
}

class _IntentsAppState extends State<IntentsApp> {
  late final RecepcionController _recepcion = RecepcionController(widget.servicio);

  @override
  void dispose() {
    _recepcion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const indigo = Color(0xFF3B2FC9);
    return MaterialApp(
      title: 'Intents EPN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: indigo,
          primary: indigo,
          secondary: const Color(0xFF0F9D74),
          surface: const Color(0xFFF8F7FC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F7FC),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
            side: BorderSide(color: Color(0xFFE3E0F2)),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
          filled: true,
          fillColor: Color(0xFFF8F7FC),
        ),
      ),
      home: InicioScreen(servicio: widget.servicio, recepcion: _recepcion),
    );
  }
}
