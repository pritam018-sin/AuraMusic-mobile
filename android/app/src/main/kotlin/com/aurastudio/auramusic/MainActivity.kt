package com.aurastudio.auramusic

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.net.URL
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    companion object {
        var instance: MainActivity? = null
        var appContext: Context? = null

        fun sendMediaAction(action: String) {
            val act = instance
            if (act != null) {
                act.runOnUiThread {
                    when (action) {
                        "play_pause" -> act.mediaMethodChannel?.invokeMethod("onTogglePlayPause", null)
                        "next" -> act.mediaMethodChannel?.invokeMethod("onNext", null)
                        "prev" -> act.mediaMethodChannel?.invokeMethod("onPrevious", null)
                    }
                }
            } else {
                val ctx = appContext
                if (ctx != null) {
                    val launchIntent = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
                    launchIntent?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    ctx.startActivity(launchIntent)
                }
            }
        }
    }

    private val CHANNEL_MEDIA = "com.aurastudio.auramusic/media_controls"
    private val CHANNEL_DOWNLOAD = "com.aurastudio.auramusic/download_notification"

    private val NOTIF_CHANNEL_PLAYBACK = "auramusic_playback"
    private val NOTIF_CHANNEL_DOWNLOAD = "auramusic_downloads"

    private val PLAYBACK_NOTIF_ID = 1001
    private val DOWNLOAD_NOTIF_ID = 2001

    private var mediaSession: MediaSession? = null
    private var mediaMethodChannel: MethodChannel? = null
    private var cachedArtwork: Bitmap? = null
    private var currentImageUrl: String? = null

    private var currentTitle: String = "AuraMusic"
    private var currentArtist: String = ""
    private var currentIsPlaying: Boolean = false

    private var noisyReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        instance = this
        appContext = applicationContext

        createNotificationChannels()
        initMediaSession()
        registerNoisyReceiver()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 101)
            }
        }

        // 1. Media Controls MethodChannel
        mediaMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_MEDIA).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateMetadata" -> {
                        val title = call.argument<String>("title") ?: "AuraMusic"
                        val artist = call.argument<String>("artist") ?: ""
                        val album = call.argument<String>("album") ?: ""
                        val durationMs = (call.argument<Int>("durationMs") ?: 0).toLong()
                        val imageUrl = call.argument<String>("imageUrl")

                        updateMediaMetadata(title, artist, album, durationMs, imageUrl)
                        result.success(true)
                    }
                    "updatePlaybackState" -> {
                        val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                        val positionMs = (call.argument<Int>("positionMs") ?: 0).toLong()
                        val durationMs = (call.argument<Int>("durationMs") ?: 0).toLong()

                        updatePlaybackState(isPlaying, positionMs, durationMs)
                        result.success(true)
                    }
                    "stopNotification" -> {
                        clearMediaNotification()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // 2. Download Notifications MethodChannel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_DOWNLOAD).setMethodCallHandler { call, result ->
            when (call.method) {
                "showProgress" -> {
                    val id = call.argument<Int>("id") ?: DOWNLOAD_NOTIF_ID
                    val title = call.argument<String>("title") ?: "Downloading Track"
                    val progress = call.argument<Int>("progress") ?: 0
                    showDownloadProgress(id, title, progress)
                    result.success(true)
                }
                "showComplete" -> {
                    val id = call.argument<Int>("id") ?: DOWNLOAD_NOTIF_ID
                    val title = call.argument<String>("title") ?: "Track"
                    val message = call.argument<String>("message") ?: "Download Complete"
                    showDownloadComplete(id, title, message)
                    result.success(true)
                }
                "saveToPublicMusic" -> {
                    val title = call.argument<String>("title") ?: "Track"
                    val artist = call.argument<String>("artist") ?: "AuraMusic"
                    val album = call.argument<String>("album") ?: "AuraMusic"
                    val sourcePath = call.argument<String>("sourcePath") ?: ""
                    val artSourcePath = call.argument<String>("artSourcePath")
                    val resultUri = saveToPublicMusic(title, artist, album, sourcePath, artSourcePath)
                    result.success(resultUri)
                }
                "cancel" -> {
                    val id = call.argument<Int>("id") ?: DOWNLOAD_NOTIF_ID
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancel(id)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val playbackChannel = NotificationChannel(
                NOTIF_CHANNEL_PLAYBACK,
                "AuraMusic Playback",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows now playing music notification with lockscreen controls"
                setShowBadge(false)
            }

            val downloadChannel = NotificationChannel(
                NOTIF_CHANNEL_DOWNLOAD,
                "AuraMusic Downloads",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows real-time download progress bar"
                setShowBadge(true)
            }

            nm.createNotificationChannel(playbackChannel)
            nm.createNotificationChannel(downloadChannel)
        }
    }

    private fun initMediaSession() {
        mediaSession = MediaSession(this, "AuraMusicSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    mediaMethodChannel?.invokeMethod("onPlay", null)
                }

                override fun onPause() {
                    mediaMethodChannel?.invokeMethod("onPause", null)
                }

                override fun onSkipToNext() {
                    mediaMethodChannel?.invokeMethod("onNext", null)
                }

                override fun onSkipToPrevious() {
                    mediaMethodChannel?.invokeMethod("onPrevious", null)
                }

                override fun onSeekTo(pos: Long) {
                    mediaMethodChannel?.invokeMethod("onSeek", pos)
                }
            })
            isActive = true
        }
    }

    private fun registerNoisyReceiver() {
        if (noisyReceiver == null) {
            noisyReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                        runOnUiThread {
                            mediaMethodChannel?.invokeMethod("onPause", null)
                        }
                    }
                }
            }
            val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
            registerReceiver(noisyReceiver, filter)
        }
    }

    private fun unregisterNoisyReceiver() {
        noisyReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {}
            noisyReceiver = null
        }
    }

    private fun updateMediaMetadata(title: String, artist: String, album: String, durationMs: Long, imageUrl: String?) {
        currentTitle = title
        currentArtist = artist

        val metaBuilder = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
            .putString(MediaMetadata.METADATA_KEY_ALBUM, album)
            .putLong(MediaMetadata.METADATA_KEY_DURATION, durationMs)

        if (imageUrl != null && imageUrl != currentImageUrl) {
            currentImageUrl = imageUrl
            thread {
                try {
                    val bmp = if (imageUrl.startsWith("http://") || imageUrl.startsWith("https://")) {
                        val url = URL(imageUrl)
                        BitmapFactory.decodeStream(url.openConnection().getInputStream())
                    } else {
                        val cleanPath = if (imageUrl.startsWith("file://")) imageUrl.substring(7) else imageUrl
                        BitmapFactory.decodeFile(cleanPath)
                    }
                    if (bmp != null) {
                        cachedArtwork = bmp
                        metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, bmp)
                        metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ART, bmp)
                        mediaSession?.setMetadata(metaBuilder.build())
                        runOnUiThread {
                            AuraMusicWidgetProvider.updateWidgetState(this@MainActivity, currentTitle, currentArtist, currentIsPlaying, cachedArtwork)
                        }
                    }
                } catch (_: Exception) {}
            }
        } else if (cachedArtwork != null) {
            metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, cachedArtwork)
            metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ART, cachedArtwork)
        }

        mediaSession?.setMetadata(metaBuilder.build())
        AuraMusicWidgetProvider.updateWidgetState(this, currentTitle, currentArtist, currentIsPlaying, cachedArtwork)
    }

    private fun updatePlaybackState(isPlaying: Boolean, positionMs: Long, durationMs: Long) {
        currentIsPlaying = isPlaying
        AuraMusicWidgetProvider.updateWidgetState(this, currentTitle, currentArtist, currentIsPlaying, cachedArtwork)

        val state = if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED
        val actions = PlaybackState.ACTION_PLAY or
                PlaybackState.ACTION_PAUSE or
                PlaybackState.ACTION_PLAY_PAUSE or
                PlaybackState.ACTION_SKIP_TO_NEXT or
                PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                PlaybackState.ACTION_SEEK_TO

        val pbState = PlaybackState.Builder()
            .setActions(actions)
            .setState(state, positionMs, 1.0f)
            .build()

        mediaSession?.setPlaybackState(pbState)

        // Show/Update Media Notification
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, launchIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        )

        val metadata = mediaSession?.controller?.metadata
        val title = metadata?.getString(MediaMetadata.METADATA_KEY_TITLE) ?: "AuraMusic"
        val artist = metadata?.getString(MediaMetadata.METADATA_KEY_ARTIST) ?: "Lossless Audio"

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIF_CHANNEL_PLAYBACK)
        } else {
            Notification.Builder(this)
        }

        builder.setStyle(Notification.MediaStyle().setMediaSession(mediaSession?.sessionToken))
            .setContentTitle(title)
            .setContentText(artist)
            .setSubText("AuraMusic")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(pendingIntent)
            .setOngoing(isPlaying)

        if (cachedArtwork != null) {
            builder.setLargeIcon(cachedArtwork)
        } else {
            builder.setLargeIcon(getAppLogo())
        }

        val notification = builder.build()
        if (isPlaying) {
            AuraPlaybackService.startService(this)
            val service = AuraPlaybackService.instance
            if (service != null) {
                service.startPlaybackForeground(notification)
            } else {
                nm.notify(PLAYBACK_NOTIF_ID, notification)
            }
        } else {
            AuraPlaybackService.instance?.stopPlaybackForeground()
            nm.notify(PLAYBACK_NOTIF_ID, notification)
        }
    }

    private var appLogoBitmap: Bitmap? = null

    private fun getAppLogo(): Bitmap {
        if (appLogoBitmap == null) {
            try {
                appLogoBitmap = BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)
            } catch (_: Exception) {}
        }
        return appLogoBitmap ?: Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888)
    }

    private fun clearMediaNotification() {
        AuraPlaybackService.stopService(this)
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(PLAYBACK_NOTIF_ID)
    }

    private fun showDownloadProgress(id: Int, title: String, progress: Int) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, id, launchIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIF_CHANNEL_DOWNLOAD)
        } else {
            Notification.Builder(this)
        }

        builder.setContentTitle(title)
            .setContentText("Downloading • $progress%")
            .setSubText("AuraMusic")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(getAppLogo())
            .setProgress(100, progress, false)
            .setContentIntent(pendingIntent)
            .setOngoing(progress < 100)
            .setOnlyAlertOnce(true)

        nm.notify(id, builder.build())
    }

    private fun showDownloadComplete(id: Int, title: String, message: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, id, launchIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIF_CHANNEL_DOWNLOAD)
        } else {
            Notification.Builder(this)
        }

        builder.setContentTitle(title)
            .setContentText(message)
            .setSubText("AuraMusic")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(getAppLogo())
            .setProgress(0, 0, false)
            .setContentIntent(pendingIntent)
            .setOngoing(false)
            .setAutoCancel(true)

        nm.notify(id, builder.build())
    }

    private fun saveToPublicMusic(
        title: String,
        artist: String,
        album: String,
        sourceFilePath: String,
        artSourcePath: String? = null
    ): String? {
        val cleanTitle = title.replace(Regex("[\\\\/:*?\"<>|]"), "_").trim()
        val cleanArtist = artist.replace(Regex("[\\\\/:*?\"<>|]"), "_").trim()
        val ext = if (sourceFilePath.endsWith(".m4a", ignoreCase = true)) "m4a" else "mp3"
        val mimeType = if (ext == "m4a") "audio/mp4" else "audio/mpeg"
        val displayName = if (cleanArtist.isNotEmpty()) "$cleanArtist - $cleanTitle.$ext" else "$cleanTitle.$ext"

        val resolver = contentResolver
        val contentValues = android.content.ContentValues().apply {
            put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(android.provider.MediaStore.MediaColumns.MIME_TYPE, mimeType)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, "Music/AuraMusic")
                put(android.provider.MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }

        val uri = resolver.insert(android.provider.MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, contentValues)
            ?: return null

        try {
            val sourceFile = java.io.File(sourceFilePath)
            resolver.openOutputStream(uri)?.use { outStream ->
                sourceFile.inputStream().use { inStream ->
                    inStream.copyTo(outStream)
                }
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                contentValues.clear()
                contentValues.put(android.provider.MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(uri, contentValues, null, null)
            }

            // Also copy companion artwork image if available
            if (artSourcePath != null) {
                try {
                    val artFile = java.io.File(artSourcePath)
                    if (artFile.exists() && artFile.length() > 0) {
                        val artDisplayName = if (cleanArtist.isNotEmpty()) "$cleanArtist - $cleanTitle.jpg" else "$cleanTitle.jpg"
                        val artValues = android.content.ContentValues().apply {
                            put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, artDisplayName)
                            put(android.provider.MediaStore.MediaColumns.MIME_TYPE, "image/jpeg")
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, "Music/AuraMusic")
                                put(android.provider.MediaStore.MediaColumns.IS_PENDING, 1)
                            }
                        }
                        val artUri = resolver.insert(android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI, artValues)
                        if (artUri != null) {
                            resolver.openOutputStream(artUri)?.use { outStream ->
                                artFile.inputStream().use { inStream ->
                                    inStream.copyTo(outStream)
                                }
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                artValues.clear()
                                artValues.put(android.provider.MediaStore.MediaColumns.IS_PENDING, 0)
                                resolver.update(artUri, artValues, null, null)
                            }
                        }
                    }
                } catch (_: Exception) {}
            }

            val publicPath = "/storage/emulated/0/Music/AuraMusic/$displayName"
            android.media.MediaScannerConnection.scanFile(
                this,
                arrayOf(publicPath),
                arrayOf(mimeType),
                null
            )

            return publicPath
        } catch (e: Exception) {
            try {
                resolver.delete(uri, null, null)
            } catch (_: Exception) {}
            return null
        }
    }

    override fun onDestroy() {
        if (instance == this) instance = null
        unregisterNoisyReceiver()
        if (!currentIsPlaying) {
            mediaSession?.release()
            clearMediaNotification()
            AuraPlaybackService.stopService(this)
        }
        super.onDestroy()
    }
}
