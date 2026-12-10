package io.github.zamudio1243.live_progress

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** LiveProgressPlugin */
class LiveProgressPlugin :
    FlutterPlugin,
    LiveProgressPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        LiveProgressPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        LiveProgressPluginApi.setUp(binding.binaryMessenger, null)
    }
}
