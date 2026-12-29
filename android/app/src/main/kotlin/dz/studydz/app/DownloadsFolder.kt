package dz.studydz.app

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import java.io.File
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** Puts a copy of a document in the phone's own Download folder, where a print shop can find it. */
internal object DownloadsFolder {
    private const val FOLDER = "StudyDZ"

    /** Android 9 and older need a permission that the student has to accept. */
    val needsPermission = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q

    /** Returns the address of the copy and the place to show to the student. Throws when it failed. */
    fun save(context: Context, source: File, name: String, mime: String): Map<String, String> {
        if (!source.exists() || source.length() == 0L) throw IOException("nothing to copy")
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) modern(context, source, name, mime)
        else legacy(context, source, name, mime)
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun modern(context: Context, source: File, name: String, mime: String): Map<String, String> {
        val resolver = context.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, mime)
            put(MediaStore.Downloads.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/$FOLDER")
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IOException("the Download folder is not available")
        try {
            resolver.openOutputStream(uri).use { out ->
                if (out == null) throw IOException("cannot write")
                source.inputStream().use { it.copyTo(out) }
            }
            resolver.update(uri, ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }, null, null)
            // Android adds "(1)" when the name is already taken, so ask for the final one.
            val finalName = resolver.query(uri, arrayOf(MediaStore.Downloads.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: name
            return mapOf("uri" to uri.toString(), "place" to "Download/$FOLDER/$finalName")
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
    }

    @Suppress("DEPRECATION")
    private fun legacy(context: Context, source: File, name: String, mime: String): Map<String, String> {
        val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), FOLDER)
        if (!dir.isDirectory && !dir.mkdirs()) throw IOException("cannot create the folder")
        val target = File(dir, name)
        source.copyTo(target, overwrite = true)
        if (target.length() != source.length()) throw IOException("the copy is not complete")
        // The scanner gives the content address that other apps are allowed to open.
        var uri: Uri? = null
        val done = CountDownLatch(1)
        MediaScannerConnection.scanFile(context, arrayOf(target.path), arrayOf(mime)) { _, found ->
            uri = found
            done.countDown()
        }
        done.await(5, TimeUnit.SECONDS)
        return mapOf("uri" to (uri?.toString() ?: ""), "place" to "Download/$FOLDER/$name")
    }
}
