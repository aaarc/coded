package com.example.coded

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Movie
import android.provider.Settings
import android.os.SystemClock
import android.content.Intent
import android.os.Bundle
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

class StreakWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        load(context, manager, ids)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle
    ) = load(context, manager, intArrayOf(appWidgetId))

    private fun load(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val pending = goAsync()
        render(context.applicationContext, manager, ids) { pending.finish() }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action in setOf(REPLAY, Intent.ACTION_DATE_CHANGED, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED)) {
            val manager = AppWidgetManager.getInstance(context)
            load(context, manager, manager.getAppWidgetIds(ComponentName(context, StreakWidget::class.java)))
        }
    }

    companion object {
        const val PREFS = "coded_local"
        const val LOG = "com.example.coded.LOG_SOLVE"
        private const val REPLAY = "com.example.coded.REPLAY"
        private val handler = Handler(Looper.getMainLooper())
        private var generation = 0

        private fun today(): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun publish(context: Context, title: String, subtitle: String, unit: String, milestone: Boolean?) {
            val edit = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("widget_title", title)
                .putString("widget_subtitle", subtitle)
                .putString("widget_unit", unit)
                .putString("widget_date", today())
            if (milestone != null) edit.putBoolean("widget_milestone", milestone)
            edit.apply()
            refresh(context)
        }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            render(context.applicationContext, manager, manager.getAppWidgetIds(ComponentName(context, StreakWidget::class.java)))
        }

        private fun render(context: Context, manager: AppWidgetManager, ids: IntArray, done: () -> Unit = {}) {
            if (ids.isEmpty()) { done(); return }
            val current = ++generation
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val day = today()
            val (title, subtitle) = if (day == prefs.getString("widget_date", null)) {
                prefs.getString("widget_title", "").orEmpty() to prefs.getString("widget_subtitle", "").orEmpty()
            } else {
                journalStatus(prefs.getString("journal", null), day)
            }
            val unit = prefs.getString("widget_unit", "eva") ?: "eva"
            val milestone = prefs.getBoolean("widget_milestone", false)
            val solves = prefs.getString("journal", null)?.let { runCatching { JSONObject(it).optJSONArray("solves") }.getOrNull() }
            val unlocked = solves != null && (0 until solves.length()).any { solves.optJSONObject(it)?.optString("unit", "eva") == unit }
            val motion = unlocked && Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) > 0f
            val still = if (!unlocked) R.drawable.beacon_eva else when (unit) {
                "gypsy" -> R.drawable.portrait_gypsy
                "sazabi" -> R.drawable.portrait_sazabi
                else -> R.drawable.portrait_eva
            }
            val clip = when (unit) {
                "gypsy" -> if (milestone) R.raw.reveal_gypsy_milestone else R.raw.reveal_gypsy
                "sazabi" -> if (milestone) R.raw.reveal_sazabi_milestone else R.raw.reveal_sazabi
                else -> if (milestone) R.raw.reveal_eva_milestone else R.raw.reveal_eva
            }
            val art = if (motion && Build.VERSION.SDK_INT >= 28) {
                when (unit) {
                    "gypsy" -> if (milestone) R.drawable.reveal_gypsy_milestone else R.drawable.reveal_gypsy
                    "sazabi" -> if (milestone) R.drawable.reveal_sazabi_milestone else R.drawable.reveal_sazabi
                    else -> if (milestone) R.drawable.reveal_eva_milestone else R.drawable.reveal_eva
                }
            } else still
            if (motion) {
                val seen = prefs.getStringSet("widget_seen", emptySet()).orEmpty()
                if (unit !in seen) prefs.edit().putStringSet("widget_seen", seen + unit).apply()
            }
            val log = Intent(context, MainActivity::class.java).apply {
                action = LOG
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val tap = PendingIntent.getActivity(context, 1, log, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val replay = PendingIntent.getBroadcast(context, 2, Intent(context, StreakWidget::class.java).setAction(REPLAY),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            fun card(large: Boolean): RemoteViews {
                val layout = if (large) R.layout.streak_widget else R.layout.streak_widget_compact
                return RemoteViews(context.packageName, layout).apply {
                    setTextViewText(R.id.widget_title, title)
                    setTextViewTextSize(R.id.widget_title, TypedValue.COMPLEX_UNIT_SP, if (large) 24f else 17f)
                    setTextViewText(R.id.widget_subtitle, subtitle)
                    setViewVisibility(R.id.widget_brand, if (large) View.VISIBLE else View.GONE)
                    setImageViewResource(R.id.widget_art, art)
                    setOnClickPendingIntent(R.id.widget_badge, if (unlocked) replay else tap)
                    setContentDescription(R.id.widget_badge, if (unlocked) "Replay current reference" else "Log a solve to unlock your first robot")
                    setOnClickPendingIntent(R.id.widget_root, tap)
                    setContentDescription(R.id.widget_root, "$title. $subtitle. Tap to log a solve.")
                }
            }
            val compact = card(false)
            val large = card(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                // The launcher picks using the actual bounds, including after rotation or resize.
                val views = RemoteViews(mapOf(SizeF(120f, 48f) to compact, SizeF(160f, 140f) to large))
                manager.updateAppWidget(ids, views)
            } else {
                for (id in ids) {
                    val bounds = manager.getAppWidgetOptions(id)
                    val portrait = bounds.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) >= 140
                    val landscape = bounds.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) >= 140
                    manager.updateAppWidget(id, RemoteViews(if (landscape) large else compact, if (portrait) large else compact))
                }
            }
            if (motion && Build.VERSION.SDK_INT < 28) {
                // Older launchers cannot inflate AnimatedImageDrawable. Decode the same clip.
                @Suppress("DEPRECATION")
                val movie = context.resources.openRawResource(clip).use { Movie.decodeStream(it) }
                if (movie != null) {
                    val start = SystemClock.uptimeMillis()
                    val duration = movie.duration().coerceAtLeast(1)
                    val surface = Bitmap.createBitmap(movie.width(), movie.height(), Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(surface)
                    val playback = object : Runnable {
                        override fun run() {
                            if (current != generation) { done(); return }
                            val elapsed = (SystemClock.uptimeMillis() - start).toInt()
                            movie.setTime(elapsed.coerceAtMost(duration - 1))
                            movie.draw(canvas, 0f, 0f)
                            val update = RemoteViews(context.packageName, R.layout.streak_widget)
                            update.setImageViewBitmap(R.id.widget_art, surface)
                            manager.partiallyUpdateAppWidget(ids, update)
                            if (elapsed < duration) handler.postDelayed(this, 65L) else done()
                        }
                    }
                    playback.run()
                    return
                }
            }
            done()
        }
        // Recompute after midnight even if Flutter has not run since the last solve.
        private fun journalStatus(raw: String?, currentDate: String): Pair<String, String> {
            val empty = "0 day streak" to "Log your first solve"
            val solves = raw?.let { runCatching { JSONObject(it).optJSONArray("solves") }.getOrNull() } ?: return empty
            val calendar = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply {
                timeZone = TimeZone.getTimeZone("UTC")
                isLenient = false
            }
            fun day(date: String) = runCatching { calendar.parse(date)?.time?.div(86400000L) }.getOrNull()
            val now = day(currentDate) ?: return empty
            val counts = sortedMapOf<Long, Int>()
            for (index in 0 until solves.length()) {
                val date = day(solves.optJSONObject(index)?.optString("at")?.take(10).orEmpty()) ?: continue
                if (date <= now) counts[date] = (counts[date] ?: 0) + 1
            }
            var last: Long? = null
            var length = 0
            for ((date, count) in counts) {
                val gap = last?.let { date - it }
                if (date == now && gap == 2L && count == 1) return "$length day streak" to "1 more to keep your streak"
                length = when {
                    gap == 1L -> length + 1
                    gap == 2L && count >= 2 -> length + 2
                    else -> 1
                }
                last = date
            }
            return when (last?.let { now - it }) {
                0L -> "$length day streak" to "${counts[now]} solved today"
                1L -> "$length day streak" to "Log today's solve"
                2L -> "$length day streak" to "2 solves to keep your streak"
                null -> empty
                else -> "0 day streak" to "Start a new streak"
            }
        }
    }
}


