cat > app/src/main/java/com/vivo/okshelf/FluidBackground.kt <<'EOF'
package com.vivo.okshelf

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.os.SystemClock
import android.util.AttributeSet
import android.view.View
import kotlin.math.cos
import kotlin.math.sin
import kotlin.random.Random

class FluidBackground @JvmOverloads constructor(
    context: Context, attrs: AttributeSet? = null
) : View(context, attrs) {

    private class Spec(
        val rx: Float, val ry: Float, val rr: Float,
        val ax: Float, val ay: Float,
        val fx: Float, val fy: Float,
        val px: Float, val py: Float,
        val aBase: Float, val aAmp: Float,
        val aF: Float, val aPh: Float,
        val par: Float, val color: Int
    )

    private class Blob(
        val s: Spec, val paint: Paint, val maxR: Float
    )

    private val blobs = ArrayList<Blob>()
    private var vw = 0f
    private var vh = 0f
    private var scrollY = 0f
    private var t0 = 0L

    private val basePaint = Paint().apply { color = Color.rgb(5, 7, 12) }
    private val fadePaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var topFade: Shader? = null
    private var bottomFade: Shader? = null
    private var grain: Paint? = null
    private val dimPaint = Paint().apply { color = 0x33000000 }

    private val specs = listOf(
        Spec(-0.08f, -0.20f, 0.72f, 0.070f, 0.055f, 0.061f, 0.047f,
            0.0f, 1.6f, 0.42f, 0.14f, 0.23f, 1.1f, 0.045f, 0xFF2C6FA8.toInt()),
        Spec(0.60f, 0.06f, 0.58f, 0.060f, 0.068f, 0.053f, 0.061f,
            2.1f, 0.4f, 0.38f, 0.13f, 0.41f, 2.3f, 0.085f, 0xFF43295F.toInt()),
        Spec(0.20f, 0.66f, 0.74f, 0.080f, 0.048f, 0.073f, 0.043f,
            4.0f, 3.1f, 0.30f, 0.12f, 0.37f, 4.0f, 0.110f, 0xFF17695E.toInt()),
        Spec(0.86f, 0.80f, 0.52f, 0.055f, 0.062f, 0.059f, 0.071f,
            1.2f, 2.5f, 0.26f, 0.10f, 0.29f, 5.2f, 0.070f, 0xFF8A5522.toInt()),
        Spec(-0.26f, 0.58f, 0.46f, 0.050f, 0.058f, 0.043f, 0.049f,
            3.4f, 0.9f, 0.22f, 0.09f, 0.23f, 3.3f, 0.125f, 0xFF6E2440.toInt()),
        Spec(0.40f, 0.32f, 0.36f, 0.068f, 0.078f, 0.089f, 0.081f,
            5.1f, 1.4f, 0.20f, 0.08f, 0.61f, 0.8f, 0.060f, 0xFF1E88A8.toInt())
    )

    override fun onSizeChanged(w: Int, h: Int, ow: Int, oh: Int) {
        super.onSizeChanged(w, h, ow, oh)
        vw = w.toFloat()
        vh = h.toFloat()
        if (vw <= 0f || vh <= 0f) return
        blobs.clear()
        val m = maxOf(vw, vh)
        for (s in specs) {
            val maxR = s.rr * m * 1.35f
            if (maxR <= 1f) continue
            val c = s.color
            val sh = RadialGradient(
                0f, 0f, maxR,
                intArrayOf(
                    Color.argb(255, Color.red(c), Color.green(c), Color.blue(c)),
                    Color.argb(168, Color.red(c), Color.green(c), Color.blue(c)),
                    Color.argb(52, Color.red(c), Color.green(c), Color.blue(c)),
                    Color.argb(0, Color.red(c), Color.green(c), Color.blue(c))
                ),
                floatArrayOf(0f, 0.42f, 0.72f, 1f),
                Shader.TileMode.CLAMP
            )
            val p = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            p.shader = sh
            blobs.add(Blob(s, p, maxR))
        }
        topFade = LinearGradient(
            0f, 0f, 0f, vh * 0.30f,
            0x8C000000.toInt(), 0x00000000, Shader.TileMode.CLAMP
        )
        bottomFade = LinearGradient(
            0f, vh * 0.62f, 0f, vh,
            0x00000000, 0x99000000.toInt(), Shader.TileMode.CLAMP
        )
        grain = makeGrain()
        if (t0 == 0L) t0 = SystemClock.uptimeMillis()
        invalidate()
    }

    private fun makeGrain(): Paint {
        val size = 128
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val px = IntArray(size * size)
        val rnd = Random(4117)
        for (i in px.indices) {
            px[i] = Color.argb(rnd.nextInt(0, 88), 255, 255, 255)
        }
        bmp.setPixels(px, 0, size, 0, 0, size, size)
        return Paint().apply {
            shader = BitmapShader(bmp, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT)
            alpha = 12
        }
    }

    fun setScroll(v: Float) {
        scrollY = if (v < 0f) 0f else minOf(v, 6000f)
    }

    override fun onDraw(canvas: Canvas) {
        canvas.drawRect(0f, 0f, vw, vh, basePaint)
        if (blobs.isEmpty()) {
            if (isShown) postInvalidateOnAnimation()
            return
        }

        val t = (SystemClock.uptimeMillis() - t0) / 1000f
        for (b in blobs) {
            val s = b.s
            val cx = (s.rx + sin(t * s.fx + s.px) * s.ax) * vw
            val cy = (s.ry + cos(t * s.fy + s.py) * s.ay) * vh + scrollY * s.par
            val rad = b.maxR * (1f + 0.12f * sin(t * 0.17f + s.px))
            val a = (s.aBase + s.aAmp * sin(t * s.aF + s.aPh)).coerceIn(0.04f, 0.92f)
            b.paint.alpha = (a * 255f).toInt().coerceIn(0, 255)
            val k = rad / b.maxR
            canvas.save()
            canvas.translate(cx, cy)
            canvas.scale(k, k)
            canvas.drawCircle(0f, 0f, b.maxR, b.paint)
            canvas.restore()
        }

        canvas.drawRect(0f, 0f, vw, vh, dimPaint)

        fadePaint.shader = topFade
        canvas.drawRect(0f, 0f, vw, vh * 0.30f, fadePaint)
        fadePaint.shader = bottomFade
        canvas.drawRect(0f, vh * 0.62f, vw, vh, fadePaint)
        fadePaint.shader = null

        grain?.let { canvas.drawRect(0f, 0f, vw, vh, it) }

        if (isShown) postInvalidateOnAnimation()
    }
}
EOF
