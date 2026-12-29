package com.isc.mobimap.mobimapFlutter

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.os.Build
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.Person
import androidx.core.app.RemoteInput
import java.io.Serializable
import java.net.HttpURLConnection
import java.net.URL
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.concurrent.thread
import kotlin.math.abs
import kotlin.math.roundToInt

object CustomNotificationHelper {

    private const val CHANNEL_ID = "custom_view_channel"
    private const val CHANNEL_NAME = "Custom View Notifications"

    const val REPLY_KEY = "reply_text"

    /** What the caller may override. Kept in the event intents, so an update looks the same. */
    data class Look(val payload: String = "", val action: String? = null, val color: Int? = null) : Serializable

    /** Set while a Flutter engine is attached; events are dropped without one. */
    var onEvent: ((Map<String, Any>) -> Unit)? = null

    fun sendEvent(id: Int, kind: String, value: String) {
        onEvent?.invoke(mapOf("id" to id, "kind" to kind, "value" to value))
    }

    /** Look per type; colours follow NotifColor in ios/NotificationContent. */
    private enum class Style(
        val icon: Int,
        val tint: Int,
        val header: Int = 0, // 0 = no banner behind the title
        val openLabel: String? = "Mở",
        val dismissLabel: String? = "Bỏ qua",
    ) {
        INFO(R.drawable.ic_notification, 0xFF6366F1.toInt()),
        SUCCESS(R.drawable.ic_notif_success, 0xFF228B22.toInt(), openLabel = null, dismissLabel = "OK"),
        WARNING(R.drawable.ic_notif_warning, 0xFFE95A0C.toInt(), R.drawable.notif_header_warning, "Xem"),
        PROMO(R.drawable.ic_notif_promo, 0xFF6366F1.toInt(), R.drawable.notif_header_promo, "Xem ngay", null),
        IMAGE(R.drawable.ic_notif_image, 0xFF6366F1.toInt(), openLabel = "Xem ngay"),
        PROGRESS(R.drawable.ic_notif_success, 0xFF228B22.toInt(), openLabel = "Xem chi tiết"),
        COUNTDOWN(R.drawable.ic_notif_clock, 0xFFE95A0C.toInt(), openLabel = "Mua ngay"),
        CAROUSEL(R.drawable.ic_notif_image, 0xFF6366F1.toInt(), openLabel = "Xem ngay"),
        RATING(R.drawable.ic_notif_promo, 0xFFF2991A.toInt(), openLabel = "Mở app"),
        CHAT(R.drawable.ic_notif_chat, 0xFF6366F1.toInt()),
        CHART(R.drawable.ic_notif_chart, 0xFF228B22.toInt(), openLabel = "Xem chi tiết"),
        POLL(R.drawable.ic_notif_poll, 0xFF9352DE.toInt(), openLabel = "Mở app");

        companion object {
            /** [type] is NotifType.name from Dart; unknown falls back to INFO, as on iOS. */
            fun of(type: String) = entries.find { it.name.equals(type, ignoreCase = true) } ?: INFO
        }
    }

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
        type: String = "info",
        imageUrl: String? = null,
        data: Map<String, Any?> = emptyMap(),
        look: Look = Look(),
    ) {
        val style = Style.of(type)
        val pkg = context.packageName
        if (style == Style.IMAGE && !imageUrl.isNullOrEmpty()) {
            // Network is not allowed on the main thread. Without an image, show text only.
            val appContext = context.applicationContext
            thread { post(appContext, id, title, body, style, look, loadImage(imageUrl)) }
        } else if (style == Style.CHAT) {
            postChat(context, id, title, data, look)
        } else if (style == Style.CAROUSEL) {
            val urls = (data["imageUrls"] as? List<*>).orEmpty().filterIsInstance<String>().take(5)
            val appContext = context.applicationContext
            thread {
                // Small RGB_565 images: the system drops a view whose bitmaps exceed about 5 MB.
                val images = urls.mapNotNull { loadImage(it, 600, Bitmap.Config.RGB_565) }
                val extra = if (images.isEmpty()) null else carouselView(pkg, images)
                post(appContext, id, title, body, style, look, null, extra)
            }
        } else {
            val extra = when (style) {
                Style.PROGRESS -> progressView(pkg, data)
                Style.COUNTDOWN -> countdownView(pkg, remainingMs(data))
                Style.RATING -> ratingView(context, id, title, data, look)
                Style.CHART -> chartView(pkg, data)
                Style.POLL -> pollView(context, id, title, data, look)
                else -> null
            }
            val timeout = if (style == Style.COUNTDOWN) remainingMs(data).coerceAtLeast(1) else 0
            post(context, id, title, body, style, look, null, extra, timeout)
        }
    }

    private fun remainingMs(data: Map<String, Any?>): Long =
        ((data["endsAt"] as? Number)?.toLong() ?: 0) - System.currentTimeMillis()

    private fun progressView(pkg: String, data: Map<String, Any?>): RemoteViews? {
        val steps = (data["steps"] as? List<*>).orEmpty().filterIsInstance<String>()
        if (steps.isEmpty()) return null
        val current = (data["current"] as? Number)?.toInt() ?: 0
        return RemoteViews(pkg, R.layout.notif_extra_progress).apply {
            setProgressBar(R.id.notif_progress, steps.size, current + 1, false)
            // Android 12+ may reuse the inflated view on update; avoid adding steps twice.
            removeAllViews(R.id.notif_steps)
            steps.forEachIndexed { i, name ->
                addView(R.id.notif_steps, RemoteViews(pkg, R.layout.notif_step_item).apply {
                    setTextViewText(R.id.notif_step_label, name)
                    setImageViewResource(
                        R.id.notif_step_icon,
                        if (i <= current) R.drawable.ic_notif_success else R.drawable.ic_notif_step,
                    )
                    setInt(
                        R.id.notif_step_icon, "setColorFilter",
                        if (i <= current) Style.PROGRESS.tint else Color.GRAY,
                    )
                })
            }
        }
    }

    private fun countdownView(pkg: String, remaining: Long) =
        RemoteViews(pkg, R.layout.notif_extra_countdown).apply {
            setChronometerCountDown(R.id.notif_countdown, true)
            setChronometer(R.id.notif_countdown, SystemClock.elapsedRealtime() + remaining, null, true)
        }

    private fun carouselView(pkg: String, images: List<Bitmap>) =
        RemoteViews(pkg, R.layout.notif_extra_carousel).apply {
            removeAllViews(R.id.notif_flipper)
            images.forEach { image ->
                addView(R.id.notif_flipper, RemoteViews(pkg, R.layout.notif_carousel_item).apply {
                    setImageViewBitmap(R.id.notif_carousel_image, image)
                })
            }
        }

    private fun ratingView(context: Context, id: Int, title: String, data: Map<String, Any?>, look: Look): RemoteViews {
        val rating = (data["rating"] as? Number)?.toInt() ?: 0
        val stars = listOf(
            R.id.notif_star_1, R.id.notif_star_2, R.id.notif_star_3, R.id.notif_star_4, R.id.notif_star_5,
        )
        return RemoteViews(context.packageName, R.layout.notif_extra_rating).apply {
            stars.forEachIndexed { i, star ->
                val n = i + 1
                setImageViewResource(
                    star, if (n <= rating) R.drawable.ic_notif_promo else R.drawable.ic_notif_star_outline,
                )
                setInt(star, "setColorFilter", Style.RATING.tint)
                setOnClickPendingIntent(star, eventIntent(context, id, title, "rating", data, look, n))
            }
        }
    }

    private fun eventIntent(
        context: Context,
        id: Int,
        title: String,
        kind: String,
        data: Map<String, Any?>,
        look: Look,
        index: Int = 0,
        flag: Int = PendingIntent.FLAG_IMMUTABLE,
    ): PendingIntent = PendingIntent.getBroadcast(
        context, id * 10 + index,
        Intent(context, NotificationActionReceiver::class.java)
            .putExtra("notif_id", id).putExtra("kind", kind).putExtra("title", title)
            .putExtra("index", index).putExtra("data", HashMap(data)).putExtra("look", look),
        PendingIntent.FLAG_UPDATE_CURRENT or flag,
    )

    private fun chartView(pkg: String, data: Map<String, Any?>): RemoteViews? {
        val points = (data["points"] as? List<*>).orEmpty().filterIsInstance<Number>().map { it.toFloat() }
        if (points.size < 2) return null
        val first = points.first()
        val last = points.last()
        val change = if (first == 0f) 0f else (last - first) / abs(first) * 100
        val color = if (last >= first) Style.CHART.tint else 0xFFDC2626.toInt()
        val number = NumberFormat.getInstance().apply { maximumFractionDigits = 2 }.format(last)
        return RemoteViews(pkg, R.layout.notif_extra_chart).apply {
            setTextViewText(R.id.notif_chart_value, "$number ${data["unit"] ?: ""}")
            setTextViewText(
                R.id.notif_chart_change,
                String.format(Locale.getDefault(), "%s %.2f%%", if (change < 0) "▼" else "▲", abs(change)),
            )
            setTextColor(R.id.notif_chart_change, color)
            setImageViewBitmap(R.id.notif_chart_image, chartBitmap(points, color))
        }
    }

    /** RemoteViews has no canvas, so the line is drawn to a bitmap. */
    private fun chartBitmap(points: List<Float>, color: Int): Bitmap {
        val w = 800f
        val h = 180f
        val inset = 6f
        val low = points.min()
        val range = (points.max() - low).coerceAtLeast(1e-6f)
        val line = Path()
        points.forEachIndexed { i, p ->
            val x = w * i / (points.size - 1)
            val y = inset + (h - 2 * inset) * (1 - (p - low) / range)
            if (i == 0) line.moveTo(x, y) else line.lineTo(x, y)
        }
        val area = Path(line).apply { lineTo(w, h); lineTo(0f, h); close() }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val clear = color and 0x00FFFFFF
        return Bitmap.createBitmap(w.toInt(), h.toInt(), Bitmap.Config.ARGB_8888).also { bitmap ->
            val canvas = Canvas(bitmap)
            paint.shader = LinearGradient(0f, 0f, 0f, h, clear or 0x59000000, clear, Shader.TileMode.CLAMP)
            canvas.drawPath(area, paint)
            paint.shader = null
            paint.color = color
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 6f
            paint.strokeJoin = Paint.Join.ROUND
            canvas.drawPath(line, paint)
        }
    }

    private fun pollView(context: Context, id: Int, title: String, data: Map<String, Any?>, look: Look): RemoteViews? {
        val options = (data["options"] as? List<*>).orEmpty().filterIsInstance<String>().take(4)
        if (options.isEmpty()) return null
        val given = (data["votes"] as? List<*>).orEmpty()
        val selected = data["selected"] as? Int
        val votes = options.indices.map { i ->
            ((given.getOrNull(i) as? Number)?.toInt() ?: 0) + if (i == selected) 1 else 0
        }
        val total = votes.sum().coerceAtLeast(1)
        val pkg = context.packageName
        return RemoteViews(pkg, R.layout.notif_extra_poll).apply {
            removeAllViews(R.id.notif_poll)
            options.forEachIndexed { i, option ->
                addView(R.id.notif_poll, RemoteViews(pkg, R.layout.notif_poll_item).apply {
                    setTextViewText(R.id.notif_poll_label, if (i == selected) "✓ $option" else option)
                    if (selected == null) {
                        // Results show only after voting.
                        setOnClickPendingIntent(R.id.notif_poll_row, eventIntent(context, id, title, "vote", data, look, i))
                    } else {
                        val percent = (votes[i] * 100f / total).roundToInt()
                        setTextViewText(R.id.notif_poll_percent, "$percent%")
                        setProgressBar(R.id.notif_poll_bar, 100, percent, false)
                    }
                })
            }
        }
    }

    /** Uses the system conversation style: it already has bubbles, avatars and inline reply. */
    private fun postChat(context: Context, id: Int, title: String, data: Map<String, Any?>, look: Look) {
        val style = NotificationCompat.MessagingStyle(Person.Builder().setName("Bạn").build())
        val messages = (data["messages"] as? List<*>).orEmpty().filterIsInstance<Map<*, *>>()
        val now = System.currentTimeMillis()
        messages.forEachIndexed { i, m ->
            val sender = (m["sender"] as? String)?.let { Person.Builder().setName(it).build() }
            style.addMessage(m["text"] as? String ?: "", now - (messages.size - 1 - i) * 1000L, sender)
        }
        // The system writes the typed text into this intent, so it must be mutable.
        val mutable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val reply = NotificationCompat.Action.Builder(
            R.drawable.ic_notif_chat, "Trả lời", eventIntent(context, id, title, "reply", data, look, flag = mutable),
        ).addRemoteInput(RemoteInput.Builder(REPLY_KEY).setLabel("Nhập tin nhắn").build()).build()

        notify(context, id, NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(Style.CHAT.icon)
            .setStyle(style)
            .setColor(Style.CHAT.tint)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(openAppIntent(context, id, look.payload))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .addAction(reply)
            .build())
    }

    /** The intent of flutter_local_notifications, so that a tap reaches Dart with the payload. */
    private fun openAppIntent(
        context: Context,
        id: Int,
        payload: String,
        action: String = "SELECT_NOTIFICATION",
    ): PendingIntent = PendingIntent.getActivity(
        context, id,
        Intent(context, MainActivity::class.java)
            .setAction(action)
            .putExtra("notificationId", id)
            .putExtra("payload", payload)
            .putExtra("actionId", "open")
            .putExtra("cancelNotification", true),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun loadImage(
        url: String,
        maxSide: Int = 1024,
        config: Bitmap.Config = Bitmap.Config.ARGB_8888,
    ): Bitmap? = runCatching {
        val conn = URL(url).openConnection() as HttpURLConnection
        conn.connectTimeout = 5000
        conn.readTimeout = 5000
        try {
            val bytes = conn.inputStream.use { it.readBytes() }
            // Scale down: the system rejects notifications with large bitmaps.
            val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
            var sample = 1
            while (maxOf(opts.outWidth, opts.outHeight) / sample > maxSide) sample *= 2
            opts.inJustDecodeBounds = false
            opts.inSampleSize = sample
            opts.inPreferredConfig = config
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
        } finally {
            conn.disconnect()
        }
    }.onFailure { Log.e("CustomNotif", "Image load failed: ${it.message}") }.getOrNull()

    private fun post(
        context: Context,
        id: Int,
        title: String,
        body: String,
        style: Style,
        look: Look,
        image: Bitmap?,
        extra: RemoteViews? = null,
        timeoutMs: Long = 0, // 0 = stays until dismissed
    ) {
        val packageName = context.packageName
        val tint = look.color ?: style.tint
        val time = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date())

        // Collapsed view
        val collapsed = RemoteViews(packageName, R.layout.notification_custom_collapsed).apply {
            setTextViewText(R.id.notif_title, title)
            setTextViewText(R.id.notif_body, body)
            setTextViewText(R.id.notif_time, time)
            setImageViewResource(R.id.notif_icon, style.icon)
            setInt(R.id.notif_icon, "setColorFilter", tint)
        }

        // Expanded view
        val expanded = RemoteViews(packageName, R.layout.notification_custom_expanded).apply {
            setTextViewText(R.id.notif_title_exp, title)
            setTextViewText(R.id.notif_body_exp, body)
            setTextViewText(R.id.notif_time_exp, time)
            setImageViewResource(R.id.notif_icon_exp, style.icon)
            if (style.header != 0) {
                if (look.color != null) {
                    setInt(R.id.notif_header_exp, "setBackgroundColor", look.color)
                } else {
                    setInt(R.id.notif_header_exp, "setBackgroundResource", style.header)
                }
                setInt(R.id.notif_icon_exp, "setColorFilter", Color.WHITE)
                setTextColor(R.id.notif_title_exp, Color.WHITE)
                setTextColor(R.id.notif_time_exp, Color.WHITE)
            } else {
                setInt(R.id.notif_icon_exp, "setColorFilter", tint)
            }
            if (style == Style.PROMO) setViewVisibility(R.id.notif_badge_exp, View.VISIBLE)
            if (extra != null) {
                removeAllViews(R.id.notif_extra_exp)
                addView(R.id.notif_extra_exp, extra)
                setViewVisibility(R.id.notif_extra_exp, View.VISIBLE)
            }
            if (image != null) {
                setImageViewBitmap(R.id.notif_image_exp, image)
                setViewVisibility(R.id.notif_image_exp, View.VISIBLE)
            }
        }


        // PendingIntent: dismiss
        val dismissPendingIntent = PendingIntent.getBroadcast(
            context, id + 1000,
            // Explicit: Android 8+ does not deliver implicit broadcasts to manifest receivers.
            Intent(context, NotificationDismissReceiver::class.java).putExtra("notif_id", id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setCustomContentView(collapsed)
            .setCustomBigContentView(expanded)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setColor(tint)
            .setContentIntent(openAppIntent(context, id, look.payload))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true) // updates with the same id stay silent
            .setTimeoutAfter(timeoutMs)
            .apply {
                (look.action ?: style.openLabel)?.let {
                    addAction(
                        android.R.drawable.ic_menu_view, it,
                        openAppIntent(context, id, look.payload, "SELECT_FOREGROUND_NOTIFICATION"),
                    )
                }
                style.dismissLabel?.let { addAction(android.R.drawable.ic_delete, it, dismissPendingIntent) }
            }
            .build()

        notify(context, id, notification)
    }

    private fun notify(context: Context, id: Int, notification: Notification) {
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
