package net.icodet.owner

import android.content.Context
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.telecom.Call
import android.telecom.CallScreeningService
import android.telephony.PhoneStateListener
import android.telephony.TelephonyManager
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The call bridge: the system binds this service before a call rings and hands
 * it the caller's number, for incoming and outgoing calls alike.
 *
 * Android 10 removed the number from the call-state broadcast for ordinary
 * apps, so this is the supported path. It needs the user to grant
 * `ROLE_CALL_SCREENING` in system settings; only one app on the device can hold
 * that role. Every call is logged and allowed through: the owner app reports,
 * it never blocks a call.
 *
 * The role gives the number and the moment the call starts, not when it is
 * answered or how long it lasted. Those come from the call state, which needs
 * READ_PHONE_STATE; without it the row is still sent, just without `answered`
 * and `duration` (the server leaves unsent fields alone).
 */
class CallBridgeService : CallScreeningService() {
    override fun onScreenCall(details: Call.Details) {
        val number = details.handle?.schemeSpecificPart.orEmpty()
        if (number.isEmpty()) {
            respondToCall(details, CallResponse.Builder().build())
            return
        }
        val incoming = details.callDirection == Call.Details.DIRECTION_INCOMING
        val startedAt = if (details.creationTimeMillis > 0) {
            details.creationTimeMillis
        } else {
            System.currentTimeMillis()
        }
        val callId = "c-$startedAt-${number.filter { it.isDigit() }.takeLast(4)}"
        // The service can be bound twice for the same call; the queue must never
        // hold two creates for one call_id, because the server would treat the
        // second as an update of the same row.
        if (CallQueue.contains(applicationContext, callId)) {
            respondToCall(details, CallResponse.Builder().build())
            return
        }
        CallQueue.append(
            context = applicationContext,
            row = JSONObject()
                .put("kind", "create")
                .put("call_id", callId)
                .put("number", number)
                .put("direction", if (incoming) "in" else "out")
                .put("started_at", CallQueue.iso(startedAt))
                .put("started_at_ms", startedAt)
        )
        CallTracker.note(callId, startedAt, incoming)
        respondToCall(details, CallResponse.Builder().build())
    }
}

/**
 * Answered and duration, from the call state.
 *
 * Without READ_PHONE_STATE this listener never fires; the bridge then sends the
 * call without those two fields rather than guessing them.
 */
object CallTracker {
    private var callId: String? = null
    private var startedAt = 0L
    private var connectedAt = 0L
    private var answered = false
    private var listener: PhoneStateListener? = null
    private var watcher: AudioModeWatcher? = null

    fun note(id: String, at: Long, incoming: Boolean) {
        callId = id
        startedAt = at
        connectedAt = 0L
        answered = false
    }

    /**
     * Picks the signal the phone allows.
     *
     * The call state is the most accurate, but it needs READ_PHONE_STATE, which
     * Google Play treats as a sensitive permission. The audio mode needs no
     * permission at all and is used whenever the call state is not available:
     * MODE_RINGTONE while it rings, MODE_IN_CALL or MODE_IN_COMMUNICATION once
     * the call is connected, MODE_NORMAL when it is over.
     */
    fun start(context: Context) {
        val app = context.applicationContext
        val telephony = app.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        val canReadState = try {
            app.checkSelfPermission(android.Manifest.permission.READ_PHONE_STATE) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED
        } catch (_: Exception) {
            false
        }
        if (canReadState && telephony != null) {
            startCallState(app, telephony)
            return
        }
        startAudioMode(app)
    }

    private fun startCallState(context: Context, manager: TelephonyManager) {
        if (listener != null) return
        val created = object : PhoneStateListener() {
            override fun onCallStateChanged(state: Int, phoneNumber: String?) {
                when (state) {
                    TelephonyManager.CALL_STATE_OFFHOOK -> {
                        if (connectedAt == 0L) connectedAt = System.currentTimeMillis()
                        answered = true
                    }
                    TelephonyManager.CALL_STATE_IDLE -> finish(context)
                }
            }
        }
        try {
            manager.listen(created, PhoneStateListener.LISTEN_CALL_STATE)
            listener = created
        } catch (_: SecurityException) {
            startAudioMode(context)
        }
    }

