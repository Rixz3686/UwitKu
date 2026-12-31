package id.uwitku.uwitku_mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "id.uwitku.uwitku_mobile/file_transfer"
        private const val REQ_CREATE_DOCUMENT = 9101
        private const val REQ_OPEN_DOCUMENT = 9102
    }

    private var pendingResult: MethodChannel.Result? = null
    private var pendingContent: String? = null
    private var pendingFilename: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (pendingResult != null) {
                result.error("BUSY", "Operasi file lain sedang berlangsung", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "saveTextFile" -> {
                    val filename = call.argument<String>("filename") ?: "export.txt"
                    val content = call.argument<String>("content") ?: ""
                    val rawMime = call.argument<String>("mimeType") ?: "text/plain"
                    val cleanMime = rawMime.substringBefore(';').trim().ifEmpty { "text/plain" }
                    pendingResult = result
                    pendingContent = content
                    pendingFilename = filename
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = cleanMime
                        putExtra(Intent.EXTRA_TITLE, filename)
                    }
                    launchPicker(intent, REQ_CREATE_DOCUMENT, result)
                }
                "pickTextFile" -> {
                    pendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }
                    launchPicker(intent, REQ_OPEN_DOCUMENT, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun launchPicker(intent: Intent, requestCode: Int, result: MethodChannel.Result) {
        try {
            startActivityForResult(intent, requestCode)
        } catch (e: Exception) {
            clearPending()
            result.error("NO_ACTIVITY", e.message ?: "File picker tidak tersedia", null)
        }
    }

    private fun clearPending() {
        pendingResult = null
        pendingContent = null
        pendingFilename = null
    }

    override fun onDestroy() {
        clearPending()
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_CREATE_DOCUMENT && requestCode != REQ_OPEN_DOCUMENT) return

        val result = pendingResult
        val contentToWrite = pendingContent
        val fallbackName = pendingFilename ?: "file"
        clearPending()

        if (result == null) return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }

        try {
            if (requestCode == REQ_CREATE_DOCUMENT) {
                contentResolver.openOutputStream(uri, "wt")?.use { out ->
                    out.write((contentToWrite ?: "").toByteArray(Charsets.UTF_8))
                } ?: throw IllegalStateException("Gagal membuka tujuan penyimpanan")
                result.success(queryDisplayName(uri) ?: fallbackName)
            } else {
                val text = contentResolver.openInputStream(uri)?.use { input ->
                    input.bufferedReader(Charsets.UTF_8).readText()
                } ?: throw IllegalStateException("Gagal membaca file")
                result.success(
                    mapOf(
                        "name" to (queryDisplayName(uri) ?: "file"),
                        "content" to text
                    )
                )
            }
        } catch (e: Exception) {
            result.error("FILE_TRANSFER_ERROR", e.message ?: "Gagal memproses file", null)
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) return cursor.getString(idx)
            }
        }
        return uri.lastPathSegment
    }
}
