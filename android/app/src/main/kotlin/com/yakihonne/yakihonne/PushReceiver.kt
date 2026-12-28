package com.yakihonne.yakihonne

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import org.unifiedpush.flutter.connector.UnifiedPushReceiver

class PushReceiver : UnifiedPushReceiver() {
    override fun getEngine(context: Context): FlutterEngine =
        super.getEngine(context).apply { plugins.add(GroupedNotifications()) }
}
