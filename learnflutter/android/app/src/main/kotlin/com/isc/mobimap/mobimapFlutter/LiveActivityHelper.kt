package com.isc.mobimap.mobimapFlutter

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat

object LiveActivityHelper {

    private const val CHANNEL_ID = "live_activity_channel"
    private const val NOTIF_ID   = 9001

    // Static data reused on update (update only carries state, not title/subtitle)
    private var savedTitle    = ""
    private var savedSubtitle = ""

    fun init(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Live Activity",
                NotificationManager.IMPORTANCE_LOW   // no sound/vibrate on every update
            ).apply {
                description = "Real-time activity tracking"
                setShowBadge(false)
            }
            context.getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }
    }

    fun start(context: Context, title: String, subtitle: String) {
        savedTitle    = title
        savedSubtitle = subtitle
        manager(context).notify(NOTIF_ID, build(context, title, subtitle, "Đang chuẩn bị", "--", 0))
    }

    fun update(context: Context, status: String, eta: String, progress: Int) {
        // Same NOTIF_ID → update in-place, no flicker, no alert
        manager(context).notify(NOTIF_ID, build(context, savedTitle, savedSubtitle, status, eta, progress))
    }

    fun end(context: Context) {
        manager(context).cancel(NOTIF_ID)
        savedTitle    = ""
        savedSubtitle = ""
    }

    private fun build(
        context: Context,
        title: String,
        subtitle: String,
        status: String,
        eta: String,
        progress: Int,   // 0..100
    ): Notification {
        val views = RemoteViews(context.packageName, R.layout.live_activity).apply {
            setTextViewText(R.id.tv_title,  title)
            setTextViewText(R.id.tv_status, status)   // subtitle row shows current status
            setTextViewText(R.id.tv_eta,    eta)
            setProgressBar(R.id.progress_bar, 100, progress, false)
        }

        val launchIntent = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
        val pendingIntent = PendingIntent.getActivity(
            context, 0, launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_directions)
            .setCustomContentView(views)
            .setCustomBigContentView(views)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setContentIntent(pendingIntent)
            .build()
    }

    private fun manager(context: Context) =
        context.getSystemService(NotificationManager::class.java)
}
