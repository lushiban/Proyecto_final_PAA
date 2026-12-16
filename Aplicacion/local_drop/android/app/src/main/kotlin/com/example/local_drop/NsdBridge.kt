package com.example.local_drop

import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.RequiresApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address
import java.util.ArrayDeque

/** NSD never connects or handles certificates/tokens. All callbacks enter main. */
class NsdBridge(private val activity: FlutterActivity, messenger: BinaryMessenger) {
    companion object {
        const val PERMISSION_REQUEST = 4545
        private const val TAG = "LocalDropNsd"
        private const val LAN_PERMISSION = "android.permission.ACCESS_LOCAL_NETWORK"
        private const val SERVICE = "_localdrop._tcp."
        private const val RESOLVE_TIMEOUT_MS = 10_000L
        private const val NETWORK_DEBOUNCE_MS = 500L
    }

    private val main = Handler(Looper.getMainLooper())
    private val nsd = activity.getSystemService(Context.NSD_SERVICE) as NsdManager
    private val connectivity = activity.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val channel = MethodChannel(messenger, "localdrop/discovery")
    private val events = EventChannel(messenger, "localdrop/discovery_events")
    private var sink: EventChannel.EventSink? = null
    private var permissionReply: MethodChannel.Result? = null
    private var listener: NsdManager.DiscoveryListener? = null
    private var generation = 0
    private var resolutionToken = 0
    private var resolving = false
    private var resolvingName: String? = null
    private var activeResolver: NsdManager.ResolveListener? = null
    // Stored as Any to keep class verification safe on Android 10-13 (API 29-33).
    private var activeInfoCallback: Any? = null
    private var resolutionTimeout: Runnable? = null
    private var wanted = false
    private var closed = false
    private var activeNetwork: Network? = connectivity.activeNetwork
    private var initializedNetwork = false
    private val queue = ArrayDeque<NsdServiceInfo>()
    private val known = mutableMapOf<String, String>()
    private val queued = mutableSetOf<String>()

    private val restart = Runnable {
        if (!closed && wanted) {
            Log.d(TAG, "op=network_restart gen=$generation")
            stopDiscovery()
            emit(mapOf("type" to "reset"))
            begin()
        }
    }

