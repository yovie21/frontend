package com.example.frontend

import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "warungku/scanner_sound")
            .setMethodCallHandler { call, result ->
                if (call.method == "beep") {
                    val tone = ToneGenerator(AudioManager.STREAM_MUSIC, 90)
                    tone.startTone(ToneGenerator.TONE_PROP_BEEP, 65)
                    Handler(Looper.getMainLooper()).postDelayed({
                        tone.startTone(ToneGenerator.TONE_PROP_ACK, 90)
                    }, 85)
                    Handler(Looper.getMainLooper()).postDelayed({ tone.release() }, 220)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
