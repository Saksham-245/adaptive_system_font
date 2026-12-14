package io.github.saksham245.adaptive_system_font

import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.text.TextRunShaper
import android.os.Build
import androidx.annotation.RequiresApi
import java.nio.ByteBuffer

/**
 * Finds the default font by shaping sample text with [Typeface.DEFAULT] and
 * asking which font Android actually used. This is what native text does, so it
 * should include fonts a manufacturer swaps in.
 */
@RequiresApi(Build.VERSION_CODES.S)
internal object SystemFontReader {
    private const val SAMPLE = "Hamburgefonstiv"
    private const val MAX_FILE_BYTES = 20 * 1024 * 1024

    private val STYLES = listOf(
        400 to false,
        500 to false,
        700 to false,
        400 to true,
        700 to true,
    )

    fun read(fingerprint: String): SystemFontInfo {
        val sdk = Build.VERSION.SDK_INT.toLong()
        val regular = fontFor(400, false)
            ?: return SystemFontInfo(sdk, false, emptyList(), fingerprint, false)
        val regularPath = regular.file?.absolutePath
        if (isStockRoboto(regularPath)) {
            return SystemFontInfo(sdk, true, emptyList(), fingerprint, false)
        }

        val seen = mutableListOf<Pair<ByteBuffer, Int>>()
        val faces = mutableListOf<SystemFontFace>()
        for ((weight, italic) in STYLES) {
            val font = fontFor(weight, italic) ?: continue
            val buffer = font.buffer.duplicate().apply { rewind() }
            val key = buffer to font.ttcIndex
            // Variable fonts answer several styles with the same file.
            if (key in seen || buffer.remaining() > MAX_FILE_BYTES) continue
            seen.add(key)

            val bytes = ByteArray(buffer.remaining())
            buffer.duplicate().get(bytes)
            faces.add(
                SystemFontFace(
                    bytes = bytes,
                    ttcIndex = font.ttcIndex.toLong(),
                    weight = weight.toLong(),
                    italic = italic,
                    path = font.file?.absolutePath,
                ),
            )
        }
        return SystemFontInfo(sdk, false, faces, fingerprint, false)
    }

    private fun fontFor(weight: Int, italic: Boolean): Font? {
        val paint = Paint().apply {
            typeface = Typeface.create(Typeface.DEFAULT, weight, italic)
            textSize = 100f
        }
        val glyphs = TextRunShaper.shapeTextRun(
            SAMPLE, 0, SAMPLE.length, 0, SAMPLE.length, 0f, 0f, false, paint,
        )
        return if (glyphs.glyphCount() > 0) glyphs.getFont(0) else null
    }
}

/** True for the system Roboto, which Flutter already renders by default. */
internal fun isStockRoboto(path: String?): Boolean {
    if (path == null) return false
    val name = path.substringAfterLast('/')
    return path.startsWith("/system/fonts/") &&
        (name.startsWith("Roboto-") || name.startsWith("Roboto."))
}
