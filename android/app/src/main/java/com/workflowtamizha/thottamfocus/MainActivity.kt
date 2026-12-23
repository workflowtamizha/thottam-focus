package com.workflowtamizha.thottamfocus

import android.app.Activity
import android.app.AlertDialog
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.widget.*
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.*

// Thottam Focus for Android — original free focus timer. Own name, design and code.
// No login, no payments, no network, no tracking. Data stays on device.

data class Session(val minutes: Int, val category: String,
                   val completed: Boolean, val time: Long)

class MainActivity : Activity() {
    private var totalSeconds = 25 * 60
    private var remaining = 25 * 60
    private var running = false
    private var category = "Study"
    private val sessions = mutableListOf<Session>()
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var plantText: TextView
    private lateinit var timeText: TextView
    private lateinit var stageText: TextView
    private lateinit var messageText: TextView
    private lateinit var startBtn: Button
    private lateinit var statsText: TextView
    private lateinit var historyBox: LinearLayout
    private lateinit var presetBox: LinearLayout
    private lateinit var categoryBox: LinearLayout

    private fun rgb(r: Int, g: Int, b: Int) = Color.rgb(r, g, b)
    private val cardBg = rgb(10, 33, 23)
    private val chipBg = rgb(26, 71, 46)
    private val chipOn = rgb(13, 128, 56)
    private val orangeOn = rgb(166, 89, 5)

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun rounded(color: Int, radius: Int = 20): GradientDrawable =
        GradientDrawable().apply {
            setColor(color); cornerRadius = dp(radius).toFloat()
            setStroke(dp(1), Color.argb(90, 255, 255, 255))
        }

    private fun label(text: String, size: Float, bold: Boolean = false): TextView =
        TextView(this).apply {
            this.text = text; textSize = size; setTextColor(Color.WHITE)
            if (bold) setTypeface(typeface, Typeface.BOLD)
        }

    private fun chip(text: String, selected: Boolean, orange: Boolean = false,
                     onClick: () -> Unit): Button =
        Button(this).apply {
            this.text = text; textSize = 16f; setTextColor(Color.WHITE)
            setTypeface(typeface, Typeface.BOLD); isAllCaps = false
            background = rounded(if (selected) (if (orange) orangeOn else chipOn) else chipBg, 14)
            setOnClickListener { onClick() }
            layoutParams = LinearLayout.LayoutParams(0, dp(52), 1f).apply {
                setMargins(dp(4), dp(4), dp(4), dp(4))
            }
        }

