package io.github.saksham245.adaptive_system_font

import android.content.Context
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Reports the font files behind Android's default typeface. */
class AdaptiveSystemFontPlugin :
    FlutterPlugin,
    AdaptiveSystemFontHostApi {
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        AdaptiveSystemFontHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun getSystemFont(knownFingerprint: String?): SystemFontInfo {
        val fingerprint = defaultFontFingerprint()
        if (fingerprint == knownFingerprint) {
            val sdk = Build.VERSION.SDK_INT.toLong()
            return SystemFontInfo(sdk, false, emptyList(), fingerprint, true)
        }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            SystemFontReader.read(fingerprint)
        } else {
            LegacyFontReader(context).read(fingerprint)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        AdaptiveSystemFontHostApi.setUp(binding.binaryMessenger, null)
    }
}
