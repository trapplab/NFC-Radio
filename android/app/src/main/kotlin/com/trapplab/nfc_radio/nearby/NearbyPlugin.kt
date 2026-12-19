package com.trapplab.nfc_radio.nearby

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.location.LocationManager
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Platform side of nearby share, see lib/share/nearby_platform.dart. */
class NearbyPlugin(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    companion object {
        private const val TAG = "NearbyPlugin"
        const val METHOD_CHANNEL = "com.trapplab.nfc_radio/nearby"
        const val EVENT_CHANNEL = "com.trapplab.nfc_radio/nearby_events"
    }

    private val context: Context = activity.applicationContext
    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(messenger, EVENT_CHANNEL)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var events: EventChannel.EventSink? = null
    private var multicastLock: WifiManager.MulticastLock? = null
    private val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as WifiManager?
    private val wifiDirect = WifiDirect(context) { event ->
        mainHandler.post { events?.success(event) }
    }

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    private fun callback(result: MethodChannel.Result) = object : WifiDirect.Callback {
        private var done = false
        override fun success(value: Any?) {
            if (done) return
            done = true
            mainHandler.post { result.success(value) }
        }

        override fun error(code: String, message: String?) {
            if (done) return
            done = true
            mainHandler.post { result.error(code, message, null) }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "capabilities" -> result.success(
                mapOf(
                    "sdkInt" to Build.VERSION.SDK_INT,
                    "wifiDirect" to wifiDirect.isSupported,
                    "wifiEnabled" to (wifiManager?.isWifiEnabled ?: false),
                    "locationEnabled" to isLocationEnabled(),
                    "deviceName" to deviceName(),
                )
            )
            "acquireMulticastLock" -> {
                acquireMulticastLock()
                result.success(null)
            }
            "releaseMulticastLock" -> {
                releaseMulticastLock()
                result.success(null)
            }
            "freeBytes" -> {
                val path = call.argument<String>("path") ?: context.filesDir.absolutePath
                try {
                    result.success(StatFs(path).availableBytes)
                } catch (e: IllegalArgumentException) {
                    result.success(null)
                }
            }
            "openWifiSettings" -> {
                openSettings(
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        Settings.Panel.ACTION_WIFI
                    } else {
                        Settings.ACTION_WIFI_SETTINGS
                    }
                )
                result.success(null)
            }
            "openLocationSettings" -> {
                openSettings(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                result.success(null)
            }
            "startReceiver" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.error("UNSUPPORTED", "Wi-Fi Direct needs Android 10+", null)
                    return
                }
                val name = call.argument<String>("networkName")
                val passphrase = call.argument<String>("passphrase")
                val txt = call.argument<Map<String, String>>("txt")
                if (name == null || passphrase == null || txt == null) {
                    result.error("INVALID_ARGUMENT", "Missing arguments", null)
                    return
                }
                wifiDirect.startReceiver(name, passphrase, txt, callback(result))
            }
            "stopReceiver" -> {
                wifiDirect.stopReceiver()
                result.success(null)
            }
            "startDiscovery" -> wifiDirect.startDiscovery(callback(result))
            "stopDiscovery" -> {
                wifiDirect.stopDiscovery()
                result.success(null)
            }
            "connect" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.error("UNSUPPORTED", "Wi-Fi Direct needs Android 10+", null)
                    return
                }
                val name = call.argument<String>("networkName")
                val passphrase = call.argument<String>("passphrase")
                if (name == null || passphrase == null) {
                    result.error("INVALID_ARGUMENT", "Missing arguments", null)
                    return
                }
                wifiDirect.connect(
                    name,
                    passphrase,
                    call.argument<String>("deviceAddress"),
                    callback(result),
                )
            }
            "disconnect" -> {
                wifiDirect.disconnect()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
        events = sink
    }

    override fun onCancel(arguments: Any?) {
        events = null
    }

    private fun acquireMulticastLock() {
        if (multicastLock?.isHeld == true) return
        multicastLock = wifiManager?.createMulticastLock("nfc_radio_share")?.apply {
            setReferenceCounted(false)
            acquire()
        }
    }

    private fun releaseMulticastLock() {
        try {
            multicastLock?.let { if (it.isHeld) it.release() }
        } catch (e: RuntimeException) {
            Log.w(TAG, "Releasing multicast lock failed", e)
        }
        multicastLock = null
    }

    private fun isLocationEnabled(): Boolean {
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager?
            ?: return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            manager.isLocationEnabled
        } else {
            @Suppress("DEPRECATION")
            Settings.Secure.getInt(
                context.contentResolver,
                Settings.Secure.LOCATION_MODE,
                Settings.Secure.LOCATION_MODE_OFF,
            ) != Settings.Secure.LOCATION_MODE_OFF
        }
    }

    private fun deviceName(): String {
        val name = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N_MR1) {
            Settings.Global.getString(context.contentResolver, Settings.Global.DEVICE_NAME)
        } else {
            null
        }
        return if (name.isNullOrBlank()) Build.MODEL else name
    }

    private fun openSettings(action: String) {
        try {
            activity.startActivity(Intent(action))
        } catch (e: Exception) {
            Log.w(TAG, "Cannot open settings $action", e)
        }
    }

    fun dispose() {
        wifiDirect.dispose()
        releaseMulticastLock()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }
}
