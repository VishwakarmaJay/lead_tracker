package com.vishwakarmajay.leadtracker

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/**
 * Saves an app-private file to a place the user picks with Android's
 * "Save to…" screen (Storage Access Framework, ACTION_CREATE_DOCUMENT).
 * Used for backups: the file is streamed, never loaded into memory, and no
 * storage permission is needed.
 *
 * Dart side: lib/core/instances/document_saver.dart.
 * Native code: changes need a new Shorebird release, not a patch.
 */
class DocumentBridge(private val activity: Activity) {
    companion object {
        const val REQUEST_SAVE = 4711
        private const val TAG = "LeadTrackerDocs"
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    /** The file waiting to be written once the user picks a place. */
    private var pending: Pair<String, MethodChannel.Result>? = null

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, "lead_tracker/documents").setMethodCallHandler { call, result ->
            when (call.method) {
                "saveFile" ->
                    save(
                        call.argument<String>("path"),
                        call.argument<String>("name"),
                        call.argument<String>("mimeType"),
                        result,
                    )
                else -> result.notImplemented()
            }
        }
    }

    private fun save(path: String?, name: String?, mimeType: String?, result: MethodChannel.Result) {
        if (path == null || name == null || !File(path).isFile) {
            result.error("bad_args", "Nothing to save.", null)
            return
        }
        if (pending != null) {
            result.error("busy", "A save is already in progress.", null)
            return
        }
        val intent =
            Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = mimeType ?: "application/octet-stream"
                putExtra(Intent.EXTRA_TITLE, name)
            }
        pending = path to result
        try {
            activity.startActivityForResult(intent, REQUEST_SAVE)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("no_app", "No app on this phone can save files.", null)
        }
    }

    /** Returns true when the result was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_SAVE) return false
        val (path, result) = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false) // The user backed out.
            return true
        }
        executor.execute {
            try {
                File(path).inputStream().use { input ->
                    val output =
                        activity.contentResolver.openOutputStream(uri, "wt")
                            ?: throw IOException("no output stream")
                    output.use { input.copyTo(it, 64 * 1024) }
                }
                mainHandler.post { result.success(true) }
            } catch (e: Exception) {
                Log.w(TAG, "Saving failed: ${e.javaClass.simpleName}")
                // Don't leave a half-written file behind.
                try {
                    DocumentsContract.deleteDocument(activity.contentResolver, uri)
                } catch (ignored: Exception) {
                }
                mainHandler.post {
                    result.error("write_failed", "The file could not be written there.", null)
                }
            }
        }
        return true
    }
}
