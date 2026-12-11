package dev.gainzware.gainzware

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

// FragmentActivity: la necesita el bloqueo biométrico (local_auth, ADR 0008).
class MainActivity : FlutterFragmentActivity() {
    private var voice: CoachVoice? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // Pantalla encendida durante la sesión (ADR 0008). Afecta solo a la
        // ventana de la app: no pide permisos y se apaga al salir de ella.
        MethodChannel(messenger, "gainzware/screen")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "keepOn" -> {
                        if (call.arguments == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        // Voz del entrenador durante la serie (ADR 0009).
        MethodChannel(messenger, "gainzware/voice")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        val text = call.argument<String>("text") ?: ""
                        val flush = call.argument<Boolean>("flush") ?: false
                        (voice ?: CoachVoice(this).also { voice = it }).speak(text, flush, result)
                    }
                    "stop" -> {
                        voice?.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        voice?.shutdown()
        voice = null
        super.onDestroy()
    }
}

/**
 * Texto a voz del propio Android: funciona sin internet si la voz en español
 * está instalada, y no envía nada fuera del teléfono desde la app.
 * Mientras habla, pide al sistema que baje la música (no la pausa).
 */
private class CoachVoice(context: Context) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()
    private val focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
        .setAudioAttributes(attributes)
        .build()

    // null = aún iniciando; true/false = listo o sin voz en español.
    private var ready: Boolean? = null
    private val pending = mutableListOf<() -> Unit>()
    private var counter = 0

    private val tts: TextToSpeech = TextToSpeech(context.applicationContext) { status ->
        ready = status == TextToSpeech.SUCCESS && configure()
        pending.forEach { it() }
        pending.clear()
    }

    private fun configure(): Boolean {
        tts.setAudioAttributes(attributes)
        val default = Locale.getDefault()
        val locale = if (default.language == "es") default else Locale("es")
        val lang = tts.setLanguage(locale)
        if (lang == TextToSpeech.LANG_MISSING_DATA || lang == TextToSpeech.LANG_NOT_SUPPORTED) return false
        tts.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}
            override fun onDone(utteranceId: String?) = release()
            @Deprecated("Requerido por la interfaz")
            override fun onError(utteranceId: String?) = release()
        })
        return true
    }

    private fun release() {
        if (!tts.isSpeaking) audio.abandonAudioFocusRequest(focus)
    }

    fun speak(text: String, flush: Boolean, result: MethodChannel.Result) {
        val run = {
            when (ready) {
                true -> {
                    audio.requestAudioFocus(focus)
                    val mode = if (flush) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
                    tts.speak(text, mode, Bundle(), "gz${counter++}")
                    result.success("ok")
                }
                // Sin voz en español instalada: la app lo explica.
                else -> result.success("unavailable")
            }
        }
        if (ready == null) pending.add(run) else run()
    }

    fun stop() {
        tts.stop()
        audio.abandonAudioFocusRequest(focus)
    }

    fun shutdown() {
        stop()
        tts.shutdown()
    }
}
