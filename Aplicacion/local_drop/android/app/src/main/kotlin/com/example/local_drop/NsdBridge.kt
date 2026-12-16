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
        private const val LAN_PERMISSION = "android.permission.ACCESS_LOCAL_NETWORK"
        private const val SERVICE = "_localdrop._tcp."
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
    private var resolutionTimeout: Runnable? = null
    private var wanted = false
    private var closed = false
    private val queue = ArrayDeque<NsdServiceInfo>()
    private val known = mutableMapOf<String, String>()
    private val queued = mutableSetOf<String>()
    private val restart = Runnable {
        if (!closed && wanted) { stopDiscovery(); emit(mapOf("type" to "reset")); begin() }
    }
    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = changedNetwork()
        override fun onLost(network: Network) = changedNetwork()
        private fun changedNetwork() { main.post { main.removeCallbacks(restart); main.postDelayed(restart, 500) } }
    }
    init {
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, eventSink: EventChannel.EventSink) { sink = eventSink }
            override fun onCancel(arguments: Any?) { sink = null }
        })
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "permission" -> permission(result)
                "start" -> { wanted = true; if (granted()) { stopDiscovery(); begin(); result.success(null) }
                    else { emit(mapOf("type" to "error", "code" to "permission")); result.error("permission", "Local network permission required", null) } }
                "stop" -> { wanted = false; stopDiscovery(); result.success(null) }
                else -> result.notImplemented()
            }
        }
        connectivity.registerDefaultNetworkCallback(networkCallback)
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
        permissionReply?.success(mapOf("granted" to granted())); permissionReply = null
        resume()
    }
    fun resume() {
        if (closed || !wanted) return
        if (!granted()) { stopDiscovery(); emit(mapOf("type" to "error", "code" to "permission")) }
        else if (listener == null) begin()
    }
    private fun emit(value: Map<String, Any?>) { if (!closed) sink?.success(value) }
    private fun begin() {
        if (closed || !wanted || !granted() || listener != null) return
        val epoch = ++generation
        val discovery = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(type: String) {}
            override fun onDiscoveryStopped(type: String) {}
            override fun onStartDiscoveryFailed(type: String, error: Int) { main.post {
                if (epoch == generation) { stopDiscovery(); emit(mapOf("type" to "error", "code" to "unavailable")) }
            } }
            override fun onStopDiscoveryFailed(type: String, error: Int) {}
            override fun onServiceFound(info: NsdServiceInfo) { main.post {
                if (epoch != generation || info.serviceType.trim('.') != SERVICE.trim('.') ||
                    info.serviceName.length > 255 || known.size + queue.size >= 100 || !queued.add(info.serviceName)) return@post
                queue.add(info); resolveNext(epoch)
            } }
            override fun onServiceLost(info: NsdServiceInfo) { main.post {
                if (epoch != generation) return@post
                queued.remove(info.serviceName); queue.removeAll { it.serviceName == info.serviceName }
                known.remove(info.serviceName)?.let { emit(mapOf("type" to "lost", "id" to it)) }
                if (resolving && resolvingName == info.serviceName) {
                    cancelActiveResolution()
                    resolveNext(epoch)
                }
            } }
        }
        listener = discovery
        try { nsd.discoverServices(SERVICE, NsdManager.PROTOCOL_DNS_SD, discovery) }
        catch (_: RuntimeException) { listener = null; emit(mapOf("type" to "error", "code" to if (granted()) "unavailable" else "permission")) }
    }
    private fun cancelActiveResolution() {
        resolutionToken++
        resolving = false
        resolvingName = null
        resolutionTimeout?.let { main.removeCallbacks(it) }
        resolutionTimeout = null
        val active = activeResolver
        activeResolver = null
        if (Build.VERSION.SDK_INT >= 34 && active != null) {
            try { nsd.stopServiceResolution(active) } catch (_: RuntimeException) {}
        }
    }
    @Suppress("DEPRECATION")
    private fun resolveNext(epoch: Int) {
        // Android 10's resolver can reject concurrent resolutions. One worker is
        // within the four-resolution ceiling and works across the supported SDKs.
        if (resolving || queue.isEmpty() || epoch != generation || closed) return
        val service = queue.removeFirst()
        val token = ++resolutionToken
        resolving = true
        resolvingName = service.serviceName
        val timeout = Runnable {
            if (token != resolutionToken) return@Runnable
            cancelActiveResolution()
            if (epoch == generation) {
                queued.remove(service.serviceName)
                if (known.isEmpty() && queue.isEmpty()) {
                    emit(mapOf("type" to "error", "code" to "unavailable"))
                }
                resolveNext(epoch)
            }
        }
        resolutionTimeout = timeout; main.postDelayed(timeout, 10000)
        val resolver = object : NsdManager.ResolveListener {
            override fun onResolveFailed(info: NsdServiceInfo, error: Int) { main.post {
                if (token != resolutionToken) return@post
                main.removeCallbacks(timeout); resolutionTimeout = null
                resolving = false; resolvingName = null; activeResolver = null
                if (epoch == generation) queued.remove(service.serviceName)
                resolveNext(generation)
            } }
            override fun onServiceResolved(info: NsdServiceInfo) { main.post {
                if (token != resolutionToken) return@post
                main.removeCallbacks(timeout); resolutionTimeout = null
                resolving = false; resolvingName = null; activeResolver = null
                if (epoch != generation) { resolveNext(generation); return@post }
                if (queued.contains(service.serviceName)) {
                    val address = if (Build.VERSION.SDK_INT >= 34) info.hostAddresses.filterIsInstance<Inet4Address>().firstOrNull()
                        else info.host as? Inet4Address
                    val attrs = info.attributes
                    if (address != null && !address.isLoopbackAddress && !address.isLinkLocalAddress && !address.isMulticastAddress &&
                        info.port in 1..65535 && attrs.values.sumOf { it.size } <= 1024) {
                        fun text(key: String) = attrs[key]?.toString(Charsets.UTF_8)
                        val id = text("id"); val name = text("name") ?: info.serviceName
                        val caps = text("caps") ?: ""
                        if (text("v") == "2" && id != null && id.matches(Regex("[0-9a-f]{32}")) &&
                            name.length in 1..128 && name.none { it.code < 32 || it.code == 127 } && caps.length <= 256 && known.size < 100) {
                            known[service.serviceName] = id
                            emit(mapOf("type" to "found", "id" to id, "name" to name, "ip" to address.hostAddress,
                                "port" to info.port, "version" to 2, "caps" to caps))
                        }
                    }
                }
                resolveNext(epoch)
            } }
        }
        activeResolver = resolver
        try { nsd.resolveService(service, resolver) }
        catch (_: RuntimeException) {
            if (token == resolutionToken) {
                cancelActiveResolution()
                queued.remove(service.serviceName)
                resolveNext(epoch)
            }
        }
    }
    private fun stopDiscovery() {
        generation++; main.removeCallbacks(restart)
        cancelActiveResolution()
        listener?.let { try { nsd.stopServiceDiscovery(it) } catch (_: RuntimeException) {} }
        listener = null; queue.clear(); known.clear(); queued.clear()
    }
    fun close() {
        closed = true; wanted = false; stopDiscovery()
        try { connectivity.unregisterNetworkCallback(networkCallback) } catch (_: RuntimeException) {}
        permissionReply?.error("closed", "Activity closed", null); permissionReply = null
        channel.setMethodCallHandler(null); events.setStreamHandler(null); sink = null
    }
}
