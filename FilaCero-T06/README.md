# FilaCero — Taller T.06: conectividad, persistencia híbrida y almacenamiento seguro

**Autor:** Jhonny Bryan Moreira Ramos · Aplicaciones Móviles · GR2 · Escuela Politécnica Nacional (2026-B)

![Taller T.06 en FilaCero](../docs/collage_t06.png)

## Descripción

Esta carpeta parte del [CRUD de FilaCero](../FilaCero-CRUD) y le agrega los tres módulos del taller T.06. Todo se probó en el emulador **Pixel 8 Pro (API 37)** desde Android Studio.

| Módulo | Qué hace | Dónde está |
|---|---|---|
| 1 · Red | GET y PUT a la API pública JSONPlaceholder con el paquete `http`, con estado de carga y manejo de errores | Perfil → *Red · JSONPlaceholder* |
| 2 · Persistencia dual | Los pedidos se guardan en **SQLite** (`sqflite`, SQL) o en **Hive CE** (NoSQL). Un switch cambia el origen de datos | *Mis pedidos* (estudiante) y *Pedidos* (comedor) |
| 3 · Secretos | Guardar y recuperar un valor con llave en **SharedPreferences**, **DataStore** y **EncryptedSharedPreferences** | Perfil → *Secretos y configuración* |

## Módulo 1 · Red (JSONPlaceholder)

- `PostsApi` hace `GET /posts/{id}` y `PUT /posts/{id}` a `https://jsonplaceholder.typicode.com`, con un tiempo límite de 10 s.
- Mientras espera la respuesta, la pantalla muestra una barra de progreso y desactiva los campos y botones.
- Muestra el código HTTP y, después del PUT, el JSON que devolvió el servidor. JSONPlaceholder responde como si guardara el cambio, pero no lo guarda de verdad.
- Errores controlados: ID fuera de 1–100, 404, sin conexión a internet, tiempo agotado y JSON inválido.
- En `AndroidManifest.xml` se agregó el permiso `INTERNET`.

## Módulo 2 · Persistencia SQL / NoSQL

- **Patrón repositorio:** `PedidoRepository` (abstracto) tiene dos implementaciones:
  - `SqlitePedidoRepository`: base `filacero.db` con las tablas `pedidos` y `pedido_items` (clave foránea con `ON DELETE CASCADE`).
  - `HivePedidoRepository`: caja `pedidos`, un documento por pedido con sus ítems dentro.
- `AppStore` no sabe qué motor usa: crear, editar, cambiar de estado y eliminar se guardan en el repositorio activo.
- Un banner muestra el origen activo (azul = SQL, naranja = NoSQL). Los códigos de pedido llevan prefijo **S-** o **N-** para ver de dónde vienen.
- Los dos orígenes están **aislados**: un pedido creado en NoSQL no aparece en SQL.
- El origen elegido se recuerda con DataStore (`SharedPreferencesAsync`), así que la app abre con el último motor usado. Los datos se conservan al cerrar y volver a abrir la app.

## Módulo 3 · Secretos y configuración

| Mecanismo | Implementación | Uso recomendado |
|---|---|---|
| SharedPreferences | `SharedPreferences` (API clásica de `shared_preferences`), texto plano en `FlutterSharedPreferences.xml` | Tema, idioma, flags no sensibles |
| DataStore | `SharedPreferencesAsync`, que en Android escribe en Jetpack DataStore | Configuración moderna y asíncrona |
| EncryptedSharedPreferences | `MethodChannel('filacero/secretos')` → Kotlin (`MainActivity.kt`) con `androidx.security:security-crypto:1.1.0`; llave AES-256-SIV y valor AES-256-GCM | Tokens y llaves de API |

- La llave se valida (letras, números, `_ . -`, máximo 64 caracteres).
- La pantalla nunca lista las llaves guardadas y el valor recuperado aparece oculto hasta tocar el ojo.
- Cada mecanismo es un compartimento distinto: lo guardado en *Cifrado* no se encuentra en *SharedPrefs* ("Secreto no encontrado").
- Nota: `security-crypto` está marcado como obsoleto por Google, pero se usa porque el taller pide EncryptedSharedPreferences (sin Android Keystore directo).

## Estructura (archivos nuevos)

```
lib/modules/
├── red/            post.dart, posts_api.dart, red_screen.dart
├── persistencia/   pedido_repository.dart, sqlite_pedido_repository.dart, hive_pedido_repository.dart,
│                   pedido_mapper.dart, preferencias_app.dart, origen_switch.dart, inicio_persistencia.dart
└── secretos/       secretos_service.dart, secretos_screen.dart
android/app/src/main/kotlin/.../MainActivity.kt   Canal de EncryptedSharedPreferences
test/t06_test.dart                                9 pruebas de los tres módulos
```

## Paquetes

`http` · `sqflite` · `path` · `hive_ce` · `shared_preferences` · `path_provider` · y en Android `androidx.security:security-crypto`.

## Cómo ejecutarlo

1. Abrir la carpeta `FilaCero-T06` en Android Studio y ejecutar `flutter pub get`.
2. Elegir el emulador Pixel 8 Pro (o un celular con internet) y presionar ▶ **Run**.
3. Entrar con la cuenta de estudiante `jhonny.moreira@epn.edu.ec` / `filacero123`.

Pruebas (23 en total: 14 del CRUD y 9 del T.06):

```
flutter test
```

## Capturas

| Pedidos en SQL | Pedidos en NoSQL | Red: PUT 200 OK | Secreto cifrado | Otro compartimento |
|---|---|---|---|---|
| ![](../docs/capturas_t06/01_pedidos_sql.png) | ![](../docs/capturas_t06/02_pedidos_nosql.png) | ![](../docs/capturas_t06/03_red_put.png) | ![](../docs/capturas_t06/04_secreto_cifrado.png) | ![](../docs/capturas_t06/05_secreto_no_encontrado.png) |
