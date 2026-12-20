package com.trapplab.nfc_radio.nearby

import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.net.wifi.p2p.WifiP2pConfig
import android.net.wifi.p2p.WifiP2pManager
import android.net.wifi.p2p.nsd.WifiP2pDnsSdServiceInfo
import android.net.wifi.p2p.nsd.WifiP2pDnsSdServiceRequest
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.RequiresApi

/**
 * Wi-Fi Direct link for nearby share.
 *
 * Receiver: creates a P2P group with a known name/passphrase and announces
 * it, together with the TLS port and certificate fingerprint, as a DNS-SD
 * service. Sender: discovers that service and joins the group without a
 * system dialog (API 29+). The actual transfer then runs over a normal TCP
 * connection to the group owner, handled in Dart.
 */
@SuppressLint("MissingPermission")
class WifiDirect(
    private val context: Context,
    private val emit: (Map<String, Any?>) -> Unit,
) {
    companion object {
        private const val TAG = "NearbyWifiDirect"
        const val SERVICE_TYPE = "_nfcradio._tcp"
        private const val SERVICE_INSTANCE = "nfcradio"
        private const val DISCOVERY_INTERVAL_MS = 15_000L
        private const val DISCOVERABLE_INTERVAL_MS = 20_000L
        private const val CONNECT_TIMEOUT_MS = 45_000L
        private const val CONNECT_POLL_MS = 1_000L
        private const val GROUP_INFO_RETRIES = 10
        private const val GROUP_INFO_RETRY_MS = 300L
        private const val TXT_FREQUENCY = "fq"
    }

    private val manager = context.getSystemService(Context.WIFI_P2P_SERVICE) as WifiP2pManager?
    private val handler = Handler(Looper.getMainLooper())
    private var channel: WifiP2pManager.Channel? = null

    private var receiverActive = false
    private var discovering = false
    private var pendingConnect: Callback? = null
    private var connectDeadline = 0L
    private var connectNetworkName: String? = null
    private val peerFrequencies = mutableMapOf<String, Int>()

    /** Result callback independent of Flutter, see [NearbyPlugin]. */
    interface Callback {
        fun success(value: Any?)
        fun error(code: String, message: String?)
    }

    val isSupported: Boolean
        get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            manager != null &&
            context.packageManager.hasSystemFeature(PackageManager.FEATURE_WIFI_DIRECT)

    private fun channel(): WifiP2pManager.Channel {
        channel?.let { return it }
        val created = manager!!.initialize(context, Looper.getMainLooper()) { channel = null }
        channel = created
        return created
    }

    private fun listener(
        op: String,
        onSuccess: () -> Unit = {},
        onFailure: (Int) -> Unit = {},
    ) = object : WifiP2pManager.ActionListener {
        override fun onSuccess() {
            Log.d(TAG, "$op ok")
            onSuccess()
        }

        override fun onFailure(reason: Int) {
            Log.w(TAG, "$op failed: ${reasonName(reason)}")
            onFailure(reason)
        }
    }

    private fun logPeers(ch: WifiP2pManager.Channel) {
        manager?.requestPeers(ch) { peers ->
            val list = peers?.deviceList.orEmpty()
            Log.d(TAG, "peers (${list.size}): " + list.joinToString {
                "${it.deviceName}/${it.deviceAddress} go=${it.isGroupOwner} status=${it.status}"
            })
        }
    }

    private fun logGroup(ch: WifiP2pManager.Channel) {
        manager?.requestGroupInfo(ch) { group ->
            if (group == null) {
                Log.d(TAG, "group: none")
            } else {
                Log.d(TAG, "group: ${group.networkName} owner=${group.owner?.deviceAddress} " +
                    "iface=${group.`interface`} freq=${group.frequency} " +
                    "clients=${group.clientList.size}")
            }
        }
    }

    private fun reasonName(reason: Int) = when (reason) {
        WifiP2pManager.P2P_UNSUPPORTED -> "P2P_UNSUPPORTED"
        WifiP2pManager.BUSY -> "BUSY"
        WifiP2pManager.NO_SERVICE_REQUESTS -> "NO_SERVICE_REQUESTS"
        else -> "ERROR"
    }

    /** Runs [block] and reports a missing runtime permission as an error. */
    private inline fun guarded(callback: Callback, block: () -> Unit) {
        if (!isSupported) {
            callback.error("UNSUPPORTED", "Wi-Fi Direct needs Android 13+")
            return
        }
        try {
            block()
        } catch (e: SecurityException) {
            Log.w(TAG, "Missing permission", e)
            callback.error("PERMISSION", e.message)
        } catch (e: Exception) {
            Log.e(TAG, "Wi-Fi Direct error", e)
            callback.error("ERROR", e.message)
        }
    }

    // ========== RECEIVER ==========

    private val keepDiscoverable = object : Runnable {
        override fun run() {
            if (!receiverActive) return
            try {
                val ch = channel()
                manager?.discoverPeers(ch, listener("receiver discoverPeers"))
                logGroup(ch)
            } catch (e: Exception) {
                Log.w(TAG, "discoverPeers failed", e)
            }
            handler.postDelayed(this, DISCOVERABLE_INTERVAL_MS)
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    fun startReceiver(
        networkName: String,
        passphrase: String,
        txt: Map<String, String>,
        callback: Callback,
    ) = guarded(callback) {
        val ch = channel()
        resetReceiver {
            createGroup(ch, networkName, passphrase, WifiP2pConfig.GROUP_OWNER_BAND_2GHZ, txt, callback)
        }
    }

    /**
     * Creates the group on [band]. With the automatic band the group follows
     * the channel of a connected Wi-Fi (often 5 GHz), where a sender that is
     * connected to another Wi-Fi does not find it: P2P discovery listens on the
     * 2.4 GHz social channels. Falls back to the automatic band if the device
     * cannot open a 2.4 GHz group.
     */
    @RequiresApi(Build.VERSION_CODES.Q)
    private fun createGroup(
        ch: WifiP2pManager.Channel,
        networkName: String,
        passphrase: String,
        band: Int,
        txt: Map<String, String>,
        callback: Callback,
    ) {
        val config = WifiP2pConfig.Builder()
            .setNetworkName(networkName)
            .setPassphrase(passphrase)
            .setGroupOperatingBand(band)
            .build()
        try {
            manager!!.createGroup(ch, config, listener(
                "createGroup band=$band",
                onSuccess = { announceWithFrequency(ch, txt, callback, GROUP_INFO_RETRIES) },
                onFailure = { reason ->
                    if (band != WifiP2pConfig.GROUP_OWNER_BAND_AUTO) {
                        Log.w(TAG, "2.4 GHz group failed (${reasonName(reason)}), using any band")
                        removeGroup {
                            createGroup(ch, networkName, passphrase,
                                WifiP2pConfig.GROUP_OWNER_BAND_AUTO, txt, callback)
                        }
                    } else {
                        callback.error("CREATE_GROUP_FAILED", reasonName(reason))
                    }
                },
            ))
        } catch (e: SecurityException) {
            callback.error("PERMISSION", e.message)
        }
    }

    /**
     * Adds the group's frequency to the TXT record, so a sender can join the
     * group without scanning all channels first.
     */
    private fun announceWithFrequency(
        ch: WifiP2pManager.Channel,
        txt: Map<String, String>,
        callback: Callback,
        retries: Int,
    ) {
        try {
            manager!!.requestGroupInfo(ch) { group ->
                val frequency = group?.frequency ?: 0
                when {
                    frequency > 0 -> announceService(ch, txt + (TXT_FREQUENCY to "$frequency"), callback)
                    retries > 0 -> handler.postDelayed(
                        { announceWithFrequency(ch, txt, callback, retries - 1) },
                        GROUP_INFO_RETRY_MS,
                    )
                    else -> announceService(ch, txt, callback)
                }
            }
        } catch (e: SecurityException) {
            callback.error("PERMISSION", e.message)
        }
    }

    private fun announceService(
        ch: WifiP2pManager.Channel,
        txt: Map<String, String>,
        callback: Callback,
    ) {
        val service = WifiP2pDnsSdServiceInfo.newInstance(SERVICE_INSTANCE, SERVICE_TYPE, txt)
        try {
            manager!!.addLocalService(ch, service, listener(
                "addLocalService",
                onSuccess = {
                    receiverActive = true
                    handler.removeCallbacks(keepDiscoverable)
                    handler.post(keepDiscoverable)
                    callback.success(null)
                },
                onFailure = { callback.error("ADD_SERVICE_FAILED", reasonName(it)) },
            ))
        } catch (e: SecurityException) {
            callback.error("PERMISSION", e.message)
        }
    }

    fun stopReceiver() {
        if (!isSupported) return
        receiverActive = false
        handler.removeCallbacks(keepDiscoverable)
        try {
            resetReceiver {}
            manager?.stopPeerDiscovery(channel(), listener("receiver stopPeerDiscovery"))
        } catch (e: Exception) {
            Log.w(TAG, "stopReceiver failed", e)
        }
    }

    /** Removes announced services and an existing group, then runs [then]. */
    private fun resetReceiver(then: () -> Unit) {
        val ch = channel()
        manager!!.clearLocalServices(ch, listener(
            "clearLocalServices",
            onSuccess = { removeGroup(then) },
            onFailure = { removeGroup(then) },
        ))
    }

    private fun removeGroup(then: () -> Unit) {
        try {
            manager!!.removeGroup(channel(), listener("removeGroup", onSuccess = then, onFailure = { then() }))
        } catch (e: SecurityException) {
            then()
        }
    }

    // ========== SENDER ==========

    private val discoveryLoop = object : Runnable {
        override fun run() {
            if (!discovering) return
            try {
                val ch = channel()
                logPeers(ch)
                manager?.discoverPeers(ch, listener("sender discoverPeers"))
                manager?.discoverServices(ch, listener("discoverServices"))
            } catch (e: Exception) {
                Log.w(TAG, "discovery failed", e)
            }
            handler.postDelayed(this, DISCOVERY_INTERVAL_MS)
        }
    }

    fun startDiscovery(callback: Callback) = guarded(callback) {
        val ch = channel()
        manager!!.setDnsSdResponseListeners(
            ch,
            { instanceName, registrationType, device ->
                Log.d(TAG, "service: $instanceName $registrationType from ${device.deviceAddress}")
            },
            { fullDomainName, record, device ->
                Log.d(TAG, "txt record: $fullDomainName from ${device.deviceAddress}")
                if (fullDomainName.lowercase().contains(SERVICE_TYPE)) {
                    record[TXT_FREQUENCY]?.toIntOrNull()?.let {
                        peerFrequencies[device.deviceAddress] = it
                    }
                    emit(
                        mapOf(
                            "type" to "wifiDirectPeer",
                            "txt" to HashMap(record),
                            "deviceAddress" to device.deviceAddress,
                        )
                    )
                }
            },
        )
        manager.clearServiceRequests(ch, listener(
            "clearServiceRequests",
            onSuccess = { addServiceRequest(ch, callback) },
            onFailure = { addServiceRequest(ch, callback) },
        ))
    }

    private fun addServiceRequest(ch: WifiP2pManager.Channel, callback: Callback) {
        try {
            manager!!.addServiceRequest(
                ch,
                WifiP2pDnsSdServiceRequest.newInstance(),
                listener(
                    "addServiceRequest",
                    onSuccess = {
                        discovering = true
                        handler.removeCallbacks(discoveryLoop)
                        handler.post(discoveryLoop)
                        callback.success(null)
                    },
                    onFailure = { callback.error("DISCOVERY_FAILED", reasonName(it)) },
                ),
            )
        } catch (e: SecurityException) {
            callback.error("PERMISSION", e.message)
        }
    }

    fun stopDiscovery() {
        if (!isSupported) return
        discovering = false
        handler.removeCallbacks(discoveryLoop)
        try {
            val ch = channel()
            manager?.clearServiceRequests(ch, listener("clearServiceRequests"))
            manager?.stopPeerDiscovery(ch, listener("sender stopPeerDiscovery"))
        } catch (e: Exception) {
            Log.w(TAG, "stopDiscovery failed", e)
        }
    }

    /** Joins the receiver's group; reports the group owner's IP address. */
    @RequiresApi(Build.VERSION_CODES.Q)
    fun connect(
        networkName: String,
        passphrase: String,
        deviceAddress: String?,
        callback: Callback,
    ) = guarded(callback) {
        finishConnect { it.error("CANCELLED", "Replaced by a new connection") }
        stopDiscovery()
        val frequency = deviceAddress?.let { peerFrequencies[it] }
        val builder = WifiP2pConfig.Builder()
            .setNetworkName(networkName)
            .setPassphrase(passphrase)
        if (frequency != null) builder.setGroupOperatingFrequency(frequency)
        val config = builder.build()
        val ch = channel()
        pendingConnect = callback
        connectNetworkName = networkName
        connectDeadline = System.currentTimeMillis() + CONNECT_TIMEOUT_MS
        removeGroup {
            try {
                Log.d(TAG, "connect to $networkName address=$deviceAddress freq=$frequency")
                manager!!.connect(ch, config, listener(
                    "connect",
                    onSuccess = { handler.postDelayed(pollConnection, CONNECT_POLL_MS) },
                    onFailure = { reason ->
                        finishConnect { it.error("CONNECT_FAILED", reasonName(reason)) }
                    },
                ))
            } catch (e: SecurityException) {
                finishConnect { it.error("PERMISSION", e.message) }
            }
        }
    }

    private val pollConnection = object : Runnable {
        override fun run() {
            if (pendingConnect == null) return
            if (System.currentTimeMillis() > connectDeadline) {
                try {
                    manager?.cancelConnect(channel(), listener("cancelConnect"))
                } catch (_: Exception) {
                }
                finishConnect { it.error("TIMEOUT", "Wi-Fi Direct connection timed out") }
                return
            }
            try {
                val ch = channel()
                manager!!.requestConnectionInfo(ch) { info ->
                    val owner = info?.groupOwnerAddress
                    Log.d(TAG, "connection: formed=${info?.groupFormed} " +
                        "owner=${info?.isGroupOwner} address=$owner")
                    if (info == null || !info.groupFormed || info.isGroupOwner || owner == null) {
                        handler.postDelayed(this, CONNECT_POLL_MS)
                        return@requestConnectionInfo
                    }
                    manager.requestGroupInfo(ch) { group ->
                        if (group != null && group.networkName == connectNetworkName) {
                            finishConnect { it.success(owner.hostAddress) }
                        } else {
                            handler.postDelayed(this, CONNECT_POLL_MS)
                        }
                    }
                }
            } catch (e: SecurityException) {
                finishConnect { it.error("PERMISSION", e.message) }
            }
        }
    }

    private fun finishConnect(report: (Callback) -> Unit) {
        handler.removeCallbacks(pollConnection)
        val callback = pendingConnect ?: return
        pendingConnect = null
        connectNetworkName = null
        report(callback)
    }

    fun disconnect() {
        if (!isSupported) return
        finishConnect { it.error("CANCELLED", "Disconnected") }
        try {
            val ch = channel()
            manager?.cancelConnect(ch, listener("cancelConnect"))
            removeGroup {}
        } catch (e: Exception) {
            Log.w(TAG, "disconnect failed", e)
        }
    }

    fun dispose() {
        stopDiscovery()
        if (receiverActive) stopReceiver()
        disconnect()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            channel?.close()
        }
        channel = null
    }
}
