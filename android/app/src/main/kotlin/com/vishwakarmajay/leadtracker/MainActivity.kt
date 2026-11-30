package com.vishwakarmajay.leadtracker

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var documents: DocumentBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        ShareBridge(applicationContext).attach(messenger)
        documents = DocumentBridge(this).also { it.attach(messenger) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Cold start. Skip intents Android re-delivers: an activity recreated
        // from saved state, or a relaunch from Recents, carries the same share
        // that was already handled.
        val launchedFromHistory =
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !launchedFromHistory) {
            ShareIntake.handle(applicationContext, intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        // Warm start: the app is already running (launchMode singleTop).
        super.onNewIntent(intent)
        setIntent(intent)
        ShareIntake.handle(applicationContext, intent)
    }

    @Deprecated("Needed for ACTION_CREATE_DOCUMENT from a FlutterActivity")
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (documents?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        // Plugins (file_picker) receive their results through here.
        super.onActivityResult(requestCode, resultCode, data)
    }
}
