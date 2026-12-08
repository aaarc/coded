package com.example.coded

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingLog = false

    override fun onCreate(savedInstanceState: Bundle?) {
        pendingLog = savedInstanceState?.getBoolean("pendingLog") ?: (intent.action == StreakWidget.LOG)
        super.onCreate(savedInstanceState)
    }

    override fun onStop() {
        super.onStop()
        StreakWidget.refresh(this)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        outState.putBoolean("pendingLog", pendingLog)
        super.onSaveInstanceState(outState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == StreakWidget.LOG) {
            pendingLog = true
            channel?.invokeMethod("openLog", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences(StreakWidget.PREFS, MODE_PRIVATE)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "coded/local").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> result.success(prefs.getString("journal", null))
                    "save" -> {
                        val journal = call.arguments as? String
                        if (journal == null) {
                            result.error("bad_journal", "Expected a JSON string.", null)
                        } else {
                            writer.execute {
                                if (prefs.edit().putString("journal", journal).commit()) {
                                    result.success(null)
                                } else {
                                    result.error("write_failed", "Could not save this journal.", null)
                                }
                            }
                        }
                    }
                    "widget" -> {
                        StreakWidget.publish(
                            this,
                            call.argument<String>("title").orEmpty(),
                            call.argument<String>("subtitle").orEmpty(),
                            call.argument<String>("unit") ?: "eva",
                            if (call.argument<Boolean>("celebration") == true) call.argument<Boolean>("milestone") else null
                        )
                        result.success(prefs.getStringSet("widget_seen", emptySet()).orEmpty().toList())
                    }
                    "pinWidget" -> {
                        val manager = AppWidgetManager.getInstance(this)
                        val sent = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            manager.isRequestPinAppWidgetSupported &&
                            manager.requestPinAppWidget(ComponentName(this, StreakWidget::class.java), null, null)
                        result.success(sent)
                    }
                    "consumeLogIntent" -> {
                        result.success(pendingLog)
                        pendingLog = false
                        if (intent.action == StreakWidget.LOG) intent.action = Intent.ACTION_MAIN
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    companion object {
        private val writer = Executors.newSingleThreadExecutor()
    }
}

