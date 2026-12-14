package io.github.saksham245.adaptive_system_font

import java.nio.ByteBuffer

private const val TTC_TAG = 0x74746366 // 'ttcf'
private const val CMAP_TAG = 0x636D6170 // 'cmap'

/**
 * Whether the font (or the first face of a collection) has its own glyph for
 * every character of [text], read from its `cmap` table.
 */
internal fun coversText(font: ByteBuffer, text: String): Boolean = runCatching {
    val start = if (font.getInt(0) == TTC_TAG) font.getInt(12) else 0
    val cmap = (0 until font.u16(start + 4))
        .map { start + 12 + it * 16 }
        .first { font.getInt(it) == CMAP_TAG }
        .let { font.getInt(it + 8) }
    val subtables = (0 until font.u16(cmap + 2))
        .map { cmap + font.getInt(cmap + 4 + it * 8 + 4) }
    text.all { char -> subtables.any { font.hasGlyph(it, char.code) } }
}.getOrDefault(false)

private fun ByteBuffer.u16(at: Int): Int = getShort(at).toInt() and 0xFFFF

private fun ByteBuffer.hasGlyph(table: Int, code: Int): Boolean = when (u16(table)) {
    4 -> {
        val segments = u16(table + 6) / 2
        val ends = table + 14
        val starts = ends + segments * 2 + 2
        val deltas = starts + segments * 2
        val offsets = deltas + segments * 2
        (0 until segments).any { i ->
            val first = u16(starts + i * 2)
            if (code < first || code > u16(ends + i * 2)) return@any false
            val offset = u16(offsets + i * 2)
            val delta = u16(deltas + i * 2)
            if (offset == 0) {
                (code + delta) and 0xFFFF != 0
            } else {
                u16(offsets + i * 2 + offset + (code - first) * 2) != 0
            }
        }
    }
    12 -> (0 until getInt(table + 12)).any { i ->
        val group = table + 16 + i * 12
        code >= getInt(group) && code <= getInt(group + 4)
    }
    else -> false
}
