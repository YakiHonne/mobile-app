package com.yakihonne.yakihonne
import android.content.Context
import android.content.Intent
import org.unifiedpush.android.foss_embedded_fcm_distributor.EmbeddedDistributorReceiver
class EmbeddedDistributor: EmbeddedDistributorReceiver() {
    override val googleProjectNumber = "513087834506"

    override fun getEndpoint(context: Context, token: String, instance: String): String {
        return "Embedded-FCM/FCM?v2&instance=$instance&token=$token"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)

        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val tokens = prefs.getStringSet(TOKENS, null)?.toSet() ?: return
        prefs.edit().remove(TOKENS).apply()
        prefs.edit().putStringSet(TOKENS, tokens).commit()
    }

    private companion object {
        const val PREFS = "UP-embedded_fcm"
        const val TOKENS = "UP-embedded_fcm:tokens"
    }
}
