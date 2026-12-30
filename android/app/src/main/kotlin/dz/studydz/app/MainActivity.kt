package dz.studydz.app

import android.Manifest
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val main = Handler(Looper.getMainLooper())
    private val pages = PdfPages()

    // One background thread: Android's PDF reader can only be used from one place at a time, and the
    // main thread has to stay free or the screen freezes.
    private var worker: ExecutorService? = null
    private var waitingForPermission: Pair<MethodCall, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        worker = Executors.newSingleThreadExecutor()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dz.studydz.app/pdf")
            .setMethodCallHandler { call, result -> handle(call, result) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        worker?.execute { pages.close() }
        worker?.shutdown()
        worker = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "filesDir" -> result.success(filesDir.path)
            "openPdf" -> inBackground(result) { pages.open(call.argument<String>("path")!!) }
            "renderPage" -> inBackground(result) {
                pages.render(call.argument<String>("path")!!, call.argument<Int>("page")!!, call.argument<Int>("width")!!)
            }
            "closePdf" -> inBackground(result) { pages.close(); null }
            "saveToDownloads" -> save(call, result)
            "openSaved" -> result.success(start(viewer(call)))
            "shareSaved" -> result.success(start(Intent.createChooser(sender(call), null)))
            "openUrl" -> result.success(start(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url")))))
            "notificationSettings" -> {
                val page = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                val details = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))
                result.success((Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && start(page)) || start(details))
            }
            "online" -> result.success(online())
            "rateApp" -> {
                val market = Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$packageName"))
                    .setPackage("com.android.vending")
                val web = Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$packageName"))
                result.success(start(market) || start(web))
            }
            else -> result.notImplemented()
        }
    }

    private fun online(): Boolean {
        val network = getSystemService(ConnectivityManager::class.java) ?: return true
        return network.getNetworkCapabilities(network.activeNetwork)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) ?: false
    }

    private fun save(call: MethodCall, result: MethodChannel.Result) {
        val permission = Manifest.permission.WRITE_EXTERNAL_STORAGE
        if (DownloadsFolder.needsPermission && checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
            waitingForPermission?.second?.error("DENIED", null, null)
            waitingForPermission = call to result
            requestPermissions(arrayOf(permission), PERMISSION_REQUEST)
            return
        }
        inBackground(result) {
            DownloadsFolder.save(
                applicationContext,
                File(call.argument<String>("path")!!),
                call.argument<String>("name")!!,
                call.argument<String>("mime")!!,
            )
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != PERMISSION_REQUEST) return
        val (call, result) = waitingForPermission ?: return
        waitingForPermission = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) save(call, result)
        else result.error("DENIED", "the student refused the permission", null)
    }

    private fun viewer(call: MethodCall) = Intent(Intent.ACTION_VIEW)
        .setDataAndType(Uri.parse(call.argument<String>("uri")), call.argument<String>("mime"))
        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

    private fun sender(call: MethodCall): Intent {
        val file = Uri.parse(call.argument<String>("uri"))
        return Intent(Intent.ACTION_SEND)
            .setType(call.argument<String>("mime"))
            .putExtra(Intent.EXTRA_STREAM, file)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            // Without this, Android's "send with" window shows a number in place of the file's name.
            .apply { clipData = ClipData.newRawUri(null, file) }
    }

    private fun start(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (_: RuntimeException) { // no app can open it, or Android refuses the address
        false
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        val thread = worker ?: return result.error("CLOSED", null, null)
        thread.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: OutOfMemoryError) {
                main.post { result.error("MEMORY", e.message, null) }
            } catch (e: Exception) {
                main.post { result.error("FAILED", e.message, null) }
            }
        }
    }

    private companion object {
        const val PERMISSION_REQUEST = 71
    }
}
