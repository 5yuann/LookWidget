cat > app/src/main/java/com/vivo/lookwidget/Crypto.kt <<'EOF'
package com.vivo.lookwidget

internal object Crypto {

    fun selfTest(): Boolean {
        val v = ripemd128("abc".toByteArray(Charsets.US_ASCII))
        val hex = v.joinToString("") { String.format("%02x", it.toInt() and 0xFF) }
        return hex == "c14a12199c66e4ba84636b0f69144c77"
    }

    fun candidates(block: ByteArray): List<ByteArray> {
        if (block.size <= 8) throw IllegalStateException("加密块太小")
        val a = block[4]
        val b = block[5]
        val c = block[6]
        val d = block[7]
        val four = byteArrayOf(a, b, c, d)
        val seeds = listOf(
            four + byteArrayOf(0x95.toByte(), 0x36),
            four + byteArrayOf(0x95.toByte(), 0x36, 0x00, 0x00),
            four + byteArrayOf(0x36, 0x95.toByte()),
            four + byteArrayOf(0x95.toByte(), 0x36, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00),
            four
        )
        val payload = block.copyOfRange(8, block.size)
        return seeds.map { fastDecrypt(payload.copyOf(), ripemd128(it)) }
    }

    private fun fastDecrypt(data: ByteArray, key: ByteArray): ByteArray {
        val b = data.copyOf()
        var prev = 0x36
        for (i in b.indices) {
            val cur = b[i].toInt() and 0xFF
            var t = ((cur shr 4) or (cur shl 4)) and 0xFF
            t = t xor prev xor (i and 0xFF) xor (key[i % key.size].toInt() and 0xFF)
            prev = cur
            b[i] = t.toByte()
        }
        return b
    }

    private val RL = intArrayOf(
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
        7, 4, 13, 1, 10, 6, 15, 3, 12, 0, 9, 5, 2, 14, 11, 8,
        3, 10, 14, 4, 9, 15, 8, 1, 2, 7, 0, 6, 13, 11, 5, 12,
        1, 9, 11, 10, 0, 8, 12, 4, 13, 3, 7, 15, 14, 5, 6, 2
    )
    private val RR = intArrayOf(
        5, 14, 7, 0, 9, 2, 11, 4, 13, 6, 15, 8, 1, 10, 3, 12,
        6, 11, 3, 7, 0, 13, 5, 10, 14, 15, 8, 12, 4, 9, 1, 2,
        15, 5, 1, 3, 7, 14, 6, 9, 11, 8, 12, 2, 10, 0, 4, 13,
        8, 6, 4, 1, 3, 11, 15, 0, 5, 12, 2, 13, 9, 7, 10, 14
    )
    private val SL = intArrayOf(
        11, 14, 15, 12, 5, 8, 7, 9, 11, 13, 14, 15, 6, 7, 9, 8,
        7, 6, 8, 13, 11, 9, 7, 15, 7, 12, 15, 9, 11, 7, 13, 12,
        11, 13, 6, 7, 14, 9, 13, 15, 14, 8, 13, 6, 5, 12, 7, 5,
        11, 12, 14, 15, 14, 15, 9, 8, 9, 14, 5, 6, 8, 6, 5, 12
    )
    private val SR = intArrayOf(
        8, 9, 9, 11, 13, 15, 15, 5, 7, 7, 8, 11, 14, 14, 12, 6,
        9, 13, 15, 7, 12, 8, 9, 11, 7, 7, 12, 7, 6, 15, 13, 11,
        9, 7, 15, 11, 8, 6, 6, 14, 12, 13, 5, 14, 13, 13, 7, 5,
        15, 5, 8, 11, 14, 14, 6, 14, 6, 9, 12, 9, 12, 5, 15, 8
    )
    private val KL = intArrayOf(0x00000000, 0x5A827999, 0x6ED9EBA1, 0x8F1BBCDC.toInt())
    private val KR = intArrayOf(0x50A28BE6, 0x5C4DD124, 0x6D703EF3, 0x00000000)

    private fun f1(x: Int, y: Int, z: Int) = x xor y xor z
    private fun f2(x: Int, y: Int, z: Int) = (x and y) or (x.inv() and z)
    private fun f3(x: Int, y: Int, z: Int) = (x or y.inv()) xor z
    private fun f4(x: Int, y: Int, z: Int) = (x and z) or (y and z.inv())

    private fun rol(x: Int, n: Int) = (x shl n) or (x ushr (32 - n))

