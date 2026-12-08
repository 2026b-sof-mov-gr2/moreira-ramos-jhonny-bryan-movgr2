package ec.edu.epn.fila_cero_crud

import android.content.SharedPreferences
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Módulo 3: puente con EncryptedSharedPreferences (androidx.security).
 * Flutter llama por el canal "filacero/secretos" con los métodos
 * "guardar" y "leer". La llave maestra AES-256-GCM vive en el Keystore.
 *
 * Nota: Google marcó security-crypto como obsoleto (1.1.0); se usa aquí a
 * propósito porque el taller pide el mecanismo nativo.
 */
@Suppress("DEPRECATION")
class MainActivity : FlutterActivity() {
    private val canal = "filacero/secretos"
    private var cifradas: SharedPreferences? = null

    private fun prefsCifradas(): SharedPreferences {
        cifradas?.let { return it }
        val masterKey = MasterKey.Builder(applicationContext)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()
        val prefs = EncryptedSharedPreferences.create(
            applicationContext,
            "secretos_filacero",
            masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM,
        )
        cifradas = prefs
        return prefs
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canal)
            .setMethodCallHandler { call, result ->
                val llave = call.argument<String>("llave")
                if (llave.isNullOrBlank()) {
                    result.error("SIN_LLAVE", "La llave es obligatoria", null)
                    return@setMethodCallHandler
                }
                try {
                    when (call.method) {
                        "guardar" -> {
                            val valor = call.argument<String>("valor") ?: ""
                            prefsCifradas().edit().putString(llave, valor).apply()
                            result.success(true)
                        }
                        "leer" -> result.success(prefsCifradas().getString(llave, null))
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("CIFRADO", e.message, null)
                }
            }
    }
}
