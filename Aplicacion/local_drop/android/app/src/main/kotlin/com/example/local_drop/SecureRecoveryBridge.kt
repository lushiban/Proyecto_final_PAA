package com.example.local_drop

import android.content.Context
import android.os.StatFs
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class SecureRecoveryBridge(context: Context, messenger: BinaryMessenger) {
    private val directory = context.filesDir
    private val channel = MethodChannel(messenger, "localdrop/storage")
    private val alias = "LocalDrop.Recovery.AESGCM.v2"
    init {
        channel.setMethodCallHandler { call, result ->
            try {
                if (call.method == "freeBytes") {
                    result.success(StatFs(directory.absolutePath).availableBytes)
                } else if (call.method == "seal" || call.method == "open") {
                    val id = call.argument<String>("id") ?: error("id")
                    val input = call.argument<ByteArray>("data") ?: error("data")
                    require(id.matches(Regex("[0-9a-f]{32}")))
                    val seal = call.method == "seal"
                    require(if (seal) input.size == 32 else input.size == 61)
                    val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                    if (seal && !store.containsAlias(alias)) {
                        KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
                            init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                                .setKeySize(256).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                                .setRandomizedEncryptionRequired(true).build())
                            generateKey()
                        }
                    }
                    val key = store.getKey(alias, null) as? SecretKey ?: error("key unavailable")
                    val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                    if (seal) {
                        cipher.init(Cipher.ENCRYPT_MODE, key)
                        cipher.updateAAD(id.toByteArray(Charsets.US_ASCII))
                        val encrypted = cipher.doFinal(input)
                        require(cipher.iv.size == 12)
                        result.success(byteArrayOf(2) + cipher.iv + encrypted)
                    } else {
                        require(input[0] == 2.toByte())
                        cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, input.copyOfRange(1, 13)))
                        cipher.updateAAD(id.toByteArray(Charsets.US_ASCII))
                        val plain = cipher.doFinal(input.copyOfRange(13, input.size))
                        require(plain.size == 32)
                        result.success(plain)
                    }
                } else result.notImplemented()
            } catch (_: Exception) {
                // Never return key material, credential bytes or exception text.
                result.error("secure_storage", "Protected storage is unavailable", null)
            }
        }
    }
    fun close() { channel.setMethodCallHandler(null) }
}
