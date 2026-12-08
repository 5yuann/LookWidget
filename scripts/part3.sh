cat > app/src/main/java/com/vivo/lookwidget/Mdx.kt <<'EOF'
package com.vivo.lookwidget

import android.content.Context
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.RandomAccessFile
import java.nio.charset.Charset
import java.util.zip.Inflater

class Mdx(val file: File) {

    private var rec: RandomAccessFile? = null
    private val map = HashMap<String, Long>()
    private var charset = "UTF-8"
    var title = file.nameWithoutExtension

    var ok = false
        private set
    var message = ""
        private set

    fun open(recFile: File) {
        try {
            parse(recFile)
            ok = map.isNotEmpty()
            if (!ok) message = "没有读到词条"
        } catch (e: Exception) {
            ok = false
            message = e.message ?: "解析失败"
        }
    }

    fun size() = map.size

    fun query(word: String): String? {
        val list = arrayOf(word, word.lowercase(), word.replaceFirstChar { it.uppercase() })
        for (k in list) {
            val v = map[k] ?: continue
            val s = read(v)
            if (s.isNotBlank()) return s
        }
        return null
    }

    private fun read(v: Long): String {
        val start = (v ushr 32).toInt()
        val len = (v and 0xFFFFFFFFL).toInt()
        if (start < 0 || len <= 0 || len > 4_000_000) return ""
        val b = ByteArray(len)
        val rf = rec ?: return ""
        rf.seek(start.toLong())
        rf.readFully(b)
        return plain(String(b, cs()))
    }

    private fun parse(recFile: File) {
        val r = RandomAccessFile(file, "r")
        val len = r.readLong()
        if (len <= 0 || len > r.length() - 8) throw IllegalStateException("只支持 2.0 版 mdx")
        val head = ByteArray(len.toInt())
        r.readFully(head)
        val xml = String(head, Charsets.UTF_16LE)
        if (!xml.contains("Dictionary")) throw IllegalStateException("不是 mdx 文件")
        Regex("<Title>([^<]*)</Title>").find(xml)?.let { title = it.groupValues[1] }
        Regex("Encoding=\"([^\"]+)\"").find(xml)?.let { charset = it.groupValues[1] }
        val enc = Regex("Encrypted=\"?([0-9A-Za-z]+)").find(xml)?.groupValues?.get(1) ?: "No"
        if (enc != "No" && enc != "0") throw IllegalStateException("词典已加密，暂不支持")

        r.skipBytes(4)
        val keyBlocks = r.readLong().toInt()
        r.readLong()
        val recBlocks = r.readLong().toInt()
        val kbiLen = r.readLong().toInt()
        val kbi = ByteArray(kbiLen)
        r.readFully(kbi)

        var p = 0
        val sizes = LongArray(keyBlocks)
        repeat(keyBlocks) {
            p += 8
            sizes[it] = be(kbi, p)
            p += 8
        }

        val kbuf = ByteArrayOutputStream()
        sizes.forEach { s ->
            val raw = ByteArray(s.toInt())
            r.readFully(raw)
            kbuf.write(inflate(raw))
        }
        val kb = kbuf.toByteArray()

        p = 0
        while (p + 24 <= kb.size) {
            val start = be(kb, p + 8)
            val end = be(kb, p + 16)
            p += 24
            var q = p
            while (q + 1 < kb.size && !(kb[q].toInt() == 0 && kb[q + 1].toInt() == 0)) q += 2
            if (q + 1 >= kb.size) break
            val key = String(kb, p, q - p, Charsets.UTF_16LE)
            p = q + 2
            if (key.isNotEmpty() && end > start) map[key] = (start shl 32) or (end - start)
        }

        val info = ByteArray(recBlocks * 16)
        r.readFully(info)
        val w = RandomAccessFile(recFile, "rw")
        w.setLength(0)
        var o = 0
        repeat(recBlocks) {
            val cs = be(info, o).toInt()
            o += 16
            val raw = ByteArray(cs)
            r.readFully(raw)
            w.write(inflate(raw))
        }
        w.close()
        r.close()
        rec = RandomAccessFile(recFile, "r")
    }

    private fun inflate(raw: ByteArray): ByteArray {
        if (raw.size < 2 || (raw[0].toInt() and 0xFF) != 0x78) return raw
        return try {
            val inf = Inflater()
            inf.setInput(raw)
            val out = ByteArrayOutputStream(raw.size * 4 + 64)
            val buf = ByteArray(8192)
            while (!inf.finished()) {
                val n = inf.inflate(buf)
                if (n == 0) break
                out.write(buf, 0, n)
            }
            inf.end()
            out.toByteArray()
        } catch (e: Exception) {
            raw
        }
    }

    private fun be(b: ByteArray, o: Int): Long {
        var v = 0L
        for (i in 0 until 8) v = (v shl 8) or (b[o + i].toLong() and 0xFF)
        return v
    }

