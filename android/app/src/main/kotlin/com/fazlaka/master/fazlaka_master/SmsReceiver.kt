package com.fazlaka.master.fazlaka_master

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.provider.Telephony
import android.util.Log

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        try {
            val prefs: SharedPreferences =
                context.getSharedPreferences("fazlaka", Context.MODE_PRIVATE)
            val enabled = prefs.getBoolean("sms_auto_sync", false)
            if (!enabled) return

            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            if (messages == null || messages.isEmpty()) return

            val pending = prefs.getStringSet("pending_sms", mutableSetOf())
                ?.toMutableSet() ?: mutableSetOf()

            for (msg in messages) {
                val body = msg.messageBody ?: continue
                val sender = msg.originatingAddress ?: ""
                Log.d("FazlakaSms", "Received from $sender")
                pending.add("$sender|$body|${System.currentTimeMillis()}")

                // حد أقصى 50 رسالة عشان مفيش memory leak
                if (pending.size > 50) {
                    val sorted = pending.toList().sortedBy {
                        it.substringAfterLast("|").toLongOrNull() ?: 0L
                    }
                    pending.clear()
                    pending.addAll(sorted.takeLast(50))
                }
            }

            prefs.edit().putStringSet("pending_sms", pending).apply()
        } catch (e: Exception) {
            Log.e("FazlakaSms", "Error processing SMS: ${e.message}")
        }
    }
}
