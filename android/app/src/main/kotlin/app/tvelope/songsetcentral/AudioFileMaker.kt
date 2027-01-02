package app.tvelope.songsetcentral

import android.content.Context
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.concurrent.thread

/**
 * Makes a small M4A of a WAV, see lib/core/audio/audio_file.dart. The encoder
 * is the one of the system and works on a thread of its own.
 */
class AudioFileMaker(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "app.tvelope.songsetcentral/audio_file")

    init {
        val main = Handler(Looper.getMainLooper())
        channel.setMethodCallHandler { call, result ->
            val wav = call.arguments as? ByteArray
            if (call.method != "m4a" || wav == null) {
                result.notImplemented()
            } else {
                thread(name = "audio-file") {
                    try {
                        val bytes = m4a(wav)
                        main.post { result.success(bytes) }
                    } catch (e: Exception) {
                        main.post { result.error("encode", e.javaClass.simpleName, null) }
                    }
                }
            }
        }
    }

    fun dispose() = channel.setMethodCallHandler(null)

    /** [wav] as lib/core/audio/wav.dart writes it: 44 bytes, then 16-bit samples. */
    private fun m4a(wav: ByteArray): ByteArray {
        val head = ByteBuffer.wrap(wav).order(ByteOrder.LITTLE_ENDIAN)
        val channels = head.getShort(22).toInt()
        val rate = head.getInt(24)
        check(channels in 1..2 && rate > 0 && head.getShort(34).toInt() == 16)
        val bytesPerSecond = rate.toLong() * channels * 2

        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, rate, channels)
        format.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
        format.setInteger(MediaFormat.KEY_BIT_RATE, 48000 * channels)

        val file = File.createTempFile("audio", ".m4a", context.cacheDir)
        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        var muxer: MediaMuxer? = null
        var muxing = false
        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
            muxer = MediaMuxer(file.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val info = MediaCodec.BufferInfo()
            var at = 44
            var track = -1
            var fed = false
            var done = false
            while (!done) {
                if (!fed) {
                    val i = codec.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val buffer = codec.getInputBuffer(i)!!
                        // Whole samples only.
                        val n = minOf(buffer.capacity(), wav.size - at) / (2 * channels) * (2 * channels)
                        val time = (at - 44) * 1_000_000L / bytesPerSecond
                        if (n <= 0) {
                            codec.queueInputBuffer(i, 0, 0, time, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            fed = true
                        } else {
                            buffer.clear()
                            buffer.put(wav, at, n)
                            codec.queueInputBuffer(i, 0, n, time, 0)
                            at += n
                        }
                    }
                }
                val o = codec.dequeueOutputBuffer(info, 10_000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    track = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                    muxing = true
                } else if (o >= 0) {
                    val config = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                    if (info.size > 0 && !config) {
                        check(muxing)
                        muxer.writeSampleData(track, codec.getOutputBuffer(o)!!, info)
                    }
                    codec.releaseOutputBuffer(o, false)
                    done = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                }
            }
            // Writes the index: without it nothing plays the file.
            muxing = false
            muxer.stop()
            return file.readBytes()
        } finally {
            try {
                if (muxing) muxer?.stop()
            } catch (_: Exception) {
                // It failed before.
            }
            muxer?.release()
            codec.release()
            file.delete()
        }
    }
}
