package io.github.saksham245.adaptive_system_font

import java.nio.ByteBuffer
import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

internal class AdaptiveSystemFontPluginTest {
    @Test
    fun systemRobotoIsStock() {
        assertTrue(isStockRoboto("/system/fonts/Roboto-Regular.ttf"))
        assertTrue(isStockRoboto("/system/fonts/Roboto.ttf"))
    }

    @Test
    fun otherFontsAreNotStock() {
        assertFalse(isStockRoboto(null))
        assertFalse(isStockRoboto("/system/fonts/SECRobotoLight-Regular.ttf"))
        assertFalse(isStockRoboto("/system/fonts/RobotoFlex-Regular.ttf"))
        assertFalse(isStockRoboto("/data/app_fonts/0/Roboto-Regular.ttf"))
    }

    @Test
    fun coversOnlyLettersInTheCharacterMap() {
        val font = fontMapping('A'.code, 'Z'.code)
        assertTrue(coversText(font, "AZ"))
        assertFalse(coversText(font, "Aa"))
    }

    @Test
    fun damagedDataCoversNothing() {
        assertFalse(coversText(ByteBuffer.allocate(3), "A"))
    }

    /** A font holding only a format 12 `cmap` with one range. */
    private fun fontMapping(first: Int, last: Int): ByteBuffer =
        ByteBuffer.allocate(68).apply {
            putInt(0, 0x00010000)
            putShort(4, 1) // one table
            putInt(12, 0x636D6170) // 'cmap'
            putInt(20, 28) // cmap offset
            putShort(30, 1) // one subtable
            putInt(36, 12) // subtable offset within cmap
            putShort(40, 12) // format
            putInt(52, 1) // one group
            putInt(56, first)
            putInt(60, last)
            putInt(64, 1)
        }
}
