package com.example.patient_app

import android.content.Intent
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName =
        "patient_app/native_stt"

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(
            flutterEngine
        )

        MethodChannel(
            flutterEngine
                .dartExecutor
                .binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "recognizeOnce" -> {

                    val language =
                        call.argument<String>(
                            "language"
                        ) ?: "en-IN"

                    recognizeOnce(
                        language,
                        result
                    )
                }

                else ->
                    result.notImplemented()
            }
        }
    }

    private fun recognizeOnce(
        language: String,
        result: MethodChannel.Result
    ) {

        if (!SpeechRecognizer
                .isRecognitionAvailable(this)
        ) {
            result.error(
                "recognizer_unavailable",
                "Speech recognition unavailable",
                null
            )
            return
        }

        val recognizer =
            SpeechRecognizer
                .createSpeechRecognizer(this)

        var completed = false

        fun cleanup() {
            Log.d(
                "NativeSTT",
                "Destroy recognizer"
            )

            recognizer.destroy()
        }

        fun success(text: String) {
            if (completed) return
            completed = true

            cleanup()
            result.success(text)
        }

        fun failure(code: Int) {
            if (completed) return
            completed = true

            cleanup()

            result.error(
                "recognition_error",
                "SpeechRecognizer error $code",
                code
            )
        }
        var bufferCount = 0
        var totalBufferBytes = 0L
        recognizer.setRecognitionListener(
            object : RecognitionListener {

                override fun onReadyForSpeech(
                    params: Bundle?
                ) {
                    Log.d(
                        "NativeSTT",
                        "Ready"
                    )
                }

                override fun onBeginningOfSpeech() {
                    Log.d(
                        "NativeSTT",
                        "Speech started"
                    )
                }

                override fun onEndOfSpeech() {
                    Log.d(
                        "NativeSTT",
                        "Speech ended"
                    )
                }

                override fun onResults(
                    results: Bundle?
                ) {
                    val matches =
                        results
                            ?.getStringArrayList(
                                SpeechRecognizer
                                    .RESULTS_RECOGNITION
                            )

                    val transcript =
                        matches
                            ?.firstOrNull()
                            ?.trim()
                            .orEmpty()

                    Log.d(
                        "NativeSTT",
                        "Result: $transcript"
                    )
                    Log.d(
    "NativeSTT",
    "Buffer summary: " +
        "$bufferCount callbacks, " +
        "$totalBufferBytes bytes"
)
                    success(transcript)
                }

                override fun onError(
                    error: Int
                ) {
                    Log.e(
                        "NativeSTT",
                        "Error: $error"
                    )

                    failure(error)
                }

                override fun onPartialResults(
                    partialResults: Bundle?
                ) {}

                override fun onRmsChanged(
                    rmsdB: Float
                ) {}

                override fun onBufferReceived(
    buffer: ByteArray?
) {
    val size = buffer?.size ?: 0

    bufferCount++
    totalBufferBytes += size

    Log.d(
        "NativeSTT",
        "Audio buffer #$bufferCount: " +
            "$size bytes | " +
            "total=$totalBufferBytes"
    )
}

                override fun onEvent(
                    eventType: Int,
                    params: Bundle?
                ) {}
            }
        )

        val intent =
            Intent(
                RecognizerIntent
                    .ACTION_RECOGNIZE_SPEECH
            ).apply {

                putExtra(
                    RecognizerIntent
                        .EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent
                        .LANGUAGE_MODEL_FREE_FORM
                )

                putExtra(
                    RecognizerIntent
                        .EXTRA_LANGUAGE,
                    language
                )

                putExtra(
                    RecognizerIntent
                        .EXTRA_MAX_RESULTS,
                    1
                )

                putExtra(
                    RecognizerIntent
                        .EXTRA_PARTIAL_RESULTS,
                    false
                )
            }

        Log.d(
            "NativeSTT",
            "Create recognizer for $language"
        )

        recognizer.startListening(intent)
    }
}