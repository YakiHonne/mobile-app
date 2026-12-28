package com.yakihonne.yakihonne

import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import org.unifiedpush.flutter.connector.INT_ACTION_MESSAGE
import org.unifiedpush.flutter.connector.Plugin
import org.unifiedpush.flutter.connector.UnifiedPushReceiver

class PushReceiver : UnifiedPushReceiver() {
    override fun getEngine(context: Context): FlutterEngine =
        super.getEngine(context).apply { plugins.add(GroupedNotifications()) }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != INT_ACTION_MESSAGE) {
            super.onReceive(context, intent)
            return
        }

        if (Plugin.pluginChannel == null) {
            getEngine(context)
        }

        when (GroupedNotifications.isListening) {
            true -> {
                super.onReceive(context, intent)
                return
            }
            false -> return
            null -> Unit
        }

        val pending = goAsync()
        val wakeLock = context.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "yakihonne:push")
            .apply { acquire(MAX_WAIT_MS) }
        val handler = Handler(Looper.getMainLooper())
        val deadline = SystemClock.elapsedRealtime() + MAX_WAIT_MS

        handler.post(object : Runnable {
            override fun run() {
                val isListening = GroupedNotifications.isListening
                if (isListening == null && SystemClock.elapsedRealtime() < deadline) {
                    handler.postDelayed(this, CHECK_EVERY_MS)
                    return
                }

                if (isListening == true) {
                    super@PushReceiver.onReceive(context, intent)
                }
                if (wakeLock.isHeld) {
                    wakeLock.release()
                }
                pending.finish()
            }
        })
    }

    private companion object {
        const val MAX_WAIT_MS = 45_000L
        const val CHECK_EVERY_MS = 100L
    }
}
