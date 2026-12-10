package io.github.zamudio1243.live_progress

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri

/**
 * Handles action taps and dismissals. Ending a Live Update happens here, so it
 * works without a Flutter engine.
 */
class LiveProgressReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(EXTRA_ID, 0)
        val actionId = intent.getStringExtra(EXTRA_ACTION_ID)
        when (intent.action) {
            ACTION_PRESSED ->
                if (actionId != null) {
                    LiveProgressPlugin.dispatch(id, EventKind.ACTION_PRESSED, actionId)
                } else if (LiveProgressNotifications.markEnded(id)) {
                    LiveProgressNotifications.cancel(context, id)
                    LiveProgressNotifications.notifyEnded(id)
                    LiveProgressPlugin.dispatch(id, EventKind.ENDED_BY_ACTION, null)
                }
            ACTION_DISMISSED ->
                if (LiveProgressNotifications.markEnded(id)) {
                    LiveProgressNotifications.notifyEnded(id)
                    LiveProgressPlugin.dispatch(id, EventKind.DISMISSED, null)
                }
        }
    }

    internal companion object {
        private const val ACTION_PRESSED = "io.github.zamudio1243.live_progress.PRESSED"
        private const val ACTION_DISMISSED = "io.github.zamudio1243.live_progress.DISMISSED"
        private const val EXTRA_ID = "id"
        private const val EXTRA_ACTION_ID = "actionId"

        /** [actionId] null ends the Live Update. */
        fun action(context: Context, id: Int, index: Int, actionId: String?): PendingIntent =
            broadcast(context, ACTION_PRESSED, id, "$index") { putExtra(EXTRA_ACTION_ID, actionId) }

        fun dismissed(context: Context, id: Int): PendingIntent =
            broadcast(context, ACTION_DISMISSED, id, "dismissed") {}

        /** [path] keeps each id's intents distinct, so one does not replace another. */
        private fun broadcast(
            context: Context,
            action: String,
            id: Int,
            path: String,
            extras: Intent.() -> Unit,
        ): PendingIntent {
            val intent = Intent(context, LiveProgressReceiver::class.java)
                .setAction(action)
                .setData(Uri.parse("live-progress://$id/$path"))
                .putExtra(EXTRA_ID, id)
                .apply(extras)
            return PendingIntent.getBroadcast(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
