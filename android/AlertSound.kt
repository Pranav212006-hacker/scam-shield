// Plays the scam alarm sound (res/raw/scam_alert.ogg) ourselves.
// Respects the phone: silent if the phone is on silent/vibrate or Do Not Disturb.
// With "Keep ringing until I check", repeats a few times while the alert is still unread.
package com.pranavshimpi.scam_shield

import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper

object AlertSound {
    private const val MAX_REPEATS = 6       // about 25 seconds in total
    private const val GAP_MS = 1500L
    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var playing = 0                 // notification id being rung for

    /** Whether the phone currently allows notification sounds. */
    fun soundAllowed(ctx: Context): Boolean {
        val audio = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return false
        if (Build.VERSION.SDK_INT >= 23) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.currentInterruptionFilter > NotificationManager.INTERRUPTION_FILTER_ALL) return false
        }
        return true
    }

    fun play(ctx: Context, notificationId: Int, repeat: Boolean) {
        val app = ctx.applicationContext
        if (!soundAllowed(app)) return
        stop()
        playing = notificationId
        ring(app, notificationId, if (repeat) MAX_REPEATS else 1)
    }

    private fun ring(ctx: Context, id: Int, timesLeft: Int) {
        if (timesLeft <= 0 || playing != id) return
        @Suppress("DiscouragedApi")
        val raw = ctx.resources.getIdentifier("scam_alert", "raw", ctx.packageName)
        if (raw == 0) return
        try {
            val afd = ctx.resources.openRawResourceFd(raw) ?: return
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()
            mp.setOnCompletionListener {
                it.release()
                if (player === it) player = null
                handler.postDelayed({
                    // Keep ringing only while the alert is still unread and sound still allowed.
                    if (playing == id && Alerts.isShowing(ctx, id) && soundAllowed(ctx)) ring(ctx, id, timesLeft - 1)
                }, GAP_MS)
            }
            mp.setOnErrorListener { p, _, _ -> p.release(); if (player === p) player = null; true }
            mp.prepare()
            mp.start()
            player = mp
        } catch (_: Throwable) {
            stop()
        }
    }

    fun stop() {
        playing = 0
        handler.removeCallbacksAndMessages(null)
        try {
            player?.stop()
        } catch (_: Throwable) {
        }
        try {
            player?.release()
        } catch (_: Throwable) {
        }
        player = null
    }
}
