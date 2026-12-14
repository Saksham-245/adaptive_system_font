package io.github.saksham245.adaptive_system_font

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import java.nio.ByteBuffer

/**
 * A short value that changes when the default font changes. It comes from the
 * drawn pixels, so it works on every Android version and reads no font files.
 */
internal fun defaultFontFingerprint(): String {
    val sample = "Hamburgefonstiv0123"
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = Typeface.DEFAULT
        textSize = 48f
    }
    val bitmap = Bitmap.createBitmap(1024, 72, Bitmap.Config.ALPHA_8)
    Canvas(bitmap).drawText(sample, 0f, 48f, paint)
    val pixels = ByteBuffer.allocate(bitmap.byteCount)
    bitmap.copyPixelsToBuffer(pixels)
    return "${paint.measureText(sample)}:${pixels.array().contentHashCode()}"
}
