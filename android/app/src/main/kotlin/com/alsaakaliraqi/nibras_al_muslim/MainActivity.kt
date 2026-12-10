package com.alsaakaliraqi.nibras_al_muslim

import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // الانحراف المغناطيسي (الفرق بين الشمال المغناطيسي والجغرافي) من نموذج المجال المغناطيسي العالمي المدمج بأندرويد
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nibras/geomag")
            .setMethodCallHandler { call, result ->
                if (call.method == "declination") {
                    val lat = (call.argument<Double>("lat") ?: 0.0).toFloat()
                    val lng = (call.argument<Double>("lng") ?: 0.0).toFloat()
                    val alt = (call.argument<Double>("alt") ?: 0.0).toFloat()
                    val field = GeomagneticField(lat, lng, alt, System.currentTimeMillis())
                    result.success(field.declination.toDouble())
                } else {
                    result.notImplemented()
                }
            }
    }
}
