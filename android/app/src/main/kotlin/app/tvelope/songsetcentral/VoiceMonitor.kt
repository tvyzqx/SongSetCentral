package app.tvelope.songsetcentral

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.tanh

/**
 * Lets singers hear themselves in wired headphones, see
 * lib/core/audio/voice_monitor.dart. Straight from the microphone to the
 * output, on a thread of its own: through Dart it would be far too late.
 */
class VoiceMonitor(context: Context, messenger: BinaryMessenger) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val channel = MethodChannel(messenger, "app.tvelope.songsetcentral/voice_monitor")

    @Volatile private var gain = 1f
    private var running: Run? = null

    private val devices = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) = changed()
        override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) = changed()
    }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "headphones" -> result.success(headphones())
                "start" -> {
                    gain = factor(call.arguments)
                    result.success(start())
                }
                "gain" -> {
                    gain = factor(call.arguments)
                    result.success(null)
                }
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        audio.registerAudioDeviceCallback(devices, Handler(Looper.getMainLooper()))
    }

    fun dispose() {
        stop()
        audio.unregisterAudioDeviceCallback(devices)
        channel.setMethodCallHandler(null)
    }

    private fun changed() {
        // Without the cable it would come out of the loudspeaker and howl.
        if (headphones() != "wired") stop()
        channel.invokeMethod("headphones", headphones())
    }

    /** Decibels as a factor. */
    private fun factor(decibels: Any?): Float =
        10f.pow(((decibels as? Number)?.toFloat() ?: 0f) / 20f)

    private fun headphones(): String {
        val types = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).map { it.type }
        // 26 and 23: BLE headset and hearing aid, not known to older versions.
        val wireless = setOf(
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLUETOOTH_SCO, 23, 26,
        )
        val wired = setOf(
            AudioDeviceInfo.TYPE_WIRED_HEADSET, AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            22, // TYPE_USB_HEADSET
        )
        return when {
            types.any { it in wireless } -> "wireless"
            types.any { it in wired } -> "wired"
            else -> "none"
        }
    }

    private class Run(val record: AudioRecord, val track: AudioTrack) {
        @Volatile var on = true
    }

    // The page asks for the microphone before.
    @SuppressLint("MissingPermission")
    private fun start(): Boolean {
        stop()
        if (headphones() != "wired") return false
        var record: AudioRecord? = null
        var track: AudioTrack? = null
        try {
            val rate = audio.getProperty(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE)?.toIntOrNull() ?: 48000
            val input = AudioFormat.CHANNEL_IN_MONO
            val output = AudioFormat.CHANNEL_OUT_MONO
            val encoding = AudioFormat.ENCODING_PCM_16BIT
            record = AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION, rate, input, encoding,
                AudioRecord.getMinBufferSize(rate, input, encoding),
            )
            val builder = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setSampleRate(rate).setChannelMask(output).setEncoding(encoding).build(),
                )
                .setBufferSizeInBytes(AudioTrack.getMinBufferSize(rate, output, encoding))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                builder.setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
            }
            track = builder.build()
            check(record.state == AudioRecord.STATE_INITIALIZED)
            check(track.state == AudioTrack.STATE_INITIALIZED)
            record.startRecording()
            track.play()
            val run = Run(record, track)
            running = run
            thread(name = "voice-monitor") { pass(run) }
            return true
        } catch (_: Exception) {
            record?.release()
            track?.release()
            return false
        }
    }

    private fun pass(run: Run) {
        Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_AUDIO)
        // Four thousandths of a second at once.
        val samples = ShortArray(run.record.sampleRate / 250)
        try {
            while (run.on) {
                val n = run.record.read(samples, 0, samples.size)
                if (n <= 0) break
                val by = gain
                for (i in 0 until n) samples[i] = soft(samples[i] * by / 32768f)
                run.track.write(samples, 0, n)
            }
        } catch (_: IllegalStateException) {
            // The device went away.
        } finally {
            run.record.release()
            run.track.release()
        }
    }

    /** However loud it is made, it bends instead of clipping. */
    private fun soft(v: Float): Short {
        val a = abs(v)
        val out = if (a <= 0.7f) a else 0.7f + 0.25f * tanh((a - 0.7f) / 0.25f)
        return ((if (v < 0) -out else out) * 32767f).toInt().toShort()
    }

    /** The thread releases both when it sees it. */
    private fun stop() {
        running?.on = false
        running = null
    }
}
