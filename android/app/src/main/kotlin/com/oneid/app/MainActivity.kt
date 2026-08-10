package com.oneid.app

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.pm.PackageManager
import android.content.pm.ApplicationInfo
import java.io.File
import java.security.MessageDigest

class MainActivity: FlutterFragmentActivity() {
    private val CHANNEL = "com.oneid.app/security"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isRooted" -> {
                    result.success(isRooted())
                }
                "verifySignature" -> {
                    val expectedSha256 = call.argument<String>("expectedSha256")
                    if (expectedSha256 == null) {
                        result.error("INVALID_ARGUMENT", "Expected SHA-256 signature is missing", null)
                    } else {
                        result.success(verifySignature(expectedSha256))
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun isRooted(): Boolean {
        val buildTags = android.os.Build.TAGS
        if (buildTags != null && buildTags.contains("test-keys")) {
            return true
        }
        try {
            val file = File("/system/app/Superuser.apk")
            if (file.exists()) return true
        } catch (e: Exception) {}

        val paths = arrayOf(
            "/sbin/su", "/system/bin/su", "/system/xbin/su",
            "/data/local/xbin/su", "/data/local/bin/su",
            "/system/sd/xbin/su", "/system/bin/failsafe/su",
            "/data/local/su"
        )
        for (path in paths) {
            if (File(path).exists()) return true
        }
        return false
    }

    private fun verifySignature(expectedSha256: String): Boolean {
        // If debug build is running, bypass signature verification to allow local development
        val isDebuggable = (applicationContext.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (isDebuggable) {
            return true
        }

        try {
            val packageInfo = packageManager.getPackageInfo(
                packageName,
                PackageManager.GET_SIGNATURES
            )
            val signatures = packageInfo.signatures
            if (signatures != null) {
                for (signature in signatures) {
                    val md = MessageDigest.getInstance("SHA-256")
                    val publicKey = md.digest(signature.toByteArray())
                    val hexString = StringBuilder()
                    for (b in publicKey) {
                        val appendString = Integer.toHexString(0xFF and b.toInt())
                        if (appendString.length == 1) hexString.append("0")
                        hexString.append(appendString)
                    }
                    val currentSignature = hexString.toString().uppercase()
                    val cleanExpected = expectedSha256.replace(":", "").uppercase()
                    if (currentSignature == cleanExpected) {
                        return true
                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return false
    }
}
