package com.isc.mobimap.mobimapFlutter

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationManagerCompat

class NotificationDismissReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("notif_id", -1)
        if (id != -1) NotificationManagerCompat.from(context).cancel(id)
    }
}