    fun ripemd128(msg: ByteArray): ByteArray {
        val padded = ByteArray(((msg.size + 8) / 64 + 1) * 64)
        System.arraycopy(msg, 0, padded, 0, msg.size)
        padded[msg.size] = 0x80.toByte()
        val ml = msg.size.toLong() * 8
        for (i in 0 until 8) {
            padded[padded.size - 8 + i] = ((ml ushr (8 * i)) and 0xFF).toByte()
        }

        var h0 = 0x67452301
        var h1 = 0xEFCDAB89.toInt()
        var h2 = 0x98BADCFE.toInt()
        var h3 = 0x10325476

        val x = IntArray(16)
        var off = 0
        while (off < padded.size) {
            for (i in 0 until 16) {
                val o = off + i * 4
                x[i] = (padded[o].toInt() and 0xFF) or
                        ((padded[o + 1].toInt() and 0xFF) shl 8) or
                        ((padded[o + 2].toInt() and 0xFF) shl 16) or
                        ((padded[o + 3].toInt() and 0xFF) shl 24)
            }
            off += 64

            var a = h0
            var b = h1
            var c = h2
            var d = h3
            var aa = h0
            var bb = h1
            var cc = h2
            var dd = h3

            for (j in 0 until 64) {
                val k = j / 16
                val fl = when (k) {
                    0 -> f1(b, c, d)
                    1 -> f2(b, c, d)
                    2 -> f3(b, c, d)
                    else -> f4(b, c, d)
                }
                val fr = when (k) {
                    0 -> f4(bb, cc, dd)
                    1 -> f3(bb, cc, dd)
                    2 -> f2(bb, cc, dd)
                    else -> f1(bb, cc, dd)
                }
                val tl = rol(a + fl + x[RL[j]] + KL[k], SL[j])
                a = d
                d = c
                c = b
                b = tl

                val tr = rol(aa + fr + x[RR[j]] + KR[k], SR[j])
                aa = dd
                dd = cc
                cc = bb
                bb = tr
            }

            val t = h1 + c + dd
            h1 = h2 + d + aa
            h2 = h3 + a + bb
            h3 = h0 + b + cc
            h0 = t
        }

        val out = ByteArray(16)
        val hs = intArrayOf(h0, h1, h2, h3)
        for (i in 0 until 4) {
            out[i * 4] = (hs[i] and 0xFF).toByte()
            out[i * 4 + 1] = ((hs[i] ushr 8) and 0xFF).toByte()
            out[i * 4 + 2] = ((hs[i] ushr 16) and 0xFF).toByte()
            out[i * 4 + 3] = ((hs[i] ushr 24) and 0xFF).toByte()
        }
        return out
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
        if (size < 128) throw IllegalStateException("文件太小")

        val headerLen = readIntBE(r)
        if (headerLen <= 0 || headerLen > size - 16) {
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
        readLongBE(r)
        val kiDecomp = readLongBE(r)
        val kiLen = readLongBE(r)
        val kbLen = readLongBE(r)
        r.skipBytes(4)

        if (blocks <= 0 || blocks > 200000) throw IllegalStateException("块数异常 $blocks")
        if (kiLen <= 0 || kiLen > size) throw IllegalStateException("索引长度异常 $kiLen")

        val kiComp = ByteArray(kiLen.toInt())
        r.readFully(kiComp)

        var kbi: ByteArray? = null
        var info = ArrayList<LongArray>()
        var note = ""

        if (enc and 2 != 0) {
            for ((i, c) in Crypto.candidates(kiComp).withIndex()) {
                val d = try {
                    inflate(c)
                } catch (e: Throwable) {
                    note += "c${i + 1}解压失败 "
                    continue
                }
                val cand = parseInfo(d, blocks)
                if (cand.isNotEmpty()) {
                    kbi = d
                    info = cand
                    break
                }
                note += "c${i + 1}长${d.size} "
            }
        } else {
            val d = unzip(kiComp)
            kbi = d
            info = parseInfo(d, blocks)
        }

        if (info.isEmpty()) {
            val kb = kbi
            val head16 = if (kb != null) hex(kb, 24) else "无"
            throw IllegalStateException("索引解析为空 $note 头 $head16")
        }

        val keys = ArrayList<Long>()
        val words = ArrayList<String>()
        for (b in info) {
            val cs = b[0].toInt()
            if (cs <= 0 || cs > size) throw IllegalStateException("key 块长度异常 $cs")
            val raw = ByteArray(cs)
            r.readFully(raw)
            val kb = unzip(raw)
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
        if (rbiLen <= 0 || rbiLen > size) throw IllegalStateException("record 索引长度异常 $rbiLen")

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
            if (cs <= 0 || cs > size) throw IllegalStateException("record 块长度异常 $cs")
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

    private fun parseInfo(b: ByteArray, blocks: Long): ArrayList<LongArray> {
        val out = ArrayList<LongArray>()
        var p = 0
        var guard = 0
        while (out.size < blocks && p + 12 <= b.size && guard < 500000) {
            guard++
            p += 8
            if (p + 2 > b.size) break
            val hs = readShortBE(b, p)
            p += 2
            p += (hs + 1) * 2
            if (p + 2 > b.size) break
            val ts = readShortBE(b, p)
            p += 2
            p += (ts + 1) * 2
            if (p + 16 > b.size) break
            val cs = readLong(b, p)
            p += 8
            val ds = readLong(b, p)
            p += 8
            out.add(longArrayOf(cs, ds))
        }
        return out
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

    private fun hex(b: ByteArray, n: Int): String {
        val sb = StringBuilder()
        var i = 0
        while (i < n && i < b.size) {
            sb.append(String.format("%02X", b[i].toInt() and 0xFF))
            i++
        }
        return sb.toString()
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