    private fun scheduleRestart() {
        main.removeCallbacks(restart)
        main.postDelayed(restart, NETWORK_DEBOUNCE_MS)
    }

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            main.post {
                if (closed) return@post
                if (!initializedNetwork && network == activeNetwork) {
                    initializedNetwork = true
                    Log.d(TAG, "op=network_initial_ignored")
                    return@post
                }
                initializedNetwork = true
                if (activeNetwork != network) {
                    activeNetwork = network
                    Log.d(TAG, "op=network_available_changed")
                    scheduleRestart()
                }
            }
        }

        override fun onLost(network: Network) {
            main.post {
                if (closed) return@post
                initializedNetwork = true
                if (activeNetwork == network) {
                    activeNetwork = null
                    Log.d(TAG, "op=network_lost")
                    scheduleRestart()
                }
            }
        }
    }

    init {
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, eventSink: EventChannel.EventSink) { sink = eventSink }
            override fun onCancel(arguments: Any?) { sink = null }
        })
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "permission" -> permission(result)
                "start" -> {
                    wanted = true
                    if (granted()) {
                        stopDiscovery()
                        begin()
                        result.success(null)
                    } else {
                        emit(mapOf("type" to "error", "code" to "permission"))
                        result.error("permission", "Local network permission required", null)
                    }
                }
                "stop" -> {
                    wanted = false
                    stopDiscovery()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        try {
            connectivity.registerDefaultNetworkCallback(networkCallback)
        } catch (e: RuntimeException) {
            Log.w(TAG, "op=register_network_cb_failed")
        }
    }

    private fun granted(): Boolean = Build.VERSION.SDK_INT < 37 || activity.applicationInfo.targetSdkVersion < 37 ||
        activity.checkSelfPermission(LAN_PERMISSION) == PackageManager.PERMISSION_GRANTED

    private fun permission(result: MethodChannel.Result) {
        if (granted()) { result.success(mapOf("granted" to true)); return }
        if (permissionReply != null) { result.error("busy", "Permission request already active", null); return }
        permissionReply = result
        activity.requestPermissions(arrayOf(LAN_PERMISSION), PERMISSION_REQUEST)
    }

    fun permissionResult(requestCode: Int) {
        if (requestCode != PERMISSION_REQUEST) return
        permissionReply?.success(mapOf("granted" to granted()))
        permissionReply = null
        resume()
    }

    fun resume() {
        if (closed || !wanted) return
        if (!granted()) {
            stopDiscovery()
            emit(mapOf("type" to "error", "code" to "permission"))
        } else if (listener == null) {
            begin()
        }
    }

    private fun emit(value: Map<String, Any?>) { if (!closed) sink?.success(value) }

    private fun isValidLanIpv4(address: Inet4Address): Boolean {
        if (address.isLoopbackAddress || address.isLinkLocalAddress ||
            address.isMulticastAddress || address.isAnyLocalAddress) {
            return false
        }
        val firstOctet = address.address.firstOrNull()?.toInt()?.and(0xFF) ?: return false
        return firstOctet in 1..223
    }

    private fun begin() {
        if (closed || !wanted || !granted() || listener != null) return
        val epoch = ++generation
        Log.d(TAG, "op=discovery_begin gen=$epoch sdk=${Build.VERSION.SDK_INT}")
        val discovery = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(type: String) {
                Log.d(TAG, "op=discovery_started gen=$epoch")
            }
            override fun onDiscoveryStopped(type: String) {}
            override fun onStartDiscoveryFailed(type: String, error: Int) {
                main.post {
                    Log.w(TAG, "op=discovery_start_failed gen=$epoch code=$error")
                    if (epoch == generation) {
                        stopDiscovery()
                        emit(mapOf("type" to "error", "code" to "unavailable"))
                    }
                }
            }
            override fun onStopDiscoveryFailed(type: String, error: Int) {}
            override fun onServiceFound(info: NsdServiceInfo) {
                main.post {
                    if (epoch != generation || info.serviceType.trim('.') != SERVICE.trim('.') ||
                        info.serviceName.length > 255 || known.size + queue.size >= 100 || !queued.add(info.serviceName)) {
                        return@post
                    }
                    Log.d(TAG, "op=service_found gen=$epoch queue=${queue.size + 1}")
                    queue.add(info)
                    resolveNext(epoch)
                }
            }
            override fun onServiceLost(info: NsdServiceInfo) {
                main.post {
                    if (epoch != generation) return@post
                    queued.remove(info.serviceName)
                    queue.removeAll { it.serviceName == info.serviceName }
                    known.remove(info.serviceName)?.let { emit(mapOf("type" to "lost", "id" to it)) }
                    if (resolving && resolvingName == info.serviceName) {
                        cancelActiveResolution()
                        resolveNext(epoch)
                    }
                }
            }
        }
        listener = discovery
        try {
            nsd.discoverServices(SERVICE, NsdManager.PROTOCOL_DNS_SD, discovery)
        } catch (_: RuntimeException) {
            listener = null
            emit(mapOf("type" to "error", "code" to if (granted()) "unavailable" else "permission"))
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun unregisterInfoCallbackApi34(callback: Any) {
        try {
            nsd.unregisterServiceInfoCallback(callback as NsdManager.ServiceInfoCallback)
        } catch (_: RuntimeException) {}
    }

    private fun cancelActiveResolution() {
        resolutionToken++
        resolving = false
        resolvingName = null
        resolutionTimeout?.let { main.removeCallbacks(it) }
        resolutionTimeout = null
        val activeLegacy = activeResolver
        activeResolver = null
        val activeModern = activeInfoCallback
        activeInfoCallback = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            if (activeModern != null) unregisterInfoCallbackApi34(activeModern)
            if (activeLegacy != null) {
                try { nsd.stopServiceResolution(activeLegacy) } catch (_: RuntimeException) {}
            }
        }
    }

    private fun handleResolved(serviceName: String, address: Inet4Address, port: Int, attrs: Map<String, ByteArray?>): Boolean {
        val totalAttrBytes = attrs.values.sumOf { it?.size ?: 0 }
        if (!isValidLanIpv4(address) || port !in 1..65535 || totalAttrBytes > 1024) {
            Log.w(TAG, "op=resolve_rejected_envelope port=$port attrBytes=$totalAttrBytes")
            queued.remove(serviceName)
            return false
        }
        fun text(key: String) = attrs[key]?.toString(Charsets.UTF_8)
        val id = text("id")
        val name = text("name") ?: serviceName
        val caps = text("caps") ?: ""
        if (text("v") == "2" && id != null && id.matches(Regex("[0-9a-f]{32}")) &&
            name.length in 1..128 && name.none { it.code < 32 || it.code == 127 } &&
            caps.length <= 256 && known.size < 100) {
            known[serviceName] = id
            Log.d(TAG, "op=resolved_ipv4 port=$port")
            emit(mapOf(
                "type" to "found",
                "id" to id,
                "name" to name,
                "ip" to address.hostAddress,
                "port" to port,
                "version" to 2,
                "caps" to caps,
            ))
            return true
        }
        Log.w(TAG, "op=resolve_rejected_txt version=${text("v") ?: "null"}")
        queued.remove(serviceName)
        return false
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun startResolutionApi34(epoch: Int, token: Int, service: NsdServiceInfo) {
        val callback = object : NsdManager.ServiceInfoCallback {
            override fun onServiceInfoCallbackRegistrationFailed(errorCode: Int) {
                if (token != resolutionToken || closed) return
                Log.w(TAG, "op=info_cb_reg_failed gen=$epoch code=$errorCode")
                cancelActiveResolution()
                if (epoch == generation) {
                    queued.remove(service.serviceName)
                    resolveNext(epoch)
                }
            }

            override fun onServiceUpdated(info: NsdServiceInfo) {
                if (token != resolutionToken || closed) return
                if (epoch != generation) {
                    cancelActiveResolution()
                    resolveNext(generation)
                    return
                }
                val address = info.hostAddresses
                    .filterIsInstance<Inet4Address>()
                    .firstOrNull { isValidLanIpv4(it) }
                if (address == null) {
                    // Dual-stack hosts (e.g. Windows publishing AAAA + A) may deliver
                    // IPv6 records before IPv4; keep listening until IPv4 arrives or timeout.
                    Log.d(TAG, "op=service_updated_wait_ipv4 addrCount=${info.hostAddresses.size} port=${info.port}")
                    return
                }
                cancelActiveResolution()
                if (queued.contains(service.serviceName)) {
                    handleResolved(service.serviceName, address, info.port, info.attributes)
                }
                resolveNext(epoch)
            }

            override fun onServiceLost() {
                if (token != resolutionToken || closed) return
                Log.d(TAG, "op=info_cb_service_lost gen=$epoch")
                cancelActiveResolution()
                if (epoch == generation) {
                    queued.remove(service.serviceName)
                    resolveNext(epoch)
                }
            }

            override fun onServiceInfoCallbackUnregistered() {}
        }
        activeInfoCallback = callback
        try {
            nsd.registerServiceInfoCallback(service, activity.mainExecutor, callback)
        } catch (_: RuntimeException) {
            if (token == resolutionToken) {
                cancelActiveResolution()
                queued.remove(service.serviceName)
                resolveNext(epoch)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun startResolutionLegacy(epoch: Int, token: Int, service: NsdServiceInfo) {
        val resolver = object : NsdManager.ResolveListener {
            override fun onResolveFailed(info: NsdServiceInfo, error: Int) {
                main.post {
                    if (token != resolutionToken || closed) return@post
                    Log.w(TAG, "op=resolve_failed gen=$epoch code=$error")
                    cancelActiveResolution()
                    if (epoch == generation) {
                        queued.remove(service.serviceName)
                        resolveNext(epoch)
                    } else {
                        resolveNext(generation)
                    }
                }
            }

            override fun onServiceResolved(info: NsdServiceInfo) {
                main.post {
                    if (token != resolutionToken || closed) return@post
                    cancelActiveResolution()
                    if (epoch != generation) {
                        resolveNext(generation)
                        return@post
                    }
                    if (queued.contains(service.serviceName)) {
                        val host = info.host
                        val address = (host as? Inet4Address)?.takeIf { isValidLanIpv4(it) }
                        if (address == null) {
                            Log.w(TAG, "op=resolve_no_ipv4 hostType=${host?.javaClass?.simpleName ?: "null"} port=${info.port}")
                            queued.remove(service.serviceName)
                        } else {
                            handleResolved(service.serviceName, address, info.port, info.attributes)
                        }
                    }
                    resolveNext(epoch)
                }
            }
        }
        activeResolver = resolver
        try {
            nsd.resolveService(service, resolver)
        } catch (_: RuntimeException) {
            if (token == resolutionToken) {
                cancelActiveResolution()
                queued.remove(service.serviceName)
                resolveNext(epoch)
            }
        }
    }

    private fun resolveNext(epoch: Int) {
        // Sequential resolution stays within Android 10's concurrency ceiling
        // and prevents flooding NsdService across all supported SDKs.
        if (resolving || queue.isEmpty() || epoch != generation || closed) return
        val service = queue.removeFirst()
        val token = ++resolutionToken
        resolving = true
        resolvingName = service.serviceName
        val timeout = Runnable {
            if (token != resolutionToken || closed) return@Runnable
            Log.w(TAG, "op=resolve_timeout gen=$epoch")
            cancelActiveResolution()
            if (epoch == generation) {
                queued.remove(service.serviceName)
                if (known.isEmpty() && queue.isEmpty()) {
                    emit(mapOf("type" to "error", "code" to "unavailable"))
                }
                resolveNext(epoch)
            }
        }
        resolutionTimeout = timeout
        main.postDelayed(timeout, RESOLVE_TIMEOUT_MS)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startResolutionApi34(epoch, token, service)
        } else {
            startResolutionLegacy(epoch, token, service)
        }
    }

    private fun stopDiscovery() {
        generation++
        main.removeCallbacks(restart)
        cancelActiveResolution()
        listener?.let { try { nsd.stopServiceDiscovery(it) } catch (_: RuntimeException) {} }
        listener = null
        queue.clear()
        known.clear()
        queued.clear()
    }

    fun close() {
        closed = true
        wanted = false
        stopDiscovery()
        try { connectivity.unregisterNetworkCallback(networkCallback) } catch (_: RuntimeException) {}
        permissionReply?.error("closed", "Activity closed", null)
        permissionReply = null
        channel.setMethodCallHandler(null)
        events.setStreamHandler(null)
        sink = null
    }
}
