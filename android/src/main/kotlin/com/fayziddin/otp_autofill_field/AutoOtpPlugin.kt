package com.fayziddin.otp_autofill_field

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import com.google.android.gms.auth.api.identity.GetPhoneNumberHintIntentRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry

/**
 * Native side of `auto_otp`.
 *
 * Implements the Android SMS Retriever API directly (no `sms_autofill`):
 * control over a [MethodChannel], incoming SMS / timeout pushed over an
 * [EventChannel]. The broadcast receiver is registered only while listening
 * and always unregistered in [stopListening]/[onDetachedFromEngine], so it
 * cannot leak.
 */
class AutoOtpPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    ActivityAware,
    PluginRegistry.ActivityResultListener {

    private lateinit var context: Context
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel

    private var events: EventChannel.EventSink? = null
    private var receiver: BroadcastReceiver? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    private var activity: Activity? = null
    private var pendingHintResult: Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL)
        methodChannel.setMethodCallHandler(this)
        eventChannel = EventChannel(binding.binaryMessenger, EVENT_CHANNEL)
        eventChannel.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        unregisterReceiver()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }

    // --- MethodChannel -----------------------------------------------------

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getAppSignature" ->
                result.success(AppSignatureHelper(context).getAppSignatures().firstOrNull())
            "startListening" -> startListening(result)
            "stopListening" -> {
                unregisterReceiver()
                result.success(null)
            }
            "requestPhoneHint" -> requestPhoneHint(result)
            else -> result.notImplemented()
        }
    }

    private fun startListening(result: Result) {
        registerReceiver()
        SmsRetriever.getClient(context).startSmsRetriever()
            .addOnSuccessListener { result.success(null) }
            .addOnFailureListener {
                unregisterReceiver()
                result.error("sms_retriever_start_failed", it.message, null)
            }
    }

    private fun registerReceiver() {
        if (receiver != null) return
        val r = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                if (intent.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
                val extras = intent.extras ?: return
                val status = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    extras.getParcelable(SmsRetriever.EXTRA_STATUS, Status::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    extras.getParcelable(SmsRetriever.EXTRA_STATUS) as? Status
                }
                when (status?.statusCode) {
                    CommonStatusCodes.SUCCESS -> {
                        val message = extras.getString(SmsRetriever.EXTRA_SMS_MESSAGE)
                        if (message != null) {
                            sendEvent(mapOf("type" to "sms", "message" to message))
                        }
                    }
                    CommonStatusCodes.TIMEOUT ->
                        sendEvent(mapOf("type" to "timeout"))
                }
            }
        }
        receiver = r
        val filter = IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION)
        ContextCompat.registerReceiver(
            context,
            r,
            filter,
            SmsRetriever.SEND_PERMISSION,
            null,
            ContextCompat.RECEIVER_EXPORTED,
        )
    }

    private fun unregisterReceiver() {
        receiver?.let {
            try {
                context.unregisterReceiver(it)
            } catch (_: IllegalArgumentException) {
                // Already unregistered (e.g. by the OS). Desired state holds.
            }
        }
        receiver = null
    }

    private fun sendEvent(payload: Map<String, Any?>) {
        mainHandler.post { events?.success(payload) }
    }

    // --- Phone-number hint -------------------------------------------------

    private fun requestPhoneHint(result: Result) {
        val act = activity
        if (act == null) {
            result.error("no_activity", "Activity unavailable for phone hint", null)
            return
        }
        if (pendingHintResult != null) {
            result.error("hint_in_progress", "A phone hint is already in progress", null)
            return
        }
        pendingHintResult = result
        val request = GetPhoneNumberHintIntentRequest.builder().build()
        Identity.getSignInClient(act)
            .getPhoneNumberHintIntent(request)
            .addOnSuccessListener { pendingIntent ->
                try {
                    act.startIntentSenderForResult(
                        pendingIntent.intentSender, HINT_REQUEST, null, 0, 0, 0,
                    )
                } catch (e: Exception) {
                    pendingHintResult = null
                    result.error("hint_launch_failed", e.message, null)
                }
            }
            .addOnFailureListener {
                pendingHintResult = null
                result.error("hint_unavailable", it.message, null)
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != HINT_REQUEST) return false
        val result = pendingHintResult
        pendingHintResult = null
        if (result == null) return true
        try {
            val act = activity
            val phone = if (act != null && data != null) {
                Identity.getSignInClient(act).getPhoneNumberFromIntent(data)
            } else {
                null
            }
            result.success(phone)
        } catch (_: Exception) {
            result.success(null)
        }
        return true
    }

    // --- EventChannel ------------------------------------------------------

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
        events = sink
    }

    override fun onCancel(arguments: Any?) {
        events = null
    }

    // --- ActivityAware -----------------------------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addActivityResultListener(this)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    companion object {
        private const val METHOD_CHANNEL = "otp_autofill_field/methods"
        private const val EVENT_CHANNEL = "otp_autofill_field/events"
        private const val HINT_REQUEST = 0x0A07
    }
}
