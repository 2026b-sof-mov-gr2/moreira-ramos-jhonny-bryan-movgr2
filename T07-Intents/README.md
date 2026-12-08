# T.07 — Comunicación inter-app mediante Intents nativos (Flutter)

**Autor:** Jhonny Bryan Moreira Ramos · Aplicaciones Móviles · GR2 · Escuela Politécnica Nacional (2026-B)

![Intents nativos](../docs/collage_t07.png)

## Descripción

App de Flutter, independiente de FilaCero, que se comunica con otras apps de Android mediante **Intents nativos**. La lógica de Android está en Kotlin (`MainActivity.kt`) y se conecta con Flutter por un `MethodChannel` (`epn/intents`), sin plugins de terceros.

La app tiene dos pestañas:

| Pestaña | Panel | Intent | Qué pasa |
|---|---|---|---|
| **Salientes** | 1 · Llamador Misterioso | `Intent.ACTION_DIAL` con `tel:0987654321` | Se abre el marcador nativo con el número ya digitado, listo para llamar |
| | 2 · Foto Express | `MediaStore.ACTION_IMAGE_CAPTURE` (con resultado) | Se abre la cámara; al aceptar, la miniatura (Bitmap) vuelve a la app y se dibuja en el cuadro |
| **Entrantes** | 1 · Receptor de Chismes | `ACTION_SEND` · `text/plain` | Un enlace o texto compartido desde Chrome aparece en la caja de texto |
| | 2 · Lector de Imágenes | `ACTION_SEND` · `image/*` | Una foto compartida desde Google Fotos se dibuja en el contenedor, con su `content://` URI |

## Video

[docs/T07_Intents.mp4](../docs/T07_Intents.mp4): recorrido en el emulador Pixel 8 Pro (API 37).

## Cómo funciona

### Sección A · Acciones salientes

- **DIAL:** `Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", numero, null))`. No necesita el permiso `CALL_PHONE`, porque el usuario es quien presiona el botón verde. El número se valida antes (de 7 a 15 dígitos, puede iniciar con `+`).
- **Cámara:** `startActivityForResult(Intent(MediaStore.ACTION_IMAGE_CAPTURE), 7001)`. Flutter espera un `Future` mientras la cámara está abierta. En `onActivityResult` se lee el extra `"data"` (la miniatura en Bitmap), se convierte a PNG y se devuelve a Dart como bytes para `Image.memory`. Si el usuario cancela, se conserva la miniatura anterior. No se declara el permiso `CAMERA`: la cámara del sistema es la que toma la foto.

### Sección B · Intents entrantes (AndroidManifest)

```xml
<activity android:name=".MainActivity" android:exported="true" android:launchMode="singleTask" ...>
    <intent-filter android:label="Intents EPN · texto">
        <action android:name="android.intent.action.SEND"/>
        <category android:name="android.intent.category.DEFAULT"/>
        <data android:mimeType="text/plain"/>
    </intent-filter>
    <intent-filter android:label="Intents EPN · imagen">
        <action android:name="android.intent.action.SEND"/>
        <category android:name="android.intent.category.DEFAULT"/>
        <data android:mimeType="image/*"/>
    </intent-filter>
</activity>
```

Con estos filtros, "Intents EPN" aparece en la hoja de **Compartir** de Android. La app recibe el Intent por dos caminos:

| Situación | Dónde llega en Kotlin | Cómo llega a Flutter | Etiqueta en la app |
|---|---|---|---|
| La app estaba cerrada | `onCreate` (`getIntent()`) | Flutter lo pide al arrancar con `datosIniciales` | *Arranque en frío (onCreate)* |
| La app ya estaba abierta | `onNewIntent` (gracias a `singleTask`) | Kotlin lo envía con `invokeMethod("compartido")` | *App abierta (onNewIntent)* |

- **Texto:** se lee `EXTRA_TEXT` (y `EXTRA_SUBJECT`, que Chrome usa para el título de la página). Si es una URL, se marca como *Enlace*.
- **Imagen:** se lee el `Uri` de `EXTRA_STREAM` (`content://…`) con `ContentResolver`. Primero se miden las dimensiones; si la foto es grande se reduce a 1600 px como máximo y se comprime a JPEG. Todo esto corre en un hilo aparte para no trabar la interfaz.

### Criterios de evaluación

- **Persistencia en segundo plano:** con la app abierta, compartir otra foto o texto no la reinicia ni la cierra. `onNewIntent` actualiza la pantalla, cambia a la pestaña *Entrantes* y muestra un aviso.
- **Validación de datos:** solo se muestra un dato a la vez. Si llega una imagen, la caja de texto se limpia y avisa *"El dato actual es un archivo binario (image/jpeg)"*. Si llega texto, el contenedor de imagen indica *"El dato actual es texto: no hay imagen"*. Un tipo no soportado o un Intent sin datos muestra el error en el estado, sin que la app se cierre.

## Estructura

```
lib/
├── main.dart                         App y tema
├── intents/
│   ├── dato_compartido.dart          TextoCompartido, ImagenCompartida, ErrorCompartido, Miniatura
│   ├── intents_service.dart          MethodChannel "epn/intents" (marcar, tomarFoto, datosIniciales, compartido)
│   └── recepcion_controller.dart     Estado de la Sección B (ChangeNotifier)
└── pantallas/
    ├── inicio_screen.dart            TabBar: Salientes / Entrantes
    ├── salientes_screen.dart         Panel DIAL y panel Foto Express
    ├── entrantes_screen.dart         Estado, caja de texto, contenedor de imagen y registro
    └── widgets.dart
android/app/src/main/
├── AndroidManifest.xml               intent-filters SEND text/plain e image/*
└── kotlin/ec/edu/epn/intents_nativos/MainActivity.kt
test/intents_test.dart                10 pruebas (canal simulado)
```

## Cómo ejecutarlo

1. Abrir la carpeta `T07-Intents` en Android Studio y ejecutar `flutter pub get`.
2. Elegir el emulador Pixel 8 Pro (o un celular Android) y presionar ▶ **Run**.
3. Para probar la Sección B: abrir Google Fotos o Chrome, tocar **Compartir** y elegir **Intents EPN**.

Pruebas:

```
flutter test
```

## Capturas

| DIAL | Marcador nativo | Foto Express |
|---|---|---|
| ![](../docs/capturas_t07/01_salientes.png) | ![](../docs/capturas_t07/02_marcador.png) | ![](../docs/capturas_t07/03_miniatura.png) |

| Texto desde Chrome (app abierta) | Imagen desde Fotos (app abierta) | Texto con la app cerrada |
|---|---|---|
| ![](../docs/capturas_t07/04_texto.png) | ![](../docs/capturas_t07/05_imagen.png) | ![](../docs/capturas_t07/06_arranque_frio.png) |
