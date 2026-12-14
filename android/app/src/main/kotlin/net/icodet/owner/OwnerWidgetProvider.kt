package net.icodet.owner

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import kotlin.math.roundToInt

/**
 * The tinted widget the owner picked: today's net sales, the change against
 * yesterday, the order count, a ring for today against the seven-day average
 * and a seven-day sparkline.
 *
 * Everything shown here is written by the app (in the foreground or by the
 * background refresh). A figure older than [STALE_AFTER_MINUTES] is labelled
 * with the time it was taken instead of being presented as today's.
 */
class OwnerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val options: Bundle = appWidgetManager.getAppWidgetOptions(widgetId)
            val compact = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) in 1..199
            appWidgetManager.updateAppWidget(widgetId, build(context, widgetData, compact))
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val widgetData = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val compact = newOptions.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) in 1..199
        appWidgetManager.updateAppWidget(appWidgetId, build(context, widgetData, compact))
    }

    private fun build(
        context: Context,
        widgetData: SharedPreferences,
        compact: Boolean,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.owner_widget)

        val amount = widgetData.getString("amount", null)
        val currency = widgetData.getString("currency", null).orEmpty()
        val orders = widgetData.getString("orders", null)
        val branch = widgetData.getString("branch", null)
        val updatedClock = widgetData.getString("updated", null)
        val updatedEpoch = widgetData.getLong("updated_epoch", 0L)
        val delta = widgetData.getInt("delta", 0)
        val ring = widgetData.getInt("ring", -1)
        val spark = widgetData.getString("spark", null)
            ?.split(",")
            ?.mapNotNull { it.trim().toFloatOrNull() }
            .orEmpty()

        val ageMinutes = if (updatedEpoch > 0L) {
            (System.currentTimeMillis() - updatedEpoch) / 60_000L
        } else {
            Long.MAX_VALUE
        }
        val stale = ageMinutes > STALE_AFTER_MINUTES

        views.setViewVisibility(R.id.widget_branch, if (compact) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.widget_ring, if (compact) View.GONE else View.VISIBLE)

        views.setTextViewText(
            R.id.widget_branch,
            branch ?: context.getString(R.string.widget_branch_placeholder),
        )
        views.setTextViewText(R.id.widget_amount, amount ?: context.getString(R.string.widget_empty))
        views.setTextViewText(R.id.widget_currency, currency)

        views.setTextViewText(
            R.id.widget_updated,
            when {
                updatedClock == null -> ""
                stale -> context.getString(R.string.widget_updated_stale, updatedClock)
                else -> context.getString(R.string.widget_updated, updatedClock)
            },
        )

        views.setTextViewText(
            R.id.widget_orders,
            orders?.let { context.getString(R.string.widget_orders, it) } ?: "",
        )

        val up = delta >= 0
        views.setTextViewText(
            R.id.widget_chip,
            if (up) {
                context.getString(R.string.widget_delta_up, delta)
            } else {
                context.getString(R.string.widget_delta_down, delta)
            },
        )
        views.setInt(
            R.id.widget_chip,
            "setBackgroundResource",
            if (up) R.drawable.widget_chip_up else R.drawable.widget_chip_down,
        )
        views.setTextColor(
            R.id.widget_chip,
            context.getColor(if (up) R.color.widget_chip_up_text else R.color.widget_chip_down_text),
        )

        if (!compact && ring >= 0) {
            views.setImageViewBitmap(
                R.id.widget_ring,
                ringBitmap(context, ring.coerceIn(0, 999)),
            )
        }
        views.setImageViewBitmap(R.id.widget_spark, sparkBitmap(context, spark))

        views.setOnClickPendingIntent(
            R.id.widget_root,
            HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("icodet-owner://today"),
            ),
        )
        return views
    }

    /** Today against the seven-day average, as a ring with the percentage. */
    private fun ringBitmap(context: Context, percent: Int): Bitmap {
        val density = context.resources.displayMetrics.density
        val size = (46 * density).roundToInt()
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val stroke = size * 0.11f
        val inset = stroke / 2f
        val box = RectF(inset, inset, size - inset, size - inset)

        val track = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            color = context.getColor(R.color.widget_brand)
            alpha = 60
        }
        canvas.drawArc(box, 0f, 360f, false, track)

        val arc = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
            color = context.getColor(R.color.widget_brand)
        }
        val sweep = 360f * (percent.coerceAtMost(100) / 100f)
        canvas.drawArc(box, -90f, sweep, false, arc)

        val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = context.getColor(R.color.widget_ink)
            textSize = size * 0.26f
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val baseline = size / 2f - (text.descent() + text.ascent()) / 2f
        canvas.drawText("$percent%", size / 2f, baseline, text)
        return bitmap
    }

    /** Seven bars, oldest on the right so it reads with the Arabic layout. */
    private fun sparkBitmap(context: Context, values: List<Float>): Bitmap {
        val density = context.resources.displayMetrics.density
        val width = (200 * density).roundToInt()
        val height = (18 * density).roundToInt()
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        if (values.isEmpty()) return bitmap
        val canvas = Canvas(bitmap)

        val top = values.max()
        val low = values.min()
        val span = if (top == low) 1f else top - low
        val gap = 2f * density
        val barWidth = (width - gap * (values.size - 1)) / values.size
        val radius = 2f * density

        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        values.forEachIndexed { index, value ->
            val factor = 0.22f + 0.78f * ((value - low) / span)
            val barHeight = (height * factor).coerceAtLeast(height * 0.14f)
            // Oldest first in the list, drawn from the right edge.
            val right = width - index * (barWidth + gap)
            val left = right - barWidth
            paint.color = context.getColor(R.color.widget_brand)
            paint.alpha = if (index == values.size - 1) 255 else 150
            canvas.drawRoundRect(
                RectF(left, height - barHeight, right, height.toFloat()),
                radius,
                radius,
                paint,
            )
        }
        return bitmap
    }

    private companion object {
        const val PREFS = "HomeWidgetPreferences"
        const val STALE_AFTER_MINUTES = 90L
    }
}
