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
    private lateinit var dictInfo: TextView
    private lateinit var vWords: TextView
    private lateinit var vTime: TextView
    private lateinit var vLen: TextView
    private lateinit var vState: TextView

    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        setContentView(R.layout.activity_quick)
        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE)

        input = findViewById(R.id.q_input)
        out = findViewById(R.id.q_tip)
        dictInfo = findViewById(R.id.q_dict)
        vWords = findViewById(R.id.s_words)
        vTime = findViewById(R.id.s_time)
        vLen = findViewById(R.id.s_len)
        vState = findViewById(R.id.s_state)

        findViewById<TextView>(R.id.q_back).setOnClickListener { finish() }
        findViewById<TextView>(R.id.q_clear).setOnClickListener {
            input.setText("")
            out.text = ""
            vTime.text = "—"
            vLen.text = "—"
            if (dict?.ok == true) vState.text = "就绪"
        }
        findViewById<TextView>(R.id.q_import).setOnClickListener { pick() }

        input.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun afterTextChanged(s: Editable?) { look(s?.toString() ?: "") }
        })

        if (File(filesDir, "dict.mdx").exists()) loadDict()
        else {
            dictInfo.text = "未导入词典"
            vState.text = "待导入"
        }
    }

    private fun loadDict() {
        dictInfo.text = "词典加载中…"
        Thread {
            val m = Mdx(File(filesDir, "dict.mdx"))
            m.open(File(filesDir, "records.bin"))
            runOnUiThread {
                dict = m
                if (m.ok) {
                    dictInfo.text = m.title
                    vWords.text = num(m.size())
                    vState.text = "就绪"
                    look(input.text.toString())
                } else {
                    dictInfo.text = "打不开"
                    out.text = m.message
                    vState.text = "失败"
                }
            }
        }.start()
    }

    private fun look(text: String) {
        val w = text.trim()
        if (w.isEmpty()) {
            out.text = ""
            vTime.text = "—"
            vLen.text = "—"
            if (dict?.ok == true) vState.text = "就绪"
            return
        }
        val m = dict ?: return
        val t0 = System.nanoTime()
        val d = m.query(w)
        vTime.text = ((System.nanoTime() - t0) / 1000000).toString()
        if (d == null) {
            out.text = "没有找到「$w」"
            vLen.text = "0"
            vState.text = "未命中"
            return
        }
        out.text = d.take(4000)
        vLen.text = num(d.length)
        vState.text = "命中"
        Store.put(this, "word", w)
        Store.put(this, "def", d.replace("\n", " ").take(70))
        LookWidget.refresh(this)
    }

    private fun num(n: Int): String = if (n >= 10000) {
        String.format("%.1f万", n / 10000.0)
    } else {
        n.toString()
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
        dictInfo.text = "正在复制词典…"
        Thread {
            try {
                val f = File(filesDir, "dict.mdx")
                val ins = contentResolver.openInputStream(uri) ?: return@Thread
                ins.use { i -> f.outputStream().use { o -> i.copyTo(o) } }
                runOnUiThread { loadDict() }
            } catch (e: Exception) {
                runOnUiThread { dictInfo.text = "导入失败：${e.message}" }
            }
        }.start()
    }
}
EOF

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
            if (!ok) message = "读到 0 条词条"
        } catch (e: Throwable) {
            ok = false
            message = e.message ?: "解析失败"
        }
    }

    fun size() = map.size

    fun query(word: String): String? {
        val list = arrayOf(
            word,
            word.lowercase(),
            word.replaceFirstChar { it.uppercase() },
            word.uppercase()
        )
        for (k in list) {
            val v = map[k] ?: continue
            val s = read(v)
            if (s.isNotBlank()) return s
        }
        return null
    }

    private fun read(v: Long): String {
        val start = v ushr 24
        val len = (v and 0xFFFFFF).toInt()
        if (len <= 0) return ""
        val b = ByteArray(len)
        val rf = rec ?: return ""
        rf.seek(start)
        rf.readFully(b)
        return plain(String(b, cs()))
    }

    private fun parse(recFile: File) {
        val r = RandomAccessFile(file, "r")
        val size = r.length()
        if (size < 1024) throw IllegalStateException("文件太小")

        val headerLen = readIntBE(r)
        if (headerLen <= 0 || headerLen > size - 64) {
            throw IllegalStateException("头长度异常 $headerLen")
        }
        val head = ByteArray(headerLen)
        r.readFully(head)
        val xml = String(head, Charsets.UTF_16LE)
        if (!xml.contains("Dictionary", true)) throw IllegalStateException("不是 mdx 文件")

        Regex("<Title>([^<]*)</Title>").find(xml)?.let {
            if (it.groupValues[1].isNotBlank()) title = it.groupValues[1]
        }
        if (title == file.nameWithoutExtension) {
            Regex("\\bTitle=\"([^\"]*)\"").find(xml)?.let {
                if (it.groupValues[1].isNotBlank()) title = it.groupValues[1]
            }
        }
        Regex("Encoding=\"([^\"]+)\"").find(xml)?.let { charset = it.groupValues[1] }

        val ver = Regex("GeneratedByEngineVersion=\"([0-9.]+)\"").find(xml)
            ?.groupValues?.get(1)?.toDoubleOrNull() ?: 2.0
        if (ver < 2.0) throw IllegalStateException("$ver 版，需转成 2.0")

        val encStr = Regex("Encrypted=\"?\\s*([0-9A-Za-z]+)").find(xml)?.groupValues?.get(1) ?: "No"
        val enc = when {
            encStr.equals("No", true) -> 0
            encStr.equals("Yes", true) -> 1
            else -> encStr.removePrefix("0x").removePrefix("0X").toIntOrNull(16) ?: 0
        }
        if (enc and 1 != 0) throw IllegalStateException("记录块需注册码")

        r.skipBytes(4)
        val blocks = readLongBE(r)
        val entries = readLongBE(r)
        readLongBE(r)
        val kiLen = readLongBE(r)
        readLongBE(r)
        r.skipBytes(4)

        if (blocks <= 0 || blocks > 500000) throw IllegalStateException("块数异常 $blocks")
        if (entries <= 0) throw IllegalStateException("词条数异常 $entries")
        if (kiLen <= 0 || kiLen > size) throw IllegalStateException("索引长度异常 $kiLen")

        r.skipBytes(kiLen.toInt())
        val keyStart = r.filePointer

        val words = ArrayList<String>(entries.toInt().coerceAtMost(800000))
        val offs = ArrayList<Long>(entries.toInt().coerceAtMost(800000))
        var pos = keyStart
        var count = 0
        val h8 = ByteArray(8)
        val feed = ByteArray(65536)
        val buf = ByteArray(65536)

        while (pos + 9 < size) {
            r.seek(pos)
            r.readFully(h8)
            val info = (h8[0].toInt() and 0xFF) or ((h8[1].toInt() and 0xFF) shl 8) or
                    ((h8[2].toInt() and 0xFF) shl 16) or ((h8[3].toInt() and 0xFF) shl 24)
            if ((info and 0xF) != 2 || ((info shr 4) and 0xF) != 0) break

            val dataPos = pos + 8
            var fed = 0L
            val inf = Inflater()
            val bo = ByteArrayOutputStream(1 shl 16)
            var good = true

            try {
                while (true) {
                    if (inf.needsInput()) {
                        val left = size - dataPos - fed
                        if (left <= 0) {
                            good = false
                            break
                        }
                        val n = minOf(left, 65536L).toInt()
                        r.seek(dataPos + fed)
                        r.readFully(feed, 0, n)
                        fed += n
                        inf.setInput(feed, 0, n)
                    }
                    val n = inf.inflate(buf)
                    if (n > 0) bo.write(buf, 0, n)
                    if (inf.finished()) break
                    if (n == 0 && inf.needsDictionary()) {
                        good = false
                        break
                    }
                }
            } catch (e: Throwable) {
                good = false
            }

            var used = 0L
            if (good && inf.finished()) used = fed - inf.remaining
            inf.end()
            if (used <= 0) break

            splitBlock(bo.toByteArray(), offs, words)
            pos = dataPos + used
            count++
            if (count > blocks + 8) break
        }

        if (words.isEmpty()) throw IllegalStateException("没有读到词条 块数 $count")

        var recPos = -1L
        val pbuf = ByteArray(65536)
        val maxProbe = minOf(pos + 65536, size - 40)
        var pp = pos
        while (pp + 40 <= maxProbe && recPos < 0) {
            val n = minOf(maxProbe - pp, 65536L).toInt()
            r.seek(pp)
            r.readFully(pbuf, 0, n)
            var i = 0
            while (i + 40 <= n) {
                if (readLong(pbuf, i + 8) == entries) {
                    val c = readLong(pbuf, i)
                    if (c in 1..500000) {
                        recPos = pp + i
                        break
                    }
                }
                i++
            }
            pp += n - 40
        }
        if (recPos < 0) throw IllegalStateException("找不到释义段 块数 $count 位置 $pos")

        r.seek(recPos)
        readLongBE(r)
        readLongBE(r)
        val rbiBytes = readLongBE(r)
        readLongBE(r)
        val rbiStart = recPos + 32
        if (rbiBytes <= 0 || rbiStart + rbiBytes > size) {
            throw IllegalStateException("释义索引长度异常 $rbiBytes")
        }

        r.seek(rbiStart)
        val rbiRaw = ByteArray(rbiBytes.toInt())
        r.readFully(rbiRaw)

        val rbi = if (rbiRaw.size > 8 &&
            (rbiRaw[0].toInt() and 0xFF) == 0x02 &&
            (rbiRaw[1].toInt() and 0xFF) == 0x00 &&
            (rbiRaw[2].toInt() and 0xFF) == 0x00 &&
            (rbiRaw[3].toInt() and 0xFF) == 0x00
        ) {
            inflate(rbiRaw.copyOfRange(8, rbiRaw.size))
        } else {
            rbiRaw
        }

        val rInfo = ArrayList<LongArray>()
        var o = 0
        while (o + 16 <= rbi.size) {
            rInfo.add(longArrayOf(readLong(rbi, o), readLong(rbi, o + 8)))
            o += 16
        }
        if (rInfo.isEmpty()) throw IllegalStateException("释义索引为空")

        val recStart = rbiStart + rbiBytes
        val w = RandomAccessFile(recFile, "rw")
        w.setLength(0)
        var p2 = recStart
        var done = 0
        for (b in rInfo) {
            val cs = b[0].toInt()
            if (cs <= 0 || p2 + cs > size) break
            r.seek(p2)
            val raw = ByteArray(cs)
            r.readFully(raw)
            w.write(unzip(raw))
            p2 += cs
            done++
        }
        val total = w.length()
        w.close()
        r.close()
        if (total <= 0) throw IllegalStateException("释义数据为空 块数 $done/${rInfo.size}")

        for (i in offs.indices) {
            val off = offs[i]
            val end = if (i + 1 < offs.size) offs[i + 1] else total
            val len = end - off
            if (off < 0 || len <= 0 || len > 0xFFFFFF || off > (1L shl 39)) continue
            map[words[i]] = (off shl 24) or len
        }
        rec = RandomAccessFile(recFile, "r")
    }

    private fun splitBlock(kb: ByteArray, offs: ArrayList<Long>, words: ArrayList<String>) {
        var q = 0
        while (q + 8 < kb.size) {
            val off = readLong(kb, q)
            q += 8
            var e = q
            while (e + 1 < kb.size && !(kb[e].toInt() == 0 && kb[e + 1].toInt() == 0)) e += 2
            if (e + 1 >= kb.size) break
            val k = String(kb, q, e - q, Charsets.UTF_16LE)
            q = e + 2
            if (k.isNotEmpty()) {
                offs.add(off)
                words.add(k)
            }
        }
    }

    private fun unzip(b: ByteArray): ByteArray {
        if (b.size < 9) throw IllegalStateException("数据块太小")
        val info = (b[0].toInt() and 0xFF) or ((b[1].toInt() and 0xFF) shl 8) or
                ((b[2].toInt() and 0xFF) shl 16) or ((b[3].toInt() and 0xFF) shl 24)
        val comp = info and 0xF
        if ((info shr 4) and 0xF != 0) throw IllegalStateException("数据块已加密")
        val data = b.copyOfRange(8, b.size)
        return when (comp) {
            0 -> data
            2 -> inflate(data)
            1 -> throw IllegalStateException("LZO 压缩")
            else -> throw IllegalStateException("未知压缩 $comp")
        }
    }

    private fun inflate(raw: ByteArray): ByteArray {
        val inf = Inflater()
        inf.setInput(raw)
        val out = ByteArrayOutputStream(raw.size * 4 + 64)
        val buf = ByteArray(8192)
        try {
            while (!inf.finished()) {
                val n = inf.inflate(buf)
                if (n == 0) {
                    if (inf.needsInput() || inf.needsDictionary()) break
                    continue
                }
                out.write(buf, 0, n)
            }
        } finally {
            inf.end()
        }
        return out.toByteArray()
    }

    private fun readIntBE(r: RandomAccessFile): Int {
        val b = ByteArray(4)
        r.readFully(b)
        return ((b[0].toInt() and 0xFF) shl 24) or ((b[1].toInt() and 0xFF) shl 16) or
                ((b[2].toInt() and 0xFF) shl 8) or (b[3].toInt() and 0xFF)
    }

    private fun readLongBE(r: RandomAccessFile): Long {
        val b = ByteArray(8)
        r.readFully(b)
        return readLong(b, 0)
    }

    private fun readLong(b: ByteArray, o: Int): Long {
        var v = 0L
        for (i in 0 until 8) v = (v shl 8) or (b[o + i].toLong() and 0xFF)
        return v
    }

    private fun cs(): Charset = try {
        when (charset.uppercase()) {
            "UTF-16", "UTF16", "UTF-16LE" -> Charsets.UTF_16LE
            "GBK", "GB2312", "GB18030" -> Charset.forName("GBK")
            "BIG5", "BIG-5" -> Charset.forName("Big5")
            else -> Charsets.UTF_8
        }
    } catch (e: Exception) {
        Charsets.UTF_8
    }

    private fun plain(html: String): String {
        var s = html.replace(Regex("(?is)<(script|style)[^>]*>.*?</\\1>"), "")
        s = s.replace(Regex("(?i)<br\\s*/?>"), "\n")
        s = s.replace(Regex("(?i)</(p|div|tr|li|h[1-6]|table|dd|dt)>"), "\n")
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
