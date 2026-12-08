cat > app/src/main/java/com/vivo/lookwidget/Crypto.kt <<'EOF'
package com.vivo.lookwidget

internal object Crypto {

    fun selfTest(): Boolean {
        val v = ripemd128("abc".toByteArray(Charsets.US_ASCII))
        val hex = v.joinToString("") { String.format("%02x", it.toInt() and 0xFF) }
        return hex == "c14a12199c66e4ba84636b0f69144c77"
    }

    fun decryptKeyInfo(block: ByteArray): ByteArray {
        if (block.size <= 8) throw IllegalStateException("加密块太小")
        val seed = ByteArray(8)
        System.arraycopy(block, 4, seed, 0, 4)
        seed[4] = 0x95.toByte()
        seed[5] = 0x36.toByte()
        val key = ripemd128(seed)
        val data = ByteArray(block.size - 8)
        System.arraycopy(block, 8, data, 0, data.size)
        return fastDecrypt(data, key)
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

            var a = h0; var b = h1; var c = h2; var d = h3
            var aa = h0; var bb = h1; var cc = h2; var dd = h3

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
                a = d; d = c; c = b; b = tl

                val tr = rol(aa + fr + x[RR[j]] + KR[k], SR[j])
                aa = dd; dd = cc; cc = bb; bb = tr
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

python3 - <<'PY'
import pathlib, sys

p = pathlib.Path('app/src/main/java/com/vivo/lookwidget/Mdx.kt')
s = p.read_text(encoding='utf-8')

old1 = r'''        val enc = Regex("Encrypted=\"?\\s*([0-9A-Za-z]+)").find(xml)?.groupValues?.get(1) ?: "No"
        if (enc != "No" && enc != "0" && enc != "no") {
            throw IllegalStateException("词典已加密(Encrypted=$enc)")
        }'''

new1 = r'''        if (!Crypto.selfTest()) throw IllegalStateException("解密模块自检失败")
        val encStr = Regex("Encrypted=\"?\\s*([0-9A-Za-z]+)").find(xml)?.groupValues?.get(1) ?: "No"
        val encrypted = when {
            encStr.equals("No", true) -> 0
            encStr.equals("Yes", true) -> 1
            else -> encStr.removePrefix("0x").removePrefix("0X").toIntOrNull(16) ?: 0
        }
        if (encrypted and 1 != 0) {
            throw IllegalStateException("词典记录块需注册码加密，无法解开")
        }'''

if old1 not in s:
    print('补丁1定位失败')
    sys.exit(1)
s = s.replace(old1, new1, 1)

old2 = '''        val kiComp = ByteArray(kiLen.toInt())
        r.readFully(kiComp)
        val ki = unzip(kiComp)'''

new2 = '''        val kiComp = ByteArray(kiLen.toInt())
        r.readFully(kiComp)
        val ki = if (encrypted and 2 != 0) {
            val d = Crypto.decryptKeyInfo(kiComp)
            if (d.size > 2 && (d[0].toInt() and 0xFF) == 0x78) inflate(d) else unzip(kiComp)
        } else {
            unzip(kiComp)
        }'''

if old2 not in s:
    print('补丁2定位失败')
    sys.exit(1)
s = s.replace(old2, new2, 1)

p.write_text(s, encoding='utf-8')
print('mdx 解密已接入')
PY
