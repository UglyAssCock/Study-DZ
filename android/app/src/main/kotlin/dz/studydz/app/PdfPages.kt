package dz.studydz.app

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Draws the pages of one PDF at a time. Always used from the same background thread.
 *
 * The size of the picture depends on the width asked for, never on the size of the page: some scanned
 * books have huge pages, and drawing those at full size used to run out of memory on weak phones.
 */
internal class PdfPages {
    private var path: String? = null
    private var file: ParcelFileDescriptor? = null
    private var renderer: PdfRenderer? = null

    fun open(newPath: String): Map<String, Any> {
        val r = rendererFor(newPath)
        var width = 595
        var height = 842
        if (r.pageCount > 0) {
            val page = r.openPage(0)
            width = page.width
            height = page.height
            page.close()
        }
        return mapOf("pages" to r.pageCount, "width" to width, "height" to height)
    }

    fun render(newPath: String, index: Int, width: Int): ByteArray {
        val r = rendererFor(newPath)
        return try {
            draw(r, index, width)
        } catch (e: OutOfMemoryError) {
            System.gc()
            draw(r, index, max(480, width / 2))
        }
    }

    private fun draw(r: PdfRenderer, index: Int, width: Int): ByteArray {
        val page = r.openPage(index)
        var bitmap: Bitmap? = null
        try {
            var w = width
            var h = (w.toDouble() * page.height / page.width).roundToInt().coerceAtLeast(1)
            if (w.toLong() * h > MAX_PIXELS) {
                val scale = sqrt(MAX_PIXELS / (w.toDouble() * h))
                w = (w * scale).roundToInt()
                h = (h * scale).roundToInt()
            }
            val b = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            bitmap = b
            b.eraseColor(Color.WHITE)
            page.render(b, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            val out = ByteArrayOutputStream(256 * 1024)
            b.compress(Bitmap.CompressFormat.JPEG, 88, out)
            return out.toByteArray()
        } finally {
            bitmap?.recycle()
            page.close()
        }
    }

    private fun rendererFor(newPath: String): PdfRenderer {
        val current = renderer
        if (current != null && path == newPath) return current
        close()
        val fd = ParcelFileDescriptor.open(File(newPath), ParcelFileDescriptor.MODE_READ_ONLY)
        try {
            val r = PdfRenderer(fd)
            file = fd
            renderer = r
            path = newPath
            return r
        } catch (e: Exception) {
            fd.close()
            throw e
        }
    }

    fun close() {
        try {
            renderer?.close()
        } catch (_: Exception) {
        }
        try {
            file?.close()
        } catch (_: Exception) {
        }
        renderer = null
        file = null
        path = null
    }

    private companion object {
        const val MAX_PIXELS = 9_000_000L
    }
}