    private fun cs(): Charset = try {
        Charset.forName(charset)
    } catch (e: Exception) {
        Charsets.UTF_8
    }

    private fun plain(html: String): String {
        var s = html.replace(Regex("(?is)<(script|style)[^>]*>.*?</\\1>"), "")
        s = s.replace(Regex("(?i)<br\\s*/?>"), "\n")
        s = s.replace(Regex("(?i)</(p|div|tr|li|h[1-6]|table)>"), "\n")
        s = s.replace(Regex("<[^>]*>"), "")
        s = s.replace("&nbsp;", " ").replace("&amp;", "&").replace("&lt;", "<")
            .replace("&gt;", ">").replace("&quot;", "\"").replace("&#39;", "'")
        s = s.replace(Regex("[ \\t]+"), " ").replace(Regex("\n{3,}"), "\n\n")
        return s.trim()
    }
}

object Store {
    private fun sp(c: Context) = c.getSharedPreferences("look", Context.MODE_PRIVATE)
    fun get(c: Context, k: String, d: String) = sp(c).getString(k, d) ?: d
    fun put(c: Context, k: String, v: String) {
        sp(c).edit().putString(k, v).apply()
    }
}
EOF

cat > app/src/main/java/com/vivo/lookwidget/LookWidget.kt <<'EOF'
package com.vivo.lookwidget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class LookWidget : AppWidgetProvider() {

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        ids.forEach { m.updateAppWidget(it, build(c)) }
    }

    companion object {
        fun refresh(c: Context) {
            val m = AppWidgetManager.getInstance(c)
            val ids = m.getAppWidgetIds(ComponentName(c, LookWidget::class.java))
            ids.forEach { m.updateAppWidget(it, build(c)) }
        }

        private fun build(c: Context): RemoteViews {
            val v = RemoteViews(c.packageName, R.layout.widget_look)
            val word = Store.get(c, "word", "")
            val def = Store.get(c, "def", "")
            v.setTextViewText(R.id.w_word, if (word.isEmpty()) "点一下查词" else word)
            v.setTextViewText(R.id.w_body, if (def.isEmpty()) "在这里显示释义" else def)
            val i = Intent(c, QuickActivity::class.java)
            val p = PendingIntent.getActivity(
                c, 0, i,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            v.setOnClickPendingIntent(R.id.w_root, p)
            return v
        }
    }
}
EOF

cat > app/src/main/java/com/vivo/lookwidget/QuickActivity.kt <<'EOF'
package com.vivo.lookwidget

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.WindowManager
import android.widget.EditText
import android.widget.TextView
import java.io.File

class QuickActivity : Activity() {

    private var dict: Mdx? = null
    private lateinit var input: EditText
    private lateinit var out: TextView
    private lateinit var tip: TextView

    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        setContentView(R.layout.activity_quick)
        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE)

        input = findViewById(R.id.q_input)
        out = findViewById(R.id.q_tip)
        tip = findViewById(R.id.q_dict)
        findViewById<TextView>(R.id.q_close).setOnClickListener { finish() }
        findViewById<TextView>(R.id.q_import).setOnClickListener { pick() }

        input.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun afterTextChanged(s: Editable?) { look(s?.toString() ?: "") }
        })

        if (File(filesDir, "dict.mdx").exists()) loadDict()
        else tip.text = "还没有词典，点上方「导入」选一个 mdx"
    }

    private fun loadDict() {
        tip.text = "词典加载中…"
        Thread {
            val m = Mdx(File(filesDir, "dict.mdx"))
            m.open(File(filesDir, "records.bin"))
            runOnUiThread {
                dict = m
                tip.text = if (m.ok) "${m.title} · ${m.size()} 条" else "打不开：${m.message}"
                look(input.text.toString())
            }
        }.start()
    }

    private fun look(text: String) {
        val w = text.trim()
        if (w.isEmpty()) {
            out.text = ""
            return
        }
        val m = dict ?: return
        val d = m.query(w)
        if (d == null) {
            out.text = "没找到「$w」"
            return
        }
        out.text = d.take(1500)
        Store.put(this, "word", w)
        Store.put(this, "def", d.replace("\n", " ").take(70))
        LookWidget.refresh(this)
    }

    private fun pick() {
        val i = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        startActivityForResult(i, 7)
    }

    override fun onActivityResult(req: Int, res: Int, data: Intent?) {
        super.onActivityResult(req, res, data)
        if (req != 7 || res != RESULT_OK) return
        val uri = data?.data ?: return
        tip.text = "正在复制词典…"
        Thread {
            try {
                val f = File(filesDir, "dict.mdx")
                val ins = contentResolver.openInputStream(uri) ?: return@Thread
                ins.use { i -> f.outputStream().use { o -> i.copyTo(o) } }
                runOnUiThread { loadDict() }
            } catch (e: Exception) {
                runOnUiThread { tip.text = "导入失败：${e.message}" }
            }
        }.start()
    }
}
EOF
