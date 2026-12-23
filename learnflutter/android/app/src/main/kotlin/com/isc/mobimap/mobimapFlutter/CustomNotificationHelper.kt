package com.isc.mobimap.mobimapFlutter

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object CustomNotificationHelper {

    private const val CHANNEL_ID = "custom_view_channel"
    private const val CHANNEL_NAME = "Custom View Notifications"

    fun init(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications with custom XML layout"
            }
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    fun show(
        context: Context,
        id: Int,
        title: String,
        body: String,
        payload: String = "",
    ) {
        val packageName = context.packageName
        val time = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date())

        // Collapsed view
        val collapsed = RemoteViews(packageName, R.layout.notification_custom_collapsed).apply {
            setTextViewText(R.id.notif_title, title)
            setTextViewText(R.id.notif_body, body)
            setTextViewText(R.id.notif_time, time)
        }

        // Expanded view
        val expanded = RemoteViews(packageName, R.layout.notification_custom_expanded).apply {
            setTextViewText(R.id.notif_title_exp, title)
            setTextViewText(R.id.notif_body_exp, body)
            setTextViewText(R.id.notif_time_exp, time)
            // PendingIntents set after openPendingIntent/dismissPendingIntent are built below
        }

        // PendingIntent: open app
        val openPendingIntent = PendingIntent.getActivity(
            context, id,
            context.packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // PendingIntent: dismiss
        val dismissPendingIntent = PendingIntent.getBroadcast(
            context, id + 1000,
            Intent("com.learnflutter.DISMISS_NOTIFICATION").putExtra("notif_id", id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Wire RemoteViews buttons in expanded layout
        expanded.setOnClickPendingIntent(R.id.notif_action_primary, openPendingIntent)
        expanded.setOnClickPendingIntent(R.id.notif_action_dismiss, dismissPendingIntent)

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setCustomContentView(collapsed)
            .setCustomBigContentView(expanded)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            // Standard action buttons — visible on all Android versions
            .addAction(android.R.drawable.ic_menu_view, "Mở", openPendingIntent)
            .addAction(android.R.drawable.ic_delete, "Bỏ qua", dismissPendingIntent)
            .build()

        try {
            NotificationManagerCompat.from(context).notify(id, notification)
            Log.d("CustomNotif", "Shown id=$id api=${Build.VERSION.SDK_INT}")
        } catch (e: SecurityException) {
            Log.e("CustomNotif", "Permission denied: ${e.message}")
        } catch (e: Exception) {
            Log.e("CustomNotif", "Error: ${e.message}")
        }
    }
}
