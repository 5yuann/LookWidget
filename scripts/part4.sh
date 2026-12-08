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
        if (size < 128) throw IllegalStateException("文件太小，不是 mdx")

        val headerLen = readIntBE(r)
        if (headerLen <= 0 || headerLen > size - 16) {
            throw IllegalStateException("文件头长度异常($headerLen)，可能不是词典文件")
        }
        val head = ByteArray(headerLen)
        r.readFully(head)
        val xml = String(head, Charsets.UTF_16LE)
        if (!xml.contains("Dictionary", true)) throw IllegalStateException("不是 mdx 词典文件")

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
        val enc = Regex("Encrypted=\"?\\s*([0-9A-Za-z]+)").find(xml)?.groupValues?.get(1) ?: "No"
        if (enc != "No" && enc != "0" && enc != "no") {
            throw IllegalStateException("词典已加密(Encrypted=$enc)")
        }
        if (ver < 2.0) {
            throw IllegalStateException("这是 ${ver} 版格式，请先转成 2.0 版")
        }

        r.skipBytes(4)

        val blocks = readLongBE(r)
        readLongBE(r)
        readLongBE(r)
        val kiLen = readLongBE(r)
        val kbLen = readLongBE(r)
        r.skipBytes(4)

        if (blocks <= 0 || blocks > 200000) throw IllegalStateException("块数异常($blocks)")
        if (kiLen <= 0 || kiLen > size) throw IllegalStateException("key 索引长度异常($kiLen)")

        val kiComp = ByteArray(kiLen.toInt())
        r.readFully(kiComp)
        val ki = unzip(kiComp)

        val info = ArrayList<LongArray>()
        var p = 0
        while (info.size < blocks && p + 10 <= ki.size) {
            p += 8
            val hs = readShortBE(ki, p); p += 2
            p += (hs + 1) * 2
            if (p + 2 > ki.size) break
            val ts = readShortBE(ki, p); p += 2
            p += (ts + 1) * 2
            if (p + 16 > ki.size) break
            val cs = readLong(ki, p); p += 8
            val ds = readLong(ki, p); p += 8
            info.add(longArrayOf(cs, ds))
        }
        if (info.isEmpty()) throw IllegalStateException("key 索引为空")

        val keys = ArrayList<Long>()
        val words = ArrayList<String>()
        for (b in info) {
            val cs = b[0].toInt()
            if (cs <= 0 || cs > kbLen) throw IllegalStateException("key 块长度异常($cs)")
            val raw = ByteArray(cs)
            r.readFully(raw)
            val kb = unzip(raw)
            var q = 0
            while (q + 8 < kb.size) {
                val off = readLong(kb, q); q += 8
                var e = q
                while (e + 1 < kb.size && !(kb[e].toInt() == 0 && kb[e + 1].toInt() == 0)) e += 2
                if (e + 1 >= kb.size) break
                val k = String(kb, q, e - q, Charsets.UTF_16LE)
                q = e + 2
                if (k.isNotEmpty()) {
                    keys.add(off)
                    words.add(k)
                }
            }
        }
        if (keys.isEmpty()) throw IllegalStateException("没有读到词条")

        val rbCount = readLongBE(r)
        readLongBE(r)
        val rbiLen = readLongBE(r)
        val rbLen = readLongBE(r)
        if (rbiLen <= 0 || rbiLen > size) throw IllegalStateException("record 索引长度异常($rbiLen)")

        val rbiComp = ByteArray(rbiLen.toInt())
        r.readFully(rbiComp)
        val rbi = unzip(rbiComp)
        val rInfo = ArrayList<LongArray>()
        var o = 0
        while (rInfo.size < rbCount && o + 16 <= rbi.size) {
            rInfo.add(longArrayOf(readLong(rbi, o), readLong(rbi, o + 8)))
            o += 16
        }
        if (rInfo.isEmpty()) throw IllegalStateException("record 索引为空")

        val w = RandomAccessFile(recFile, "rw")
        w.setLength(0)
        for (b in rInfo) {
            val cs = b[0].toInt()
            if (cs <= 0 || cs > rbLen) throw IllegalStateException("record 块长度异常($cs)")
            val raw = ByteArray(cs)
            r.readFully(raw)
            w.write(unzip(raw))
        }
        val total = w.length()
        w.close()
        r.close()

        for (i in keys.indices) {
            val off = keys[i]
            val end = if (i + 1 < keys.size) keys[i + 1] else total
            val len = end - off
            if (off < 0 || len <= 0 || len > 0xFFFFFF || off > (1L shl 39)) continue
            map[words[i]] = (off shl 24) or len
        }
        rec = RandomAccessFile(recFile, "r")
    }

    private fun unzip(b: ByteArray): ByteArray {
        if (b.size < 9) throw IllegalStateException("数据块太小")
        val info = (b[0].toInt() and 0xFF) or ((b[1].toInt() and 0xFF) shl 8) or
                ((b[2].toInt() and 0xFF) shl 16) or ((b[3].toInt() and 0xFF) shl 24)
        val comp = info and 0xF
        val encM = (info shr 4) and 0xF
        if (encM != 0) throw IllegalStateException("数据块已加密")
        val data = b.copyOfRange(8, b.size)
        return when (comp) {
            0 -> data
            2 -> inflate(data)
            1 -> throw IllegalStateException("LZO 压缩，暂不支持")
            else -> throw IllegalStateException("未知压缩方式($comp)")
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

    private fun readShortBE(b: ByteArray, o: Int): Int =
        ((b[o].toInt() and 0xFF) shl 8) or (b[o + 1].toInt() and 0xFF)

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

python3 - <<'PY'
import re, pathlib
p = pathlib.Path('app/src/main/AndroidManifest.xml')
s = p.read_text(encoding='utf-8')
if 'android:icon=' not in s:
    s = s.replace('android:label="@string/app_name"',
                  'android:label="@string/app_name"\n        android:icon="@mipmap/ic_launcher"', 1)
    p.write_text(s, encoding='utf-8')
print('icon ok')
PY
