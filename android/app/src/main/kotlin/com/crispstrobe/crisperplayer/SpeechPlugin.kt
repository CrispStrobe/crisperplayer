package com.crispstrobe.crisperplayer

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

/**
 * Read-aloud through the system TextToSpeech engine (CP-10). `speak` answers
 * true when the utterance finished and false when it was stopped, so the
 * app can step sentence by sentence.
 */
class SpeechPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null
    private var tts: TextToSpeech? = null
    private var ready = false
    private var pendingId: String? = null
    private var pending: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context: Context = binding.applicationContext
        tts = TextToSpeech(context) { status -> ready = status == TextToSpeech.SUCCESS }.also {
            it.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(utteranceId: String?) {}
                override fun onDone(utteranceId: String?) = main.post { finish(utteranceId, true) }.let {}
                @Deprecated("Deprecated in Java")
                override fun onError(utteranceId: String?) = main.post { finish(utteranceId, false) }.let {}
                override fun onStop(utteranceId: String?, interrupted: Boolean) =
                    main.post { finish(utteranceId, false) }.let {}
            })
        }
        channel = MethodChannel(binding.binaryMessenger, "com.crispstrobe.crisperplayer/speech").also { ch ->
            ch.setMethodCallHandler { call, result ->
                val engine = tts
                when (call.method) {
                    "voices" -> result.success(
                        if (!ready || engine == null) emptyList()
                        else (engine.voices ?: emptySet()).filter { !it.isNetworkConnectionRequired }.map {
                            mapOf("id" to it.name, "name" to it.name, "language" to it.locale.toLanguageTag())
                        }
                    )
                    "speak" -> {
                        val text = call.argument<String>("text")
                        if (!ready || engine == null || text.isNullOrEmpty()) {
                            result.error("speech_unavailable", "No system voice is ready", null)
                            return@setMethodCallHandler
                        }
                        finish(pendingId, false)
                        call.argument<String>("voice")?.let { id ->
                            engine.voices?.firstOrNull { it.name == id }?.let { engine.voice = it }
                        }
                        engine.setSpeechRate((call.argument<Double>("rate") ?: 1.0).toFloat().coerceIn(0.25f, 4f))
                        val id = UUID.randomUUID().toString()
                        pendingId = id
                        pending = result
                        if (engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, id) != TextToSpeech.SUCCESS) {
                            finish(id, false)
                        }
                    }
                    "stop" -> {
                        engine?.stop()
                        finish(pendingId, false)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun finish(id: String?, completed: Boolean) {
        if (id == null || id != pendingId) return
        val result = pending
        pending = null
        pendingId = null
        result?.success(completed)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        tts?.shutdown()
        tts = null
    }
}
