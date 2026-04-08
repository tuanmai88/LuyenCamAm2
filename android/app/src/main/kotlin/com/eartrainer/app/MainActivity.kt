package com.eartrainer.app

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "com.eartrainer.app/audio"
        ).setMethodCallHandler { call, result ->
            if (call.method == "playNote") {
                val freq   = call.argument<Double>("frequency") ?: 440.0
                val dur    = call.argument<Double>("duration")  ?: 0.6
                val vol    = call.argument<Double>("volume")    ?: 0.8
                Thread { playNote(freq, dur, vol.toFloat()) }.start()
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun playNote(frequency: Double, duration: Double, volume: Float) {
        val sampleRate = 44100
        val numSamples = (sampleRate * duration).toInt()
        val buf        = ShortArray(numSamples)

        val attack  = (sampleRate * 0.012).toInt()
        val decay   = (sampleRate * 0.10).toInt()
        val release = (sampleRate * 0.18).toInt()
        val sustain = 0.50

        for (i in 0 until numSamples) {
            val t = i.toDouble() / sampleRate
            var s = sin(2 * PI * frequency * t)
            s += 0.40 * sin(2 * PI * frequency * 2 * t)
            s += 0.20 * sin(2 * PI * frequency * 3 * t)
            s += 0.10 * sin(2 * PI * frequency * 4 * t)
            s += 0.05 * sin(2 * PI * frequency * 6 * t)
            s /= 1.75

            val env = when {
                i < attack  -> i.toDouble() / attack
                i < attack + decay -> 1.0 - (1.0 - sustain) * (i - attack).toDouble() / decay
                i >= numSamples - release ->
                    sustain * (1.0 - (i - (numSamples - release)).toDouble() / release)
                else -> sustain
            }
            buf[i] = (s * env * volume * 32767).toInt().toShort()
        }

        val minBuf = AudioTrack.getMinBufferSize(sampleRate,
            AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT)

        val track = AudioTrack.Builder()
            .setAudioAttributes(AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            .setAudioFormat(AudioFormat.Builder()
                .setSampleRate(sampleRate)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
            .setBufferSizeInBytes(maxOf(minBuf, numSamples * 2))
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()

        track.write(buf, 0, numSamples)
        track.play()
        Thread.sleep((duration * 1000).toLong() + 80)
        track.stop()
        track.release()
    }
}
