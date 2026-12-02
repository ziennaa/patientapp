package com.example.patient_app

import android.content.Intent
import android.media.AudioFormat
import android.os.Build
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    private val channelName = "patient_app/native_stt"

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "transcribePcm" -> {
                    val audioPath =
                        call.argument<String>("audioPath")

                    val language =
                        call.argument<String>("language")
                            ?: "en-IN"

                    if (audioPath.isNullOrBlank()) {
                        result.error(
                            "invalid_path",
                            "Audio path is missing",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    transcribePcm(
                        audioPath,
                        language,
                        result
                    )
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun transcribePcm(
        audioPath: String,
        language: String,
        result: MethodChannel.Result
    ) {
        if (
            Build.VERSION.SDK_INT <
            Build.VERSION_CODES.TIRAMISU
        ) {
            result.error(
                "unsupported_android",
                "Recorded-audio STT requires Android 13 or newer",
                null
            )
            return
        }

        val audioFile = File(audioPath)

        if (!audioFile.exists()) {
            result.error(
                "missing_audio",
                "PCM file does not exist",
                audioPath
            )
            return
        }

        if (
            !SpeechRecognizer
                .isRecognitionAvailable(this)
        ) {
            result.error(
                "recognizer_unavailable",
                "Speech recognition service unavailable",
                null
            )
            return
        }

        // Pipe:
        // PCM file -> writeSide -> readSide -> SpeechRecognizer
        val pipe =
            ParcelFileDescriptor.createPipe()

        val readSide = pipe[0]
        val writeSide = pipe[1]

        val recognizer =
            SpeechRecognizer
                .createSpeechRecognizer(this)

        var completed = false

        fun cleanup() {
            try {
                readSide.close()
            } catch (_: Exception) {
            }

            try {
                writeSide.close()
            } catch (_: Exception) {
            }

            recognizer.destroy()
        }

        fun finishSuccess(text: String) {
            if (completed) return

            completed = true
            cleanup()
            result.success(text)
        }

        fun finishError(errorCode: Int) {
            if (completed) return

            completed = true
            cleanup()

            result.error(
                "speech_recognition_error",
                "Android SpeechRecognizer error $errorCode",
                errorCode
            )
        }

        recognizer.setRecognitionListener(
            object : RecognitionListener {

                override fun onReadyForSpeech(
                    params: Bundle?
                ) {
                    android.util.Log.d(
                        "NativeSTT",
                        "Ready for injected audio"
                    )
                }

                override fun onBeginningOfSpeech() {
                    android.util.Log.d(
                        "NativeSTT",
                        "Beginning of speech"
                    )
                }

                override fun onRmsChanged(
                    rmsdB: Float
                ) {}

                override fun onBufferReceived(
                    buffer: ByteArray?
                ) {}

                override fun onEndOfSpeech() {
                    android.util.Log.d(
                        "NativeSTT",
                        "End of speech"
                    )
                }

                override fun onError(
                    error: Int
                ) {
                    android.util.Log.e(
                        "NativeSTT",
                        "Recognizer error: $error"
                    )

                    finishError(error)
                }

                override fun onResults(
                    results: Bundle?
                ) {
                    val matches =
                        results?.getStringArrayList(
                            SpeechRecognizer
                                .RESULTS_RECOGNITION
                        )

                    val transcript =
                        matches
                            ?.firstOrNull()
                            ?.trim()
                            .orEmpty()

                    android.util.Log.d(
                        "NativeSTT",
                        "Result: $transcript"
                    )

                    finishSuccess(transcript)
                }

                override fun onPartialResults(
                    partialResults: Bundle?
                ) {}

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
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent
                        .LANGUAGE_MODEL_FREE_FORM
                )

                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE,
                    language
                )

                putExtra(
                    RecognizerIntent.EXTRA_MAX_RESULTS,
                    1
                )

                putExtra(
                    RecognizerIntent.EXTRA_PARTIAL_RESULTS,
                    false
                )

                putExtra(
                    RecognizerIntent.EXTRA_AUDIO_SOURCE,
                    readSide
                )

                putExtra(
                    RecognizerIntent
                        .EXTRA_AUDIO_SOURCE_CHANNEL_COUNT,
                    1
                )

                putExtra(
                    RecognizerIntent
                        .EXTRA_AUDIO_SOURCE_ENCODING,
                    AudioFormat.ENCODING_PCM_16BIT
                )

                putExtra(
                    RecognizerIntent
                        .EXTRA_AUDIO_SOURCE_SAMPLING_RATE,
                    16000
                )
            }

        recognizer.startListening(intent)

        Thread {
            try {
                // Small delay so recognizer can initialise.
                Thread.sleep(250)

                audioFile.inputStream().use { input ->

                    ParcelFileDescriptor
                        .AutoCloseOutputStream(
                            writeSide
                        )
                        .use { output ->

                            // 16 kHz, 16-bit, mono
                            // = 32 KB/sec.
                            // 3200 bytes ~= 100 ms.
                            val buffer =
                                ByteArray(3200)

                            while (true) {
                                val count =
                                    input.read(buffer)

                                if (count <= 0) {
                                    break
                                }

                                output.write(
                                    buffer,
                                    0,
                                    count
                                )

                                output.flush()

                                // Feed audio approximately
                                // at real-time speed.
                                Thread.sleep(100)
                            }
                        }
                }

                android.util.Log.d(
                    "NativeSTT",
                    "Finished feeding PCM"
                )

            } catch (e: Exception) {
                android.util.Log.e(
                    "NativeSTT",
                    "PCM feed failed",
                    e
                )
            }
        }.start()
    }
}