    private fun card(): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        background = rounded(cardBg, 24)
        setPadding(dp(18), dp(18), dp(18), dp(18))
        layoutParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT).apply { setMargins(0, dp(8), 0, dp(8)) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        load()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(24), dp(18), dp(24))
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(rgb(5, 41, 26), rgb(8, 82, 61), rgb(26, 115, 77)))
        }
        root.addView(label("🌿 Thottam Focus", 32f, true))
        root.addView(label("Focus pannunga, thottam valarkalam", 17f, true))

        val timerCard = card()
        plantText = label("🌰", 64f).apply { gravity = Gravity.CENTER }
        timeText = label("25:00", 48f, true).apply { gravity = Gravity.CENTER }
        stageText = label("Seed ready", 18f, true).apply { gravity = Gravity.CENTER }
        messageText = label("Ready? Oru plant valarkalam 🌱", 17f, true)
            .apply { gravity = Gravity.CENTER }
        timerCard.addView(plantText); timerCard.addView(timeText)
        timerCard.addView(stageText); timerCard.addView(messageText)
        val btnRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        startBtn = chip("▶ Start", true) { toggle() }
        btnRow.addView(startBtn)
        btnRow.addView(chip("↺ Reset", false) { reset() })
        timerCard.addView(btnRow)
        timerCard.addView(chip("Give up — plant vaadidum 🥀", false, true) { giveUp() })
        root.addView(timerCard)

        val presetCard = card()
        presetCard.addView(label("⏱️ Evlo neram focus?", 20f, true))
        presetBox = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        presetCard.addView(presetBox)
        root.addView(presetCard)

        val catCard = card()
        catCard.addView(label("🏷️ Enna velai?", 20f, true))
        categoryBox = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        catCard.addView(categoryBox)
        root.addView(catCard)

        val statsCard = card()
        statsCard.addView(label("📊 Unga Thottam", 20f, true))
        statsText = label("", 18f, true)
        statsCard.addView(statsText)
        root.addView(statsCard)

        val historyCard = card()
        historyCard.addView(label("🗂️ Recent Sessions", 20f, true))
        historyBox = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        historyCard.addView(historyBox)
        root.addView(historyCard)

        root.addView(label("Free forever • No login • No payments\nby Workflow Tamizha", 14f)
            .apply { gravity = Gravity.CENTER })

        setContentView(ScrollView(this).apply { addView(root) })
        refreshAll()
    }

    private fun refreshPresets() {
        presetBox.removeAllViews()
        val presets = listOf(10, 15, 25, 45, 60, 90)
        for (row in presets.chunked(3)) {
            val line = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (mins in row) {
                line.addView(chip("$mins min", totalSeconds == mins * 60 && !running) {
                    setMinutes(mins)
                })
            }
            presetBox.addView(line)
        }
        val adjust = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        adjust.addView(chip("− 5 min", false) { setMinutes(maxOf(5, totalSeconds / 60 - 5)) })
        adjust.addView(chip("${totalSeconds / 60} minutes", true) { })
        adjust.addView(chip("+ 5 min", false) { setMinutes(minOf(180, totalSeconds / 60 + 5)) })
        presetBox.addView(adjust)
    }

    private fun refreshCategories() {
        categoryBox.removeAllViews()
        val cats = listOf("Study", "Work", "Coding", "Reading", "Exercise", "Meditation")
        for (row in cats.chunked(3)) {
            val line = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (cat in row) {
                line.addView(chip(cat, category == cat, true) {
                    category = cat; refreshCategories()
                })
            }
            categoryBox.addView(line)
        }
    }

    private fun refreshAll() {
        val progress = if (totalSeconds == 0) 0.0
            else 1.0 - remaining.toDouble() / totalSeconds
        plantText.text = when {
            progress < 0.05 -> "🌰"; progress < 0.35 -> "🌱"
            progress < 0.65 -> "🌿"; progress < 0.95 -> "🪴"; else -> "🌳"
        }
        stageText.text = when {
            progress < 0.05 -> "Seed ready"; progress < 0.35 -> "Sprout varudhu…"
            progress < 0.65 -> "Leaves valarudhu…"; progress < 0.95 -> "Plant perusagudhu…"
            else -> "Maram ready! 🎉"
        }
        timeText.text = String.format("%02d:%02d", remaining / 60, remaining % 60)
        startBtn.text = if (running) "⏸ Pause" else "▶ Start"
        refreshPresets(); refreshCategories(); refreshStats(); refreshHistory()
    }

    private fun refreshStats() {
        val today = SimpleDateFormat("yyyyMMdd", Locale.US).format(Date())
        val fmt = SimpleDateFormat("yyyyMMdd", Locale.US)
        val done = sessions.filter { it.completed }
        val todayMin = done.filter { fmt.format(Date(it.time)) == today }.sumOf { it.minutes }
        val totalMin = done.sumOf { it.minutes }
        val days = done.map { fmt.format(Date(it.time)) }.toSet()
        var streak = 0
        val cal = Calendar.getInstance()
        if (!days.contains(fmt.format(cal.time))) cal.add(Calendar.DAY_OF_YEAR, -1)
        while (days.contains(fmt.format(cal.time))) {
            streak++; cal.add(Calendar.DAY_OF_YEAR, -1)
        }
        val ach = listOf(
            "First Tree 🌳" to (done.size >= 1), "5 Trees 🌲" to (done.size >= 5),
            "100 Minutes ⏱️" to (totalMin >= 100), "500 Minutes 🏆" to (totalMin >= 500),
            "3-Day Streak 🔥" to (streak >= 3))
        statsText.text = "🌳 Trees: ${done.size}    ⏱️ Today: $todayMin min\n" +
            "🔥 Streak: $streak days    🏆 Total: $totalMin min\n\n" +
            ach.joinToString("\n") { (if (it.second) "✅ " else "🔒 ") + it.first }
    }

    private fun refreshHistory() {
        historyBox.removeAllViews()
        if (sessions.isEmpty()) {
            historyBox.addView(label("Innum session illa. First plant start pannunga 🌱", 16f, true))
        }
        val fmt = SimpleDateFormat("dd MMM, hh:mm a", Locale.US)
        for (s in sessions.take(8)) {
            historyBox.addView(label(
                "${if (s.completed) "🌳" else "🥀"} ${s.category} — ${s.minutes} min" +
                "  •  ${if (s.completed) "Done" else "Stopped"}\n${fmt.format(Date(s.time))}",
                16f, true).apply { setPadding(dp(6), dp(8), dp(6), dp(8)) })
        }
    }

    private val ticker = object : Runnable {
        override fun run() {
            if (!running) return
            if (remaining > 0) {
                remaining--
                if (remaining == 0) { complete(); return }
            }
            refreshAll()
            handler.postDelayed(this, 1000)
        }
    }

    private fun toggle() {
        if (remaining == 0) remaining = totalSeconds
        running = !running
        messageText.text = if (running) "Focus mode ON — phone thodadheenga 📵"
            else "Pause la irukku. Seekiram continue pannunga"
        handler.removeCallbacks(ticker)
        if (running) handler.postDelayed(ticker, 1000)
        refreshAll()
    }

    private fun reset() {
        running = false; handler.removeCallbacks(ticker)
        remaining = totalSeconds
        messageText.text = "Ready? Oru plant valarkalam 🌱"
        refreshAll()
    }

    private fun setMinutes(mins: Int) {
        if (running) return
        totalSeconds = mins * 60; remaining = totalSeconds
        messageText.text = "$mins nimisham — $category focus ready"
        refreshAll()
    }

    private fun giveUp() {
        if (!running && remaining == totalSeconds) return
        running = false; handler.removeCallbacks(ticker)
        sessions.add(0, Session(totalSeconds / 60, category, false, System.currentTimeMillis()))
        save(); remaining = totalSeconds
        messageText.text = "Parava illa, adutha thadava kandippa mudiyum 💪"
        refreshAll()
    }

    private fun complete() {
        running = false
        sessions.add(0, Session(totalSeconds / 60, category, true, System.currentTimeMillis()))
        save()
        messageText.text = "Maram valandhudhu! 🌳 Break time"
        refreshAll()
        AlertDialog.Builder(this)
            .setTitle("Super! Session mudinjidhu 🎉")
            .setMessage("Neenga oru maram valarthiteenga. Ippo 5 nimisham break edunga.")
            .setPositiveButton("OK", null).show()
    }

    private fun save() {
        val arr = JSONArray()
        for (s in sessions) arr.put(JSONObject().apply {
            put("minutes", s.minutes); put("category", s.category)
            put("completed", s.completed); put("time", s.time)
        })
        getSharedPreferences("thottam", MODE_PRIVATE).edit()
            .putString("sessions", arr.toString()).apply()
    }

    private fun load() {
        val raw = getSharedPreferences("thottam", MODE_PRIVATE)
            .getString("sessions", null) ?: return
        val arr = JSONArray(raw)
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            sessions.add(Session(o.getInt("minutes"), o.getString("category"),
                o.getBoolean("completed"), o.getLong("time")))
        }
    }
}
