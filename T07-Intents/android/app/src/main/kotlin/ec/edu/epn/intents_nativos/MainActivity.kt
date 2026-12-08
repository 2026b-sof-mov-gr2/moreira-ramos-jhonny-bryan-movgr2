package ec.edu.epn.intents_nativos

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * Taller T.07 · Intents nativos.
 *
 * Sección A (salientes): ACTION_DIAL y ACTION_IMAGE_CAPTURE.
 * Sección B (entrantes): ACTION_SEND con texto plano e imágenes, declarados
 * en el AndroidManifest. Los datos se envían a Flutter por el MethodChannel
 * "epn/intents": al arrancar (datosIniciales) o en caliente (onNewIntent).
 */
class MainActivity : FlutterActivity() {

    private companion object {
        const val CANAL = "epn/intents"
        const val REQ_FOTO = 7001
        const val LADO_MAXIMO = 1600
    }

    private var canal: MethodChannel? = null
    private var resultadoFoto: MethodChannel.Result? = null
    private var intentInicialConsumido = false
    private val principal = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CANAL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "marcar" -> marcar(call.argument<String>("numero"), result)
                    "tomarFoto" -> tomarFoto(result)
                    "datosIniciales" -> datosIniciales(result)
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Si la Activity se recrea, el Intent de arranque ya se mostró.
        if (savedInstanceState != null) intentInicialConsumido = true
    }

    // ---------------------------------------------------------------------
    // Sección A · Panel 1: "Llamador Misterioso" (Intent.ACTION_DIAL)
    // ---------------------------------------------------------------------
    private fun marcar(numero: String?, result: MethodChannel.Result) {
        val limpio = numero?.filter { it.isDigit() || it == '+' }.orEmpty()
        if (limpio.length < 7) {
            result.error("NUMERO_INVALIDO", "El número debe tener al menos 7 dígitos.", null)
            return
        }
        // tel:0987654321 → el marcador abre con el número digitado (sin llamar).
        val intent = Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", limpio, null))
        try {
            startActivity(intent)
            result.success("tel:$limpio")
        } catch (e: ActivityNotFoundException) {
            result.error("SIN_MARCADOR", "No hay una app de teléfono en este dispositivo.", null)
        }
    }

    // ---------------------------------------------------------------------
    // Sección A · Panel 2: "Foto Express" (MediaStore.ACTION_IMAGE_CAPTURE)
    // ---------------------------------------------------------------------
    private fun tomarFoto(result: MethodChannel.Result) {
        if (resultadoFoto != null) {
            result.error("OCUPADO", "Ya hay una captura en curso.", null)
            return
        }
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        try {
            resultadoFoto = result
            // Solicitud con retorno: la app queda en pausa hasta onActivityResult.
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_FOTO)
        } catch (e: ActivityNotFoundException) {
            resultadoFoto = null
            result.error("SIN_CAMARA", "No hay una app de cámara en este dispositivo.", null)
        }
    }

    @Deprecated("Activity Result clásico; FlutterActivity no es ComponentActivity.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_FOTO) return
        val result = resultadoFoto ?: return
        resultadoFoto = null
        if (resultCode != Activity.RESULT_OK) {
            result.success(null) // El usuario canceló en la cámara.
            return
        }
        // Sin EXTRA_OUTPUT la cámara devuelve una miniatura en el extra "data".
        val miniatura: Bitmap? = if (Build.VERSION.SDK_INT >= 33) {
            data?.extras?.getParcelable("data", Bitmap::class.java)
        } else {
            @Suppress("DEPRECATION")
            data?.extras?.get("data") as? Bitmap
        }
        if (miniatura == null) {
            result.error("SIN_MINIATURA", "La cámara no devolvió la miniatura.", null)
            return
        }
        val salida = ByteArrayOutputStream()
        miniatura.compress(Bitmap.CompressFormat.PNG, 100, salida)
        result.success(
            mapOf(
                "bytes" to salida.toByteArray(),
                "ancho" to miniatura.width,
                "alto" to miniatura.height,
            )
        )
    }

    // ---------------------------------------------------------------------
    // Sección B: Intents entrantes (ACTION_SEND)
    // ---------------------------------------------------------------------

    /** Arranque en frío: Flutter pregunta por el Intent que abrió la Activity. */
    private fun datosIniciales(result: MethodChannel.Result) {
        if (intentInicialConsumido) {
            result.success(null)
            return
        }
        intentInicialConsumido = true
        val intent = intent
        if (intent?.action != Intent.ACTION_SEND) {
            result.success(null)
            return
        }
        Thread {
            val datos = leerCompartido(intent, "arranque")
            principal.post { result.success(datos) }
        }.start()
    }

    /** App ya abierta (singleTask): Android entrega el nuevo Intent aquí. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action != Intent.ACTION_SEND) return
        Thread {
            val datos = leerCompartido(intent, "en_caliente")
            principal.post { canal?.invokeMethod("compartido", datos) }
        }.start()
    }

    private fun leerCompartido(intent: Intent, origen: String): Map<String, Any?> {
        val mime = intent.type ?: ""
        return try {
            when {
                mime.startsWith("text/") -> {
                    val texto = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
                    if (texto.isNullOrBlank()) {
                        fallo("El Intent de texto llegó sin EXTRA_TEXT.", mime, origen)
                    } else {
                        mapOf(
                            "tipo" to "texto",
                            "texto" to texto,
                            "asunto" to intent.getStringExtra(Intent.EXTRA_SUBJECT),
                            "mime" to mime,
                            "origen" to origen,
                        )
                    }
                }
                mime.startsWith("image/") -> leerImagen(intent, mime, origen)
                else -> fallo("Tipo no soportado: $mime", mime, origen)
            }
        } catch (e: Exception) {
            fallo("No se pudo leer el dato compartido: ${e.message}", mime, origen)
        }
    }

    private fun leerImagen(intent: Intent, mime: String, origen: String): Map<String, Any?> {
        val uri: Uri = (if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
        }) ?: return fallo("El Intent de imagen llegó sin EXTRA_STREAM.", mime, origen)

        // 1) Solo medidas, para reducir fotos grandes antes de pasarlas a Dart.
        val medidas = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, medidas) }
        if (medidas.outWidth <= 0 || medidas.outHeight <= 0) {
            return fallo("El archivo recibido no es una imagen válida.", mime, origen)
        }
        var muestra = 1
        while (maxOf(medidas.outWidth, medidas.outHeight) / muestra > LADO_MAXIMO) muestra *= 2

        // 2) Decodificar y comprimir a JPEG.
        val opciones = BitmapFactory.Options().apply { inSampleSize = muestra }
        val bitmap = contentResolver.openInputStream(uri)?.use {
            BitmapFactory.decodeStream(it, null, opciones)
        } ?: return fallo("No se pudo abrir la imagen.", mime, origen)
        val salida = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 88, salida)

        var nombre: String? = null
        var tamano: Long? = null
        contentResolver.query(uri, null, null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val iNombre = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val iTamano = c.getColumnIndex(OpenableColumns.SIZE)
                if (iNombre >= 0) nombre = c.getString(iNombre)
                if (iTamano >= 0 && !c.isNull(iTamano)) tamano = c.getLong(iTamano)
            }
        }
        return mapOf(
            "tipo" to "imagen",
            "uri" to uri.toString(),
            "mime" to mime,
            "bytes" to salida.toByteArray(),
            "ancho" to medidas.outWidth,
            "alto" to medidas.outHeight,
            "nombre" to nombre,
            "tamano" to tamano,
            "origen" to origen,
        )
    }

    private fun fallo(mensaje: String, mime: String, origen: String) = mapOf(
        "tipo" to "error",
        "mensaje" to mensaje,
        "mime" to mime,
        "origen" to origen,
    )
}
