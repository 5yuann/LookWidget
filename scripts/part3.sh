cat > app/src/main/java/com/vivo/okshelf/PosterCard.kt <<'EOF'
package com.vivo.okshelf

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.view.View
import kotlin.math.abs

class PosterCard(context: Context) : View(context) {

    var title: String = ""
        set(v) { field = v; invalidate() }
    var subtitle: String = ""
        set(v) { field = v; invalidate() }
    var progress: Float = -1f
        set(v) { field = v; invalidate() }
    var seed: Int = 0
        set(v) { field = v; invalidate() }
    var ratio: Float = 1.5f
    var corner: Float = 12f
    var minHeightPx: Int = 0
    var maxHeightPx: Int = 0

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        textSize = sp(13f)
        typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
    }
    private val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0xB3FFFFFF.toInt()
        textSize = sp(11f)
    }
    private val path = Path()
    private val rect = RectF()

    private val palette = intArrayOf(
        0xFF1B4A6B.toInt(), 0xFF42285E.toInt(), 0xFF63263F.toInt(),
        0xFF1D5443.toInt(), 0xFF6E4A1C.toInt(), 0xFF27395E.toInt(),
        0xFF523318.toInt(), 0xFF37245A.toInt()
    )

    private fun sp(v: Float) = v * resources.displayMetrics.scaledDensity
    private fun dp(v: Float) = v * resources.displayMetrics.density

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val mode = MeasureSpec.getMode(widthMeasureSpec)
        var width = MeasureSpec.getSize(widthMeasureSpec)
        if (mode == MeasureSpec.UNSPECIFIED) width = dp(140f).toInt()
        var h = (width * ratio).toInt()
        if (minHeightPx > 0 && h < minHeightPx) h = minHeightPx
        if (maxHeightPx > 0 && h > maxHeightPx) h = maxHeightPx
        setMeasuredDimension(width, h)
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return

        val r = dp(corner)
        path.reset()
        rect.set(0f, 0f, w, h)
        path.addRoundRect(rect, r, r, Path.Direction.CW)

        val c1 = palette[abs(seed) % palette.size]
        val c2 = darken(c1, 0.40f)

        canvas.save()
        canvas.clipPath(path)

        paint.shader = LinearGradient(0f, 0f, w * 0.55f, h, c1, c2, Shader.TileMode.CLAMP)
        canvas.drawRect(rect, paint)
        paint.shader = null

        paint.color = 0x12FFFFFF
        canvas.save()
        canvas.rotate(-18f, w * 0.5f, h * 0.5f)
        canvas.drawRect(-w, h * 0.46f, w * 2f, h * 0.58f, paint)
        canvas.restore()

        paint.shader = LinearGradient(
            0f, h * 0.45f, 0f, h,
            intArrayOf(0x00000000, 0xE6000000.toInt()),
            null, Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, h * 0.45f, w, h, paint)
        paint.shader = null

        if (progress >= 0f) {
            val barH = dp(3f)
            paint.color = 0x3DFFFFFF
            canvas.drawRect(0f, h - barH, w, h, paint)
            paint.color = Color.WHITE
            canvas.drawRect(0f, h - barH, w * progress.coerceIn(0f, 1f), h, paint)
        }

        val pad = dp(10f)
        val maxW = w - pad * 2f
        if (subtitle.isNotEmpty()) {
            val t = fit(subtitle, maxW, subPaint)
            if (t.isNotEmpty()) canvas.drawText(t, pad, h - dp(9f), subPaint)
        }
        if (title.isNotEmpty()) {
            val baseY = if (subtitle.isEmpty()) h - dp(9f) else h - dp(24f)
            val t = fit(title, maxW, textPaint)
            if (t.isNotEmpty()) canvas.drawText(t, pad, baseY, textPaint)
        }

        canvas.restore()

        paint.style = Paint.Style.STROKE
        paint.strokeWidth = dp(1f)
        paint.color = 0x22FFFFFF
        canvas.drawPath(path, paint)
        paint.style = Paint.Style.FILL
    }

    private fun fit(t: String, maxW: Float, p: Paint): String {
        if (p.measureText(t) <= maxW) return t
        var s = t
        while (s.isNotEmpty() && p.measureText("$s…") > maxW) s = s.dropLast(1)
        return if (s.isEmpty()) "" else "$s…"
    }

    private fun darken(c: Int, f: Float): Int = Color.rgb(
        (Color.red(c) * f).toInt().coerceIn(0, 255),
        (Color.green(c) * f).toInt().coerceIn(0, 255),
        (Color.blue(c) * f).toInt().coerceIn(0, 255)
    )
}
EOF

