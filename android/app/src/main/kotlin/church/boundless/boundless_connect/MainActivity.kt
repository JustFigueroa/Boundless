package church.boundless.boundless_connect

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.provider.CalendarContract
import android.content.ActivityNotFoundException

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "church.boundless.connect/calendar")
            .setMethodCallHandler { call, result ->
                if (call.method != "add") { result.notImplemented(); return@setMethodCallHandler }
                try {
                    val intent = Intent(Intent.ACTION_INSERT).setData(CalendarContract.Events.CONTENT_URI)
                        .putExtra(CalendarContract.Events.TITLE, call.argument<String>("title"))
                        .putExtra(CalendarContract.Events.DESCRIPTION, call.argument<String>("description"))
                        .putExtra(CalendarContract.Events.EVENT_LOCATION, call.argument<String>("location"))
                        .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, call.argument<Number>("start")!!.toLong())
                        .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, call.argument<Number>("end")!!.toLong())
                    startActivity(intent)
                    result.success(false) // The user still chooses Save in the calendar app.
                } catch (e: ActivityNotFoundException) {
                    result.error("NO_CALENDAR", "No calendar application is installed", null)
                } catch (e: Exception) {
                    result.error("CALENDAR_ERROR", "Could not open calendar", null)
                }
            }
    }
}
