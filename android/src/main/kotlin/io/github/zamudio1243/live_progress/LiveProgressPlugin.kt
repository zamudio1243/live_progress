package io.github.zamudio1243.live_progress

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import java.util.concurrent.CopyOnWriteArraySet

class LiveProgressPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.RequestPermissionsResultListener,
    LiveProgressHostApi {
    private lateinit var context: Context
    private var flutterApi: LiveProgressFlutterApi? = null
    private var activity: ActivityPluginBinding? = null
    private var permissionResult: CompletableDeferred<Boolean>? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        LiveProgressHostApi.setUp(binding.binaryMessenger, this)
        flutterApi = LiveProgressFlutterApi(binding.binaryMessenger).also(attached::add)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        LiveProgressHostApi.setUp(binding.binaryMessenger, null)
        flutterApi?.let(attached::remove)
        flutterApi = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activity?.removeRequestPermissionsResultListener(this)
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun configure(channelName: String, smallIcon: String) =
        LiveProgressNotifications.configure(context, channelName, smallIcon)

    override fun availability(): AvailabilityMessage {
        val manager = NotificationManagerCompat.from(context)
        return when {
            !manager.areNotificationsEnabled() -> AvailabilityMessage.NOTIFICATIONS_DENIED
            Build.VERSION.SDK_INT < 36 -> AvailabilityMessage.NOT_PROMOTED_ON_THIS_VERSION
            !manager.canPostPromotedNotifications() -> AvailabilityMessage.PROMOTION_DISABLED
            else -> AvailabilityMessage.PROMOTED
        }
    }

    override suspend fun requestPermission(): Boolean {
        val needsAsking = Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        if (!needsAsking) return NotificationManagerCompat.from(context).areNotificationsEnabled()
        val activity = activity?.activity
            ?: throw FlutterError("no-activity", "requestPermission needs a foreground activity", null)
        val result = CompletableDeferred<Boolean>()
        permissionResult?.cancel()
        permissionResult = result
        ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_CODE)
        return result.await()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        permissionResult?.complete(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
        return true
    }

    override fun openPromotionSettings() {
        if (Build.VERSION.SDK_INT >= 36) {
            try {
                return launch(appSettings(Settings.ACTION_APP_NOTIFICATION_PROMOTION_SETTINGS))
            } catch (_: ActivityNotFoundException) {
            }
        }
        if (Build.VERSION.SDK_INT >= 26) {
            launch(appSettings(Settings.ACTION_APP_NOTIFICATION_SETTINGS))
        } else {
            launch(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", context.packageName, null),
                ),
            )
        }
    }

    private fun appSettings(action: String): Intent =
        Intent(action).putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)

    private fun launch(intent: Intent) {
        val activity = activity?.activity
        if (activity != null) {
            activity.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    override fun start(content: ContentMessage): Long =
        LiveProgressNotifications.start(context, content).toLong()

    override fun update(id: Long, content: ContentMessage) =
        LiveProgressNotifications.update(context, id.toInt(), content)

    override fun end(id: Long, last: ContentMessage?, dismissAfterMillis: Long?) =
        LiveProgressNotifications.end(context, id.toInt(), last, dismissAfterMillis)

    override fun active(): List<Long> =
        LiveProgressNotifications.activeIds(context).map(Int::toLong)

    internal companion object {
        private const val REQUEST_CODE = 0x11fe
        private val attached = CopyOnWriteArraySet<LiveProgressFlutterApi>()

        /** Sends an event to every running Flutter engine. Drops it when none runs. */
        fun dispatch(id: Int, kind: EventKind, actionId: String?) {
            for (api in attached) {
                CoroutineScope(Dispatchers.Main).launch {
                    runCatching { api.onEvent(id.toLong(), kind, actionId) }
                }
            }
        }
    }
}