cat > app/src/main/java/com/vivo/okshelf/MainActivity.kt <<'EOF'
package com.vivo.okshelf

import android.app.Activity
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

class MainActivity : Activity() {

    private lateinit var fluid: FluidBackground

    private val hot = arrayOf(
        "流浪地球", "行尸走肉", "欢迎来到龙餐馆", "沙丘",
        "奥本海默", "繁花", "三体", "漫长的季节"
    )

    private val fresh = arrayOf(
        "深海迷航", "雪国列车", "黑镜", "长安十二时辰",
        "银翼杀手", "孤注一掷", "重启人生", "枭起青壤",
        "南来北往", "看不见的客人", "星际穿越", "影"
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        @Suppress("DEPRECATION")
        window.decorView.systemUiVisibility =
            View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE

        val root = FrameLayout(this)

        fluid = FluidBackground(this)
        root.addView(fluid, FrameLayout.LayoutParams(MATCH, MATCH))

        val sv = ScrollView(this).apply {
            isVerticalScrollBarEnabled = false
            overScrollMode = View.OVER_SCROLL_NEVER
            clipToPadding = false
            setPadding(0, 0, 0, dp(92f))
        }
        sv.setOnScrollChangeListener { _, _, y, _, _ -> fluid.setScroll(y.toFloat()) }

        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(30f), dp(44f), dp(30f), dp(28f))
        }

        box.addView(topBar(), lp(MATCH, WRAP).apply { bottomMargin = dp(20f) })
        box.addView(chips(), lp(MATCH, WRAP).apply { bottomMargin = dp(20f) })

        val hero = PosterCard(this)
        hero.title = "流浪地球"
        hero.subtitle = "继续观看 · 01:12:40 / 02:05:00"
        hero.seed = 3
        hero.ratio = 0.30f
        hero.corner = 18f
        hero.progress = 0.58f
        hero.minHeightPx = dp(150f)
        hero.maxHeightPx = dp(290f)
        box.addView(hero, lp(MATCH, WRAP).apply { bottomMargin = dp(28f) })

        box.addView(header("热门推荐"), lp(MATCH, WRAP).apply { bottomMargin = dp(12f) })
        box.addView(hotRow(), lp(MATCH, WRAP).apply { bottomMargin = dp(28f) })

        box.addView(header("最近更新", "今日 128 部"), lp(MATCH, WRAP).apply { bottomMargin = dp(12f) })
        box.addView(grid(), lp(MATCH, WRAP))

        sv.addView(box, ViewGroup.LayoutParams(MATCH, WRAP))
        root.addView(sv, FrameLayout.LayoutParams(MATCH, MATCH))

        root.addView(bottomBar(), FrameLayout.LayoutParams(MATCH, dp(72f), Gravity.BOTTOM))

        setContentView(root)
    }

    private fun topBar(): View {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val logo = TextView(this).apply {
            text = "OK影视"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 25f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        row.addView(logo, LinearLayout.LayoutParams(0, WRAP, 1f))

        val search = TextView(this).apply {
            text = "搜索影片 / 演员"
            setTextColor(0x96FFFFFF.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(18f), 0, dp(18f), 0)
            background = rounded(0x1CFFFFFF, 0x26FFFFFF, 22f)
        }
        row.addView(search, LinearLayout.LayoutParams(dp(220f), dp(44f)))
        return row
    }

    private fun chips(): View {
        val hs = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        val cats = arrayOf("推荐", "电影", "剧集", "综艺", "动漫", "纪录片", "排行榜")
        cats.forEachIndexed { i, c ->
            val on = i == 0
            val tv = TextView(this).apply {
                text = c
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                setTextColor(if (on) Color.WHITE else 0x8AFFFFFF.toInt())
                typeface = Typeface.create(
                    Typeface.DEFAULT,
                    if (on) Typeface.BOLD else Typeface.NORMAL
                )
                gravity = Gravity.CENTER
                setPadding(dp(16f), dp(9f), dp(16f), dp(9f))
                background = if (on) rounded(0x30FFFFFF, 0, 20f) else null
            }
            row.addView(tv, LinearLayout.LayoutParams(WRAP, WRAP).apply { rightMargin = dp(8f) })
        }
        hs.addView(row)
        return hs
    }

    private fun header(title: String, action: String = "查看全部"): View {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val t = TextView(this).apply {
            text = title
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        row.addView(t, LinearLayout.LayoutParams(0, WRAP, 1f))
        val a = TextView(this).apply {
            text = action
            setTextColor(0x6EFFFFFF.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
        }
        row.addView(a)
        return row
    }

    private fun hotRow(): View {
        val hs = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        for (i in hot.indices) {
            val card = PosterCard(this)
            card.title = hot[i]
            card.seed = i
            card.ratio = 1.5f
            card.corner = 12f
            row.addView(card, LinearLayout.LayoutParams(dp(136f), WRAP).apply {
                rightMargin = dp(12f)
            })
        }
        hs.addView(row)
        return hs
    }

    private fun grid(): View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val cols = 6
        var k = 0
        repeat(2) {
            val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (i in 0 until cols) {
                val card = PosterCard(this)
                card.title = fresh[k % fresh.size]
                card.seed = k
                card.ratio = 1.5f
                card.corner = 10f
                val lp = LinearLayout.LayoutParams(0, WRAP, 1f)
                if (i < cols - 1) lp.rightMargin = dp(10f)
                lp.bottomMargin = dp(14f)
                row.addView(card, lp)
                k++
            }
            col.addView(row, LinearLayout.LayoutParams(MATCH, WRAP))
        }
        return col
    }

    private fun bottomBar(): View {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(0x00000000, 0xD9000000.toInt())
            )
            setPadding(dp(40f), 0, dp(40f), dp(10f))
        }
        val items = arrayOf("首页", "分类", "我的")
        items.forEachIndexed { i, s ->
            val on = i == 0
            val col = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                setPadding(dp(28f), dp(14f), dp(28f), dp(4f))
            }
            col.addView(TextView(this).apply {
                text = s
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
                setTextColor(if (on) Color.WHITE else 0x7DFFFFFF.toInt())
                typeface = Typeface.create(
                    Typeface.DEFAULT,
                    if (on) Typeface.BOLD else Typeface.NORMAL
                )
            })
            val dot = View(this).apply {
                background = rounded(Color.WHITE, 0, 2f)
                visibility = if (on) View.VISIBLE else View.INVISIBLE
            }
            col.addView(dot, LinearLayout.LayoutParams(dp(16f), dp(3f)).apply {
                topMargin = dp(6f)
            })
            bar.addView(col)
        }
        return bar
    }

    private fun rounded(fill: Int, stroke: Int, radiusDp: Float): GradientDrawable =
        GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(radiusDp).toFloat()
            setColor(fill)
            if (stroke != 0) setStroke(dp(1f), stroke)
        }

    private fun lp(w: Int, h: Int) = LinearLayout.LayoutParams(w, h)
    private fun dp(v: Float): Int =
        (v * resources.displayMetrics.density + 0.5f).toInt()

    companion object {
        private const val MATCH = ViewGroup.LayoutParams.MATCH_PARENT
        private const val WRAP = ViewGroup.LayoutParams.WRAP_CONTENT
    }
}
EOF
