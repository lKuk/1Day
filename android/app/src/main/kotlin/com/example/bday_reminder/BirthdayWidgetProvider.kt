package com.example.bday_reminder

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import org.json.JSONArray

/**
 * Виджет «Ближайшие дни рождения». Приложение сохраняет весь список
 * (WidgetService.update), а ближайшие три и «через N дней» считаются здесь,
 * при каждой отрисовке, — так виджет остаётся верным и без запуска приложения.
 */
class BirthdayWidgetProvider : HomeWidgetProvider() {

    private data class Entry(
        val name: String,
        val day: Int,
        val month: Int,
        val year: Int?,
        val gender: String?,
        val next: LocalDate,
        val days: Long,
    )

    private data class Row(
        val row: Int, val dot: Int, val initials: Int,
        val name: Int, val info: Int, val days: Int,
    )

    private val rows = listOf(
        Row(R.id.row1, R.id.dot1, R.id.initials1, R.id.name1, R.id.info1, R.id.days1),
        Row(R.id.row2, R.id.dot2, R.id.initials2, R.id.name2, R.id.info2, R.id.days2),
        Row(R.id.row3, R.id.dot3, R.id.initials3, R.id.name3, R.id.info3, R.id.days3),
    )

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val upcoming = upcoming(widgetData.getString("people", null), LocalDate.now())
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.birthday_widget)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )
            views.setViewVisibility(
                R.id.empty, if (upcoming.isEmpty()) View.VISIBLE else View.GONE)
            rows.forEachIndexed { i, r ->
                val e = upcoming.getOrNull(i)
                views.setViewVisibility(r.row, if (e == null) View.GONE else View.VISIBLE)
                if (e != null) fill(views, r, e)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun fill(views: RemoteViews, r: Row, e: Entry) {
        val color = when (e.gender) {
            "m" -> Color.parseColor("#448AFF")
            "f" -> Color.parseColor("#E5486A")
            else -> Color.parseColor("#8E8E93")
        }
        views.setInt(r.dot, "setColorFilter", color)
        views.setTextViewText(r.initials, initials(e.name))
        views.setTextViewText(r.name, e.name)

        val turning = e.year?.let { e.next.year - it }
        val jubilee = turning != null && turning > 0 && turning % 5 == 0
        var info = "${e.next.dayOfMonth} ${MONTHS[e.next.monthValue - 1]}"
        if (turning != null) info += " · исполнится $turning"
        if (jubilee) info += " 🎖"
        views.setTextViewText(r.info, info)

        val days = when (e.days) {
            0L -> "Сегодня 🎉"
            1L -> "Завтра"
            else -> "через ${e.days} ${plural(e.days, "день", "дня", "дней")}"
        }
        views.setTextViewText(r.days, days)
        views.setTextColor(r.days, color)
    }

    private fun upcoming(json: String?, today: LocalDate): List<Entry> {
        if (json == null) return emptyList()
        val arr = try { JSONArray(json) } catch (_: Exception) { return emptyList() }
        val result = mutableListOf<Entry>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val day = o.optInt("d")
            val month = o.optInt("m")
            if (month !in 1..12 || day !in 1..31) continue
            val next = nextOccurrence(month, day, today)
            result += Entry(
                name = o.optString("n"),
                day = day,
                month = month,
                year = if (o.isNull("y")) null else o.optInt("y"),
                gender = if (o.isNull("g")) null else o.optString("g"),
                next = next,
                days = ChronoUnit.DAYS.between(today, next),
            )
        }
        return result.sortedWith(compareBy({ it.days }, { it.name })).take(3)
    }

    companion object {
        private val MONTHS = listOf(
            "января", "февраля", "марта", "апреля", "мая", "июня",
            "июля", "августа", "сентября", "октября", "ноября", "декабря",
        )

        /** Дата празднования в году (29.02 в невисокосный год → 28.02). */
        private fun occurrenceIn(year: Int, month: Int, day: Int): LocalDate {
            val d = LocalDate.of(year, month, 1)
            return d.withDayOfMonth(minOf(day, d.lengthOfMonth()))
        }

        private fun nextOccurrence(month: Int, day: Int, today: LocalDate): LocalDate {
            val d = occurrenceIn(today.year, month, day)
            return if (d.isBefore(today)) occurrenceIn(today.year + 1, month, day) else d
        }

        private fun initials(name: String): String =
            name.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
                .take(2).joinToString("") { it.substring(0, 1).uppercase() }

        private fun plural(n: Long, one: String, few: String, many: String): String {
            val n100 = n % 100
            val n10 = n100 % 10
            return when {
                n100 in 11..14 -> many
                n10 == 1L -> one
                n10 in 2..4 -> few
                else -> many
            }
        }
    }
}
