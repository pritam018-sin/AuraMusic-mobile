package com.aurastudio.auramusic

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.widget.RemoteViews

class AuraMusicWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_PLAY_PAUSE = "com.aurastudio.auramusic.ACTION_PLAY_PAUSE"
        const val ACTION_NEXT = "com.aurastudio.auramusic.ACTION_NEXT"
        const val ACTION_PREV = "com.aurastudio.auramusic.ACTION_PREV"

        var lastTitle: String? = null
        var lastArtist: String? = null
        var lastIsPlaying: Boolean = false
        var lastArtwork: Bitmap? = null

        fun updateWidgetState(
            context: Context,
            title: String?,
            artist: String?,
            isPlaying: Boolean,
            artwork: Bitmap?
        ) {
            if (title != null) lastTitle = title
            if (artist != null) lastArtist = artist
            lastIsPlaying = isPlaying
            if (artwork != null) lastArtwork = artwork

            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, AuraMusicWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
            if (appWidgetIds != null && appWidgetIds.isNotEmpty()) {
                for (appWidgetId in appWidgetIds) {
                    val views = buildRemoteViews(context, lastTitle, lastArtist, lastIsPlaying, lastArtwork)
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                }
            }
        }

        fun buildRemoteViews(
            context: Context,
            title: String?,
            artist: String?,
            isPlaying: Boolean,
            artwork: Bitmap?
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_aura_music)

            views.setTextViewText(R.id.widget_title, title ?: "AuraMusic")
            views.setTextViewText(R.id.widget_artist, artist ?: "Lossless Audio Engine")

            val playIcon = if (isPlaying) R.drawable.ic_widget_pause else R.drawable.ic_widget_play
            views.setImageViewResource(R.id.widget_btn_play, playIcon)

            if (artwork != null) {
                try {
                    val rounded = getRoundedCornerBitmap(artwork)
                    views.setImageViewBitmap(R.id.widget_artwork, rounded)
                } catch (_: Exception) {
                    views.setImageViewBitmap(R.id.widget_artwork, artwork)
                }
            } else {
                views.setImageViewResource(R.id.widget_artwork, R.mipmap.ic_launcher)
            }

            // Launch Activity when tapping artwork or metadata container
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: Intent(context, MainActivity::class.java)
            launchIntent.flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK
            val launchPendingIntent = PendingIntent.getActivity(
                context, 0, launchIntent,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            )
            views.setOnClickPendingIntent(R.id.widget_artwork, launchPendingIntent)
            views.setOnClickPendingIntent(R.id.widget_info_container, launchPendingIntent)

            // Play/Pause button action
            val playPauseIntent = Intent(context, AuraMusicWidgetProvider::class.java).apply {
                action = ACTION_PLAY_PAUSE
            }
            val playPausePending = PendingIntent.getBroadcast(
                context, 101, playPauseIntent,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE else PendingIntent.FLAG_UPDATE_CURRENT
            )
            views.setOnClickPendingIntent(R.id.widget_btn_play, playPausePending)

            // Next button action
            val nextIntent = Intent(context, AuraMusicWidgetProvider::class.java).apply {
                action = ACTION_NEXT
            }
            val nextPending = PendingIntent.getBroadcast(
                context, 102, nextIntent,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE else PendingIntent.FLAG_UPDATE_CURRENT
            )
            views.setOnClickPendingIntent(R.id.widget_btn_next, nextPending)

            // Previous button action
            val prevIntent = Intent(context, AuraMusicWidgetProvider::class.java).apply {
                action = ACTION_PREV
            }
            val prevPending = PendingIntent.getBroadcast(
                context, 103, prevIntent,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE else PendingIntent.FLAG_UPDATE_CURRENT
            )
            views.setOnClickPendingIntent(R.id.widget_btn_prev, prevPending)

            return views
        }

        private fun getRoundedCornerBitmap(src: Bitmap): Bitmap {
            val size = Math.min(src.width, src.height)
            val x = (src.width - size) / 2
            val y = (src.height - size) / 2
            val square = if (src.width != src.height) {
                Bitmap.createBitmap(src, x, y, size, size)
            } else {
                src
            }

            val output = Bitmap.createBitmap(square.width, square.height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(output)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            val rect = Rect(0, 0, square.width, square.height)
            val rectF = RectF(rect)
            val cornerRadius = square.width * 0.18f

            canvas.drawARGB(0, 0, 0, 0)
            canvas.drawRoundRect(rectF, cornerRadius, cornerRadius, paint)
            paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
            canvas.drawBitmap(square, rect, rect, paint)
            return output
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            val views = buildRemoteViews(context, lastTitle, lastArtist, lastIsPlaying, lastArtwork)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_PLAY_PAUSE -> {
                MainActivity.sendMediaAction("play_pause")
            }
            ACTION_NEXT -> {
                MainActivity.sendMediaAction("next")
            }
            ACTION_PREV -> {
                MainActivity.sendMediaAction("prev")
            }
        }
    }
}
