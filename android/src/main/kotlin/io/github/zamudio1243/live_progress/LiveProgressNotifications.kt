package io.github.zamudio1243.live_progress

import android.app.Notification
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.graphics.drawable.IconCompat
import java.util.concurrent.ConcurrentHashMap

/** The Live Updates this process posted, for apps that run their own foreground service. */
object LiveProgressNotifications {
    internal const val CHANNEL_ID = "live_progress"
    private const val EXTRA_LIVE_PROGRESS = "io.github.zamudio1243.live_progress"

    private var smallIcon = 0
    private var lastId = 0
    private val built = ConcurrentHashMap<Int, Notification>()
    private val ended: MutableSet<Int> = ConcurrentHashMap.newKeySet()

    @Volatile
    private var onEnded: ((id: Int) -> Unit)? = null

    /**
     * The notification of the Live Update with [id], as last posted from Dart.
     * Pass it to `startForeground` with the same [id].
     */
    @JvmStatic
    fun current(context: Context, id: Int): Notification =
        built[id]
            ?: NotificationManagerCompat.from(context).activeNotifications
                .firstOrNull { it.id == id && isLiveProgress(it.notification) }
                ?.notification
            ?: throw IllegalArgumentException("No Live Update with id $id")

    /**
     * Calls [listener] with the id of each Live Update the person ends from the notification,
     * with a `LiveAction.end` button or by swiping it away, even without a Flutter engine.
     * It runs on the main thread. Pass null to stop, for example in `Service.onDestroy`.
     *
     * Android does not cancel a foreground service's notification, so a service that holds a
     * Live Update calls `stopSelf()` here to take it off the screen.
     */
    @JvmStatic
    fun setOnEnded(listener: ((id: Int) -> Unit)?) {
        onEnded = listener
    }

    internal fun notifyEnded(id: Int) {
        onEnded?.invoke(id)
    }

    internal fun configure(context: Context, channelName: String, smallIcon: String) {
        this.smallIcon = drawable(context, smallIcon)
        NotificationManagerCompat.from(context).createNotificationChannel(
            NotificationChannelCompat.Builder(CHANNEL_ID, NotificationManagerCompat.IMPORTANCE_DEFAULT)
                .setName(channelName)
                .build(),
        )
    }

    internal fun start(context: Context, content: ContentMessage): Int {
        val id = maxOf(lastId, activeIds(context).maxOrNull() ?: 0) + 1
        lastId = id
        post(context, id, build(context, id, content))
        return id
    }

    internal fun update(context: Context, id: Int, content: ContentMessage) {
        if (id in ended) return
        post(context, id, build(context, id, content))
    }

    internal fun end(context: Context, id: Int, last: ContentMessage?, dismissAfterMillis: Long?) {
        if (!markEnded(id)) return
        if (last == null) {
            cancel(context, id)
            return
        }
        val builder = builder(context, id, last)
        if (dismissAfterMillis != null) builder.setTimeoutAfter(dismissAfterMillis) else builder.setOngoing(false)
        post(context, id, builder.build())
    }

    internal fun activeIds(context: Context): List<Int> =
        NotificationManagerCompat.from(context).activeNotifications
            .filter { isLiveProgress(it.notification) && it.id !in ended }
            .map { it.id }

    /** Returns false when [id] had already ended. */
    internal fun markEnded(id: Int): Boolean = ended.add(id)

    internal fun cancel(context: Context, id: Int) {
        built.remove(id)
        NotificationManagerCompat.from(context).cancel(id)
    }

    private fun isLiveProgress(notification: Notification): Boolean =
        notification.extras.getBoolean(EXTRA_LIVE_PROGRESS)

    private fun post(context: Context, id: Int, notification: Notification) {
        built[id] = notification
        NotificationManagerCompat.from(context).notify(id, notification)
    }

    private fun build(context: Context, id: Int, content: ContentMessage): Notification =
        builder(context, id, content).build()

    private fun builder(context: Context, id: Int, content: ContentMessage): NotificationCompat.Builder {
        check(smallIcon != 0) { "Call LiveProgress.configure before the first Live Update" }
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(smallIcon)
            .setContentTitle(content.title)
            .setContentText(content.text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setRequestPromotedOngoing(true)
            .setContentIntent(openApp(context))
            .setDeleteIntent(LiveProgressReceiver.dismissed(context, id))
            .addExtras(Bundle().apply { putBoolean(EXTRA_LIVE_PROGRESS, true) })

        content.chipText?.let {
            if (Build.VERSION.SDK_INT >= 36) builder.setShortCriticalText(it) else builder.setSubText(it)
        }
        content.chipCountdownEpochMillis?.let {
            builder.setWhen(it).setShowWhen(true).setUsesChronometer(true).setChronometerCountDown(true)
        }
        progressStyle(context, content)?.let(builder::setStyle)
        content.actionLabels.forEachIndexed { index, label ->
            val actionId = content.actionIds[index]
            builder.addAction(0, label, LiveProgressReceiver.action(context, id, index, actionId))
        }
        return builder
    }

    /** Falls back to a plain progress bar below Android 16, inside androidx. */
    private fun progressStyle(context: Context, content: ContentMessage): NotificationCompat.ProgressStyle? {
        val style = NotificationCompat.ProgressStyle()
        when (content.barKind) {
            BarKind.NONE -> return null
            BarKind.INDETERMINATE -> return style.setProgressIndeterminate(true)
            BarKind.PROGRESS -> Unit
        }
        content.segmentLengths.forEachIndexed { index, length ->
            val segment = NotificationCompat.ProgressStyle.Segment(length.toInt())
            content.segmentColors[index]?.let { segment.setColor(it.toInt()) }
            style.addProgressSegment(segment)
        }
        content.pointPositions.forEachIndexed { index, position ->
            val point = NotificationCompat.ProgressStyle.Point(position.toInt())
            content.pointColors[index]?.let { point.setColor(it.toInt()) }
            style.addProgressPoint(point)
        }
        content.trackerIcon?.let { style.setProgressTrackerIcon(icon(context, it)) }
        content.startIcon?.let { style.setProgressStartIcon(icon(context, it)) }
        content.endIcon?.let { style.setProgressEndIcon(icon(context, it)) }
        return style.setProgress(content.barPosition.toInt())
    }

    private fun openApp(context: Context): PendingIntent? {
        val launch: Intent = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: return null
        return PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_IMMUTABLE)
    }

    private fun icon(context: Context, name: String): IconCompat =
        IconCompat.createWithResource(context, drawable(context, name))

    private fun drawable(context: Context, name: String): Int {
        val id = context.resources.getIdentifier(name, "drawable", context.packageName)
        require(id != 0) { "No drawable named $name in android/app/src/main/res/drawable" }
        return id
    }
}
