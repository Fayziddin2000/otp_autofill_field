package com.fayziddin.otp_autofill_field

import android.content.Context
import android.content.pm.PackageManager
import android.util.Base64
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.NoSuchAlgorithmException

/**
 * Computes the 11-character app signature the backend must append as the last
 * line of an OTP SMS so the SMS Retriever API delivers it to this app.
 *
 * Adapted from the official Google SMS Retriever sample.
 */
internal class AppSignatureHelper(private val context: Context) {

    fun getAppSignatures(): List<String> {
        val signatures = mutableListOf<String>()
        try {
            val packageName = context.packageName
            val packageManager = context.packageManager
            @Suppress("DEPRECATION")
            val signatureBytes = packageManager
                .getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
                .signatures
            if (signatureBytes != null) {
                for (signature in signatureBytes) {
                    val hash = hash(packageName, signature.toCharsString())
                    if (hash != null) signatures.add(hash)
                }
            }
        } catch (_: PackageManager.NameNotFoundException) {
            // Package always exists; nothing actionable.
        }
        return signatures
    }

    private fun hash(packageName: String, signature: String): String? {
        val appInfo = "$packageName $signature"
        return try {
            val messageDigest = MessageDigest.getInstance(HASH_TYPE)
            messageDigest.update(appInfo.toByteArray(StandardCharsets.UTF_8))
            var hashSignature = messageDigest.digest()
            hashSignature = hashSignature.copyOfRange(0, NUM_HASHED_BYTES)
            var base64Hash = Base64.encodeToString(
                hashSignature,
                Base64.NO_PADDING or Base64.NO_WRAP
            )
            base64Hash = base64Hash.substring(0, NUM_BASE64_CHAR)
            base64Hash
        } catch (_: NoSuchAlgorithmException) {
            null
        }
    }

    companion object {
        private const val HASH_TYPE = "SHA-256"
        private const val NUM_HASHED_BYTES = 9
        private const val NUM_BASE64_CHAR = 11
    }
}
