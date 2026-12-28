package com.yakihonne.yakihonne

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import me.carda.awesome_notifications.core.AwesomeNotifications
import me.carda.awesome_notifications.core.builders.NotificationBuilder
import me.carda.awesome_notifications.core.enumerators.NotificationSource
import me.carda.awesome_notifications.core.models.NotificationModel

class GroupedNotifications : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private lateinit var context: Context
    private var isListening: Boolean? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "grouped_notifications").apply {
            setMethodCallHandler(this@GroupedNotifications)
        }
        current = this
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        if (current === this) {
            current = null
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "setListening") {
            isListening = call.arguments as Boolean
            result.success(null)
            return
        }

        if (call.method != "show") {
            result.notImplemented()
            return
        }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.success(false)
            return
        }

        try {
            show(call.argument("notification")!!, call.argument("summary")!!)
            result.success(true)
        } catch (e: Exception) {
            result.error("not_shown", e.message, null)
        }
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun show(notification: Map<String, Any?>, summary: Map<String, Any?>) {
        val child = model(notification)
        val header = model(summary).apply { groupSummary = true }
        val childNotification = build(child)
        val headerNotification = Notification.Builder
            .recoverBuilder(context, build(header))
            .setGroupAlertBehavior(Notification.GROUP_ALERT_CHILDREN)
            .build()

        val manager = context.getSystemService(NotificationManager::class.java)
        manager.notify(header.content.id, headerNotification)
        manager.notify(child.content.id, childNotification)
    }

    private fun model(content: Map<String, Any?>): NotificationModel =
        (NotificationModel().fromMap(mapOf("content" to content)) as NotificationModel).apply {
            this.content.registerCreatedEvent(
                AwesomeNotifications.getApplicationLifeCycle(),
                NotificationSource.Local,
            )
        }

    private fun build(model: NotificationModel): Notification =
        NotificationBuilder.getNewBuilder().createNewAndroidNotification(context, null, model)

    companion object {
        private var current: GroupedNotifications? = null

        val isListening: Boolean?
            get() = current?.isListening
    }
}
