package com.example.local_drop

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.FileOutputStream
import java.io.IOException
import java.security.SecureRandom
import java.util.concurrent.Executors

class ShareIntentBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "localdrop/share")
    private val events = EventChannel(messenger, "localdrop/share_events")
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()
    private val inboxRoot = File(activity.filesDir, "share_inbox")
    private val rng = SecureRandom()

    @Volatile
    private var eventSink: EventChannel.EventSink? = null
    private var pendingSelection: Map<String, Any?>? = null
    private var interruptedImportNotice = false
    private var closed = false

    init {
        cleanInterruptedTempFiles()
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeInitialSelection" -> {
                    val value = pendingSelection
                    pendingSelection = null
                    result.success(value)
                }
                "takeInterruptedNotice" -> {
                    val value = interruptedImportNotice
                    interruptedImportNotice = false
                    result.success(value)
                }
                else -> result.notImplemented()
            }
        }
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                eventSink = sink
                val pending = pendingSelection
                if (pending != null && sink != null) {
                    pendingSelection = null
                    sink.success(pending)
                }
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
        handleIntent(activity.intent, clearAfter = true)
    }

    fun onNewIntent(intent: Intent) {
        handleIntent(intent, clearAfter = true)
    }

    private fun cleanInterruptedTempFiles() {
        if (!inboxRoot.exists()) return
        inboxRoot.walkBottomUp().forEach { file ->
            if (file.isFile && file.name.endsWith(".tmp")) {
                interruptedImportNotice = true
                file.delete()
            }
        }
    }

    private fun randomHex(byteCount: Int): String {
        val bytes = ByteArray(byteCount)
        rng.nextBytes(bytes)
        return bytes.joinToString("") { "%02x".format(it) }
    }

    private fun handleIntent(intent: Intent?, clearAfter: Boolean) {
        if (intent == null || closed) return
        val action = intent.action ?: return
        if (action != Intent.ACTION_SEND && action != Intent.ACTION_SEND_MULTIPLE) return

        val uris = linkedSetOf<Uri>()
        if (action == Intent.ACTION_SEND) {
            extractSingleUri(intent)?.let { uris.add(it) }
        } else {
            extractMultipleUris(intent).forEach { uris.add(it) }
        }
        extractClipDataUris(intent).forEach { uris.add(it) }
        if (clearAfter) {
            activity.setIntent(Intent(Intent.ACTION_MAIN))
        }
        if (uris.isEmpty()) return

        val importId = randomHex(16)
        val rawList = uris.toList()
        val overflowCount = if (rawList.size > 100) rawList.size - 100 else 0
        val capped = rawList.take(100)

        executor.execute {
            if (closed) return@execute
            val items = mutableListOf<Map<String, Any?>>()
            val importDir = File(inboxRoot, importId).apply { mkdirs() }
            for (index in capped.indices) {
                val uri = capped[index]
                items.add(stageUri(uri, importId, index, importDir))
            }
            val payload = mapOf<String, Any?>(
                "importId" to importId,
                "origin" to "androidShare",
                "overflowCount" to overflowCount,
                "items" to items,
            )
            mainHandler.post {
                if (closed) return@post
                val sink = eventSink
                if (sink != null) {
                    sink.success(payload)
                } else {
                    pendingSelection = payload
                }
            }
        }
    }

    private fun extractSingleUri(intent: Intent): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
    }

    private fun extractMultipleUris(intent: Intent): List<Uri> {
        val list = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
        }
        return list ?: emptyList()
    }

    private fun extractClipDataUris(intent: Intent): List<Uri> {
        val clip = intent.clipData ?: return emptyList()
        val result = mutableListOf<Uri>()
        for (i in 0 until clip.itemCount) {
            clip.getItemAt(i).uri?.let { result.add(it) }
        }
        return result
    }

    private fun stageUri(
        uri: Uri,
        importId: String,
        index: Int,
        importDir: File,
    ): Map<String, Any?> {
        val itemId = "${importId}_$index"
        if (uri.scheme != "content") {
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to "elemento_$index",
                "valid" to false,
                "errorCode" to "provider_unavailable",
            )
        }

        val resolver = activity.contentResolver
        var displayName = "archivo_${index + 1}"
        var declaredSize: Long? = null
        try {
            resolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val nameIdx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (nameIdx >= 0) {
                        val raw = cursor.getString(nameIdx)
                        if (!raw.isNullOrBlank()) displayName = sanitizeName(raw)
                    }
                    val sizeIdx = cursor.getColumnIndex(OpenableColumns.SIZE)
                    if (sizeIdx >= 0 && !cursor.isNull(sizeIdx)) {
                        val value = cursor.getLong(sizeIdx)
                        if (value >= 0L) declaredSize = value
                    }
                }
            }
        } catch (_: SecurityException) {
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "valid" to false,
                "errorCode" to "provider_unavailable",
            )
        } catch (_: Exception) {
            // Some providers omit metadata columns; keep streaming via openInputStream.
        }

        val maxV2Bytes = 10L * 1024L * 1024L * 1024L
        if (declaredSize != null && declaredSize!! > maxV2Bytes) {
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "size" to declaredSize,
                "valid" to false,
                "errorCode" to "too_large",
            )
        }

        val tmpFile = File(importDir, "${index}_staged.tmp")
        val finalFile = File(importDir, "${index}_staged.bin")
        var totalBytes = 0L
        try {
            val stream = resolver.openInputStream(uri)
                ?: return mapOf(
                    "id" to itemId,
                    "reference" to uri.toString(),
                    "name" to displayName,
                    "valid" to false,
                    "errorCode" to "provider_unavailable",
                )
            stream.use { input ->
                FileOutputStream(tmpFile).use { output ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        totalBytes += read
                        if (totalBytes > maxV2Bytes) {
                            throw IllegalArgumentException("too_large")
                        }
                        output.write(buffer, 0, read)
                    }
                    output.fd.sync()
                }
            }
            if (!tmpFile.renameTo(finalFile)) {
                throw IOException("rename_failed")
            }
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "size" to totalBytes,
                "stagedPath" to finalFile.absolutePath,
                "valid" to true,
            )
        } catch (_: IllegalArgumentException) {
            tmpFile.delete()
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "valid" to false,
                "errorCode" to "too_large",
            )
        } catch (_: SecurityException) {
            tmpFile.delete()
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "valid" to false,
                "errorCode" to "provider_unavailable",
            )
        } catch (_: FileNotFoundException) {
            tmpFile.delete()
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "valid" to false,
                "errorCode" to "provider_unavailable",
            )
        } catch (error: IOException) {
            tmpFile.delete()
            val msg = error.message?.lowercase() ?: ""
            val code = if (msg.contains("enospc") || msg.contains("no space")) {
                "insufficient_storage"
            } else {
                "provider_unavailable"
            }
            return mapOf(
                "id" to itemId,
                "reference" to uri.toString(),
                "name" to displayName,
                "valid" to false,
                "errorCode" to code,
            )
        }
    }

    private fun sanitizeName(raw: String): String {
        val cleaned = raw.replace(Regex("[\\\\/:*?\"<>|\\x00-\\x1f\\x7f]"), "_").trim().trimEnd('.')
        return if (cleaned.isEmpty()) "archivo" else cleaned.take(200)
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        events.setStreamHandler(null)
        executor.shutdownNow()
    }
}
