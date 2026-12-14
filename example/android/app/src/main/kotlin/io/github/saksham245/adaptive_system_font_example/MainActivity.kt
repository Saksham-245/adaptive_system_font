package io.github.saksham245.adaptive_system_font_example

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.os.Build
import android.util.TypedValue
import android.view.View
import android.widget.TextView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry
            .registerViewFactory("native-text", NativeTextFactory())
    }
}

/** A plain TextView, the reference the Flutter text should match. */
private class NativeTextFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val params = args as Map<*, *>
        val weight = params["weight"] as Int
        val italic = params["italic"] as Boolean
        val view = TextView(context).apply {
            text = params["text"] as String
            maxLines = 1
            includeFontPadding = false
            setTextColor(Color.BLACK)
            // DIP, not SP, to match Flutter's unscaled text.
            setTextSize(TypedValue.COMPLEX_UNIT_DIP, (params["size"] as Double).toFloat())
            typeface = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                Typeface.create(Typeface.DEFAULT, weight, italic)
            } else {
                val style = when {
                    weight >= 600 && italic -> Typeface.BOLD_ITALIC
                    weight >= 600 -> Typeface.BOLD
                    italic -> Typeface.ITALIC
                    else -> Typeface.NORMAL
                }
                Typeface.create(Typeface.DEFAULT, style)
            }
        }
        return object : PlatformView {
            override fun getView(): View = view
            override fun dispose() {}
        }
    }
}
