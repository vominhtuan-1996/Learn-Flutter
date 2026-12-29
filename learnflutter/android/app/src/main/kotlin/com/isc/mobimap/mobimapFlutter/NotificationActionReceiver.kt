package com.isc.mobimap.mobimapFlutter

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.RemoteInput

/**
 * Star, poll option or chat reply on a notification: show it again with the result
 * and pass the event to Dart.
 */
class NotificationActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("notif_id", -1)
        if (id == -1) return
        val title = intent.getStringExtra("title") ?: ""
        val index = intent.getIntExtra("index", -1)
        @Suppress("DEPRECATION", "UNCHECKED_CAST") // the typed getter needs API 33
        val data = (intent.getSerializableExtra("data") as? HashMap<String, Any?>).orEmpty()

        @Suppress("DEPRECATION")
        val look = intent.getSerializableExtra("look") as? CustomNotificationHelper.Look
            ?: CustomNotificationHelper.Look()

        when (val kind = intent.getStringExtra("kind")) {
            "rating" -> {
                val thanks = "Cảm ơn bạn đã đánh giá $index sao!"
                CustomNotificationHelper.show(context, id, title, thanks, kind, data = data + ("rating" to index), look = look)
                CustomNotificationHelper.sendEvent(id, kind, "$index")
            }
            "vote" -> {
                CustomNotificationHelper.show(
                    context, id, title, "Cảm ơn bạn đã bình chọn!", "poll", data = data + ("selected" to index), look = look,
                )
                CustomNotificationHelper.sendEvent(id, kind, "$index")
            }
            "reply" -> {
                val text = RemoteInput.getResultsFromIntent(intent)
                    ?.getCharSequence(CustomNotificationHelper.REPLY_KEY)?.toString() ?: return
                val messages = (data["messages"] as? List<*>).orEmpty() + hashMapOf("sender" to null, "text" to text)
                // Posting again is required: it also ends the "sending" spinner on the reply.
                CustomNotificationHelper.show(
                    context, id, title, text, "chat", data = data + ("messages" to ArrayList(messages)), look = look,
                )
                CustomNotificationHelper.sendEvent(id, kind, text)
            }
        }
    }
}