    private fun startAudioMode(context: Context) {
        if (watcher == null) watcher = AudioModeWatcher(context) { finish(context) }
        watcher?.start()
    }

    /** Writes the closing row: same call_id, answered, duration, ended_at. */
    private fun finish(context: Context) {
        val id = callId ?: return
        val now = System.currentTimeMillis()
        val duration = if (connectedAt > 0) (now - connectedAt) / 1000 else 0
        CallQueue.append(
            context = context,
            row = JSONObject()
                .put("kind", "update")
                .put("call_id", id)
                .put("answered", answered)
                .put("duration", duration.coerceIn(0, 86400))
                .put("ended_at", CallQueue.iso(now))
        )
        callId = null
        connectedAt = 0L
        answered = false
        watcher?.stop()
    }

    /** Called by the watcher the first time the audio leaves the call modes. */
    fun onAudioConnected() {
        if (connectedAt == 0L) connectedAt = System.currentTimeMillis()
        answered = true
    }
}

/**
 * The permission-free signal: the audio mode the system puts the device in for
 * a phone call. It is polled only while a screened call is open, so another
 * app's VoIP call cannot be mistaken for this one.
 */
class AudioModeWatcher(
    private val context: Context,
    private val onEnded: () -> Unit
) {
    private val handler = Handler(Looper.getMainLooper())
    private var running = false
    private var inCall = false
    private var ticks = 0

    private val tick = object : Runnable {
        override fun run() {
            if (!running) return
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            val mode = audio?.mode ?: AudioManager.MODE_INVALID
            val nowInCall = mode == AudioManager.MODE_IN_CALL ||
                mode == AudioManager.MODE_IN_COMMUNICATION
            if (nowInCall && !inCall) {
                inCall = true
                CallTracker.onAudioConnected()
            }
            if (!nowInCall && inCall) {
                stop()
                onEnded()
                return
            }
            ticks++
            // A call that never connects (missed, rejected) also has to close.
            if (ticks > MISSED_TICKS && !inCall) {
                stop()
                onEnded()
                return
            }
            handler.postDelayed(this, INTERVAL_MS)
        }
    }

    fun start() {
        if (running) return
        running = true
        inCall = false
        ticks = 0
        handler.postDelayed(tick, INTERVAL_MS)
    }

    fun stop() {
        running = false
        handler.removeCallbacks(tick)
    }

    private companion object {
        const val INTERVAL_MS = 500L
        const val MISSED_TICKS = 240 // two minutes of ringing is a missed call
    }
}

/** The bridge's local queue and the role state the app reads. */
object CallQueue {
    private const val FILE = "call_bridge_queue.jsonl"
    private const val MAX_ROWS = 2000

    private fun file(context: Context) = File(context.filesDir, FILE)

    @Synchronized
    fun append(context: Context, row: JSONObject) {
        val target = file(context)
        target.appendText(row.toString() + "\n")
        trim(target)
    }

    @Synchronized
    fun read(context: Context): List<String> {
        val target = file(context)
        if (!target.exists()) return emptyList()
        return target.readLines().filter { it.isNotBlank() }
    }

    /** Rows already sent are dropped; a failed post keeps them for the next try. */
    @Synchronized
    fun drop(context: Context, count: Int) {
        val target = file(context)
        if (!target.exists()) return
        val remaining = target.readLines().filter { it.isNotBlank() }.drop(count)
        target.writeText(
            remaining.joinToString(separator = "\n", postfix = if (remaining.isEmpty()) "" else "\n")
        )
    }

    @Synchronized
    fun clear(context: Context) {
        val target = file(context)
        if (target.exists()) target.delete()
    }

    fun count(context: Context): Int = read(context).size

    /** True when the queue already holds a row for this call. */
    fun contains(context: Context, callId: String): Boolean =
        read(context).any { it.contains("\"call_id\":\"$callId\"") }

    private fun trim(target: File) {
        val lines = target.readLines()
        if (lines.size <= MAX_ROWS) return
        target.writeText(lines.takeLast(MAX_ROWS).joinToString(separator = "\n", postfix = "\n"))
    }

    fun iso(at: Long): String =
        SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).format(Date(at))
}
