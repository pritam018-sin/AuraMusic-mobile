package com.aurastudio.auramusic

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

class AuraPlaybackService : Service() {

    companion object {
        @Volatile
        var instance: AuraPlaybackService? = null
        const val PLAYBACK_NOTIF_ID = 1001
        const val NOTIF_CHANNEL_PLAYBACK = "auramusic_playback"

        @Volatile
        var latestNotification: Notification? = null

        fun startService(context: Context, notification: Notification? = null) {
            try {
                if (notification != null) {
                    latestNotification = notification
                }
                val intent = Intent(context, AuraPlaybackService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                instance?.let { s ->
                    if (notification != null) {
                        s.startPlaybackForeground(notification)
                    }
                }
            } catch (_: Exception) {}
        }

        fun stopService(context: Context) {
            try {
                latestNotification = null
                instance?.releaseLocks()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    instance?.stopForeground(STOP_FOREGROUND_REMOVE)
                } else {
                    @Suppress("DEPRECATION")
                    instance?.stopForeground(true)
                }
                val intent = Intent(context, AuraPlaybackService::class.java)
                context.stopService(intent)
            } catch (_: Exception) {}
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        acquireLocks()
        // CRITICAL FOR ANDROID 8 - 14:
        // Service.startForeground() MUST be called immediately in onCreate/onStartCommand
        // to prevent ForegroundServiceDidNotStartInTimeException!
        ensureForegroundImmediately()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        instance = this
        acquireLocks()
        ensureForegroundImmediately()
        return START_STICKY
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(NOTIF_CHANNEL_PLAYBACK) == null) {
                val channel = NotificationChannel(
                    NOTIF_CHANNEL_PLAYBACK,
                    "AuraMusic Playback",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Shows now playing music notification with lockscreen controls"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun createFallbackNotification(): Notification {
        ensureNotificationChannel()
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, launchIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIF_CHANNEL_PLAYBACK)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("AuraMusic")
            .setContentText("Lossless Audio Engine Active")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun ensureForegroundImmediately() {
        val notif = latestNotification ?: createFallbackNotification()
        startPlaybackForeground(notif)
    }

    fun startPlaybackForeground(notification: Notification) {
        latestNotification = notification
        try {
            acquireLocks()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(PLAYBACK_NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            } else {
                startForeground(PLAYBACK_NOTIF_ID, notification)
            }
        } catch (e: Exception) {
            try {
                startForeground(PLAYBACK_NOTIF_ID, notification)
            } catch (_: Exception) {}
        }
    }

    fun updateForegroundNotification(notification: Notification) {
        latestNotification = notification
        startPlaybackForeground(notification)
    }

    fun stopPlaybackForeground() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_DETACH)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(false)
            }
        } catch (_: Exception) {}
    }

    private fun acquireLocks() {
        try {
            if (wakeLock == null) {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "AuraMusic:PlaybackWakeLock").apply {
                    setReferenceCounted(false)
                }
            }
            if (wakeLock?.isHeld != true) {
                wakeLock?.acquire(24 * 60 * 60 * 1000L) // 24 hours max
            }

            if (wifiLock == null) {
                val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
                wifiLock = wm.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "AuraMusic:PlaybackWifiLock").apply {
                    setReferenceCounted(false)
                }
            }
            if (wifiLock?.isHeld != true) {
                wifiLock?.acquire()
            }
        } catch (_: Exception) {}
    }

    fun releaseLocks() {
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
            if (wifiLock?.isHeld == true) wifiLock?.release()
        } catch (_: Exception) {}
    }

    override fun onDestroy() {
        releaseLocks()
        if (instance == this) instance = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
