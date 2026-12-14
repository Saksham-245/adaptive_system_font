package io.github.saksham245.adaptive_system_font

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import java.io.File
import java.io.RandomAccessFile
import java.nio.channels.FileChannel

/**
 * Android 11 and older cannot say which file a typeface came from. This draws
 * sample text with [Typeface.DEFAULT] and looks for a readable font file that
 * draws exactly the same pixels. No match means no font, never a guess.
 */
internal class LegacyFontReader(private val context: Context) {
    private val typefaces = HashMap<File, Typeface?>()

    fun read(fingerprint: String): SystemFontInfo {
        val sdk = Build.VERSION.SDK_INT.toLong()
        val candidates = candidates()
        val regular = find(candidates, Typeface.DEFAULT)
            ?: return SystemFontInfo(sdk, false, emptyList(), fingerprint, false)
        if (isStockRoboto(regular.absolutePath)) {
            return SystemFontInfo(sdk, true, emptyList(), fingerprint, false)
        }

        val faces = mutableListOf(face(regular, 400, false))
        val seen = mutableSetOf(regular)
        for ((weight, italic, typeface) in otherStyles()) {
            val file = find(candidates, typeface) ?: continue
            if (seen.add(file)) faces.add(face(file, weight, italic))
        }
        return SystemFontInfo(sdk, false, faces, fingerprint, false)
    }

    private fun otherStyles(): List<Triple<Int, Boolean, Typeface>> {
        val styles = mutableListOf(
            Triple(700, false, Typeface.create(Typeface.DEFAULT, Typeface.BOLD)),
            Triple(400, true, Typeface.create(Typeface.DEFAULT, Typeface.ITALIC)),
            Triple(700, true, Typeface.create(Typeface.DEFAULT, Typeface.BOLD_ITALIC)),
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            styles.add(Triple(500, false, Typeface.create(Typeface.DEFAULT, 500, false)))
        }
        return styles
    }

    private fun find(candidates: List<File>, target: Typeface): File? {
        val expected = draw(target)
        val width = paint(target).measureText(SAMPLE)
        return candidates.firstOrNull { file ->
            val typeface = load(file) ?: return@firstOrNull false
            paint(typeface).measureText(SAMPLE) == width && draw(typeface).sameAs(expected)
        }
    }

    /**
     * Null for unreadable files and for fonts without the sample's letters.
     * The second check matters: Android fills missing letters from the default
     * font, so such a file would otherwise look like a match.
     */
    private fun load(file: File): Typeface? = typefaces.getOrPut(file) {
        runCatching {
            val hasLetters = RandomAccessFile(file, "r").use {
                coversText(
                    it.channel.map(FileChannel.MapMode.READ_ONLY, 0, it.length()),
                    SAMPLE,
                )
            }
            if (hasLetters) Typeface.createFromFile(file) else null
        }.getOrNull()
    }

    private fun paint(face: Typeface) = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = face
        textSize = TEXT_SIZE
    }

    private fun draw(face: Typeface): Bitmap {
        val bitmap = Bitmap.createBitmap(WIDTH, HEIGHT, Bitmap.Config.ALPHA_8)
        Canvas(bitmap).drawText(SAMPLE, 0f, TEXT_SIZE, paint(face))
        return bitmap
    }

    private fun face(file: File, weight: Int, italic: Boolean) = SystemFontFace(
        bytes = file.readBytes(),
        ttcIndex = 0,
        weight = weight.toLong(),
        italic = italic,
        path = file.absolutePath,
    )

    private fun candidates(): List<File> {
        val system = FONT_DIRECTORIES.flatMap { File(it).listFiles()?.toList().orEmpty() }
        return (system + downloadedFonts())
            .filter { isFontFile(it.name) && it.canRead() && it.length() <= MAX_FILE_BYTES }
            // Roboto first, so stock devices finish after one comparison.
            .sortedWith(compareBy({ !isStockRoboto(it.absolutePath) }, { it.name }))
    }

    /**
     * Samsung ships fonts from its store as separate apps. They are copied to
     * the cache so they can be compared. Android 11 hides other apps, so this
     * only finds them on Android 10 and older.
     */
    private fun downloadedFonts(): List<File> = runCatching {
        val cache = File(context.cacheDir, "adaptive_system_font").apply { mkdirs() }
        context.packageManager.getInstalledApplications(0)
            .filter { it.packageName.startsWith(FLIPFONT_PREFIX) }
            .flatMap { app ->
                val assets = context.createPackageContext(app.packageName, 0).assets
                assets.list("fonts").orEmpty().filter(::isFontFile).map { name ->
                    File(cache, "${app.packageName}-$name").also { copy ->
                        assets.open("fonts/$name").use { input ->
                            copy.outputStream().use { input.copyTo(it) }
                        }
                    }
                }
            }
    }.getOrDefault(emptyList())

    private companion object {
        const val SAMPLE = "Hamburgefonstiv0123"
        const val TEXT_SIZE = 48f
        const val WIDTH = 1024
        const val HEIGHT = 72
        const val MAX_FILE_BYTES = 20 * 1024 * 1024
        const val FLIPFONT_PREFIX = "com.monotype.android.font."
        val FONT_DIRECTORIES = listOf("/system/fonts", "/product/fonts", "/system_ext/fonts")
    }
}

internal fun isFontFile(name: String): Boolean =
    listOf(".ttf", ".otf", ".ttc").any { name.endsWith(it, ignoreCase = true) }
