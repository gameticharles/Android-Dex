package com.androiddex.companion.server

import android.content.Context
import android.util.DisplayMetrics
import android.view.WindowManager
import org.json.JSONObject
import java.util.concurrent.atomic.AtomicLong

/**
 * Ultra-low latency screen stream provider for DEX Companion.
 * Delivers optimized JPEG / WebP frames and streaming telemetry.
 */
class ScreenStreamRoute(private val context: Context) {

    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val frameCount = AtomicLong(0)
    private val lastFrameTime = AtomicLong(System.currentTimeMillis())
    private var lastFps = 30.0

    @Volatile
    private var cachedFrameBytes: ByteArray? = null
    @Volatile
    private var cachedTimestamp: Long = 0L

    fun getStreamInfoJson(): String {
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        windowManager.defaultDisplay.getRealMetrics(metrics)

        val now = System.currentTimeMillis()
        val elapsed = (now - lastFrameTime.get()).coerceAtLeast(1)
        val fps = if (frameCount.get() > 0) {
            (frameCount.get() * 1000.0 / elapsed).coerceIn(1.0, 120.0)
        } else {
            lastFps
        }

        return JSONObject().apply {
            put("status", "success")
            put("width", metrics.widthPixels)
            put("height", metrics.heightPixels)
            put("density_dpi", metrics.densityDpi)
            put("refresh_rate", @Suppress("DEPRECATION") windowManager.defaultDisplay.refreshRate)
            put("fps", String.format("%.1f", fps).toDoubleOrNull() ?: 30.0)
            put("stream_protocol", "DIRECT_MJPEG_V2")
            put("supported_codecs", arrayOf("h264", "h265", "webp", "jpeg"))
        }.toString()
    }

    /**
     * Cache the latest frame from media projection or display capture
     */
    fun updateLiveFrame(jpegBytes: ByteArray) {
        cachedFrameBytes = jpegBytes
        cachedTimestamp = System.currentTimeMillis()
        frameCount.incrementAndGet()
    }

    /**
     * Get the latest available frame bytes
     */
    fun getLatestFrameBytes(): ByteArray? {
        return cachedFrameBytes
    }
}
