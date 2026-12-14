package net.icodet.owner

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugins.GeneratedPluginRegistrant

/**
 * Refreshes the widget without the app being open.
 *
 * An inexact alarm wakes a short-lived Flutter engine that runs
 * `widgetRefreshMain` in Dart, so the token stays in the keystore and the
 * widget never has to know how to authenticate.
 */
class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val pending = goAsync()
        WidgetRefresh.run(context)
        Handler(Looper.getMainLooper()).postDelayed({
            try {
                pending.finish()
            } catch (_: Exception) {
            }
        }, WidgetRefresh.KEEP_ALIVE_MS + 500)
    }
}

object WidgetRefresh {
    private const val INTERVAL_MINUTES = 45L
    private const val FIRST_DELAY_MINUTES = 3L
    const val KEEP_ALIVE_MS = 9_000L
    private const val REQUEST_CODE = 1001

    fun schedule(context: Context) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        try {
            alarm.setInexactRepeating(
                AlarmManager.ELAPSED_REALTIME,
                SystemClock.elapsedRealtime() + FIRST_DELAY_MINUTES * 60_000L,
                INTERVAL_MINUTES * 60_000L,
                intent(context),
            )
        } catch (_: Exception) {
        }
    }

    fun cancel(context: Context) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        try {
            alarm.cancel(intent(context))
        } catch (_: Exception) {
        }
    }

    private fun intent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST_CODE,
        Intent(context, WidgetRefreshReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /** Boots a headless engine, runs the refresh, and shuts the engine down. */
    fun run(context: Context) {
        val app = context.applicationContext
        val engine = try {
            FlutterEngine(app)
        } catch (_: Exception) {
            return
        }
        try {
            GeneratedPluginRegistrant.registerWith(engine)
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(app)
            loader.ensureInitializationComplete(app, null)
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "widgetRefreshMain"),
            )
        } catch (_: Exception) {
            engine.destroy()
            return
        }
        Handler(Looper.getMainLooper()).postDelayed({ engine.destroy() }, KEEP_ALIVE_MS)
    }
}
