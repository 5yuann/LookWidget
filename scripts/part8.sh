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
尝试{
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
        readLongBE(r)
        readLongBE(r)
        val kiLen = readLongBE(r)
        readLongBE(r)
        r.skipBytes(4)

        if (blocks <= 0 || blocks > 500000) throw IllegalStateException("块数异常 $blocks")
        if (kiLen <= 0 || kiLen > size) throw IllegalStateException("索引长度异常 $kiLen")

        r.skipBytes(kiLen.toInt())
        val keyStart = r.filePointer
        if (keyStart <= 0 || keyStart >= size) throw IllegalStateException("块区位置异常 $keyStart")

        val words = ArrayList<String>()
        val offs = ArrayList<Long>()
        var pos = keyStart
        var count = 0L
        val h8 = ByteArray(8)
        val feed = ByteArray(65536)
        val buf = ByteArray(65536)

        while (count < blocks && pos + 9 < size) {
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
inf.setInput(feed，0，n)
                    }
val n=inf.充盈(buf)
if(n>0)bo.write(buf，0，n)
if(inf.finished())断裂
if(n==0&&inf.needsDictionary()){
好=假
打破
                    }
                }
}catch(e：可投掷){
好=假
            }

var used=0L
if(good&&inf.finished()){
used=feed-inf.emaining
            }
inf.end()
if(使用<=0)中断

SplitBlock(bo.toByteArray()，offs，words)
POS=dataPos+used
数数++
        }

if(words.isEmpty())抛出IllegalStateException("没有读到词条块区$KeyStart块数$数数")

val keyEnd=pos
r.seek(keyEnd)
if(keyEnd+40>size)抛出IllegalStateException("记录段越界$keyEnd")

Val rbCount=readLongBE(r)
阅读长时间
Val rbiLen=readLongBE(r)
阅读长时间
if(rbCount<=0||rbCount>500000)抛出IllegalStateException("记录块数异常$rbCount“”)
if(rbiLen<=0||keyEnd+32+rbiLen>size)抛出IllegalStateException("记录索引长度异常$rbiLen")

Val rbiComp=ByteArray(rbiLen.toInt())
r.readFully(rbiComp)
Val rbi=解压(rbiComp)
if(rbi.size<16||rbi.size%16！=0)抛出IllegalStateException("记录索引损坏${rbi.size}")

值rInfo=ArrayList<LongArray> (如果没有,请选择"长数组"
var o=0
虽然(或+16<=rbi.size){
林福。add(longArrayOf(readLong(rbi，o)，readLong(rbi，o+8))
            o += 16
        }

Val recStart=keyEnd+32+rbiLen
Val w=RandomAccessFile(recFile，"rw")
w.setLength(0)
var p2=recStart
for(rinfo中的b){
Val cs=b[0].toInt()
if(cs<=0||p2+cs>size)中断
r.seek(p2)
Val raw=ByteArray(cs)
r.readFullly(原始) 没有任何其他
写下了原始的
            p2 += cs
        }
Val total=w.length()
w.close()
r.close()
if(total<=0)抛出IllegalStateException("释义数据为空")

for(i in offs.indices){
Val off=off[i]
Val end=if(i+1<offsize)off[i+1]否则总计
Val len=结束-关闭
if(off<0||len<=0||len>0xFFFFFF||off>(1L shl39))继续
map[words[i]]=(off shl24)或len
        }
Rec=RandomAccessFile(recFile，"r")
    }

私用乐趣SplitBlock(kb:ByteArray，off:ArrayList<Long>，word:ArrayList<String>){
var q=0
而(q+8<kb.size){
Val off=readLong(kb，q)
            q += 8
var e=q
while(e+1<kb.大小&&！(kb[e].toInt()==0&&kb[e+1].toInt()==0)e+=2
if(e+1>=kb.size)break
Val k=字符串(kb，q，e-q，Charsets.UTF_16LE)
            q = e + 2
if(k.isNotEmpty()){
                offs.add(off)
                words.add(k)
            }
        }
    }

    private fun unzip(b: ByteArray): ByteArray {
if(b.size<9)抛出IllegalStateException("数据块太小")
Val info=(b[0]。toInt()和0xFF)或((b[1].toInt()和0xFF)shl8)或
((b[2].toInt()和0xFF)shl16)或((b[3].toInt()和0xFF)shl24)
Val comp=info和0xF
if((info shr4)和0xF！=0)抛出IllegalStateException("数据块已加密")
Val数据=b.copyOfRange(8，b.size)
返回时间(comp){
0->数据
2->充气(数据)
1->抛出IllegalStateException("LZO压缩")
其他->抛出IllegalStateException("未知压缩$电脑")
        }
    }

私人趣味膨胀(原始：ByteArray)：ByteArray{
Val inf=膨胀机()
没有任何的果.
Val out=ByteArrayOutputStream(raw.size*4+64)
值buf=ByteArray(8192) 没有任何一个字符串.
尝试
while(！inf.finished()){
val n=inf.充盈(buf)
                if (n == 0) {
if(inf.needsInput()||inf.needsDictionary())中断
继续
                }
没有任何的.
            }
}最后{
inf.end()
        }
返回一个ByteArray
"GBK"，"GB2312"，"GB18030"->字符集.forname("GBK")

私有fun readIntBE(r:RandomAccessFile)：Int{
        val b = ByteArray(4)
r.readFully(b)
返回((b[0].toInt()和0xFF)shl24)或((b[1].toInt()和0xFF)shl16)或
((b[2].toInt()和0xFF)shl8)或(b[3].toInt()和0xFF)
    }

私人趣味阅读LongBE(r:RandomAccessFile)：Long{
        val b = ByteArray(8)
r.readFully(b)
返回readLong(b，0)
    }

私人趣味阅读Long(b:ByteArray，o:Int)：Long{
        var v = 0L
对于(i在0到8之间)v=(v shl8)或(b[o+i].toLong()和0xFF)
返回v
    }

私人fun cs()：字符集=try{
when(charset.upercase()){
"UTF-16"，"UTF16"，"UTF-16LE"->字符集.UTF_16LE
"GBK"，"GB2312"，"GB18030"->字符集.forname("GBK")
"BIG5"，"BIG-5"->Charset.forName("Big5")
其他-> 字符串.UTF_8
        }
}捕获(e：异常){
Charsets.UTF_8
    }

private fun plain(html:String)：String{
var s=html.replace(Regex("(？is)(剧本|样式)[^>]*>.*？</\\1>")，"")
s=s.replace(Regex("(？i)<br\\s*/？>")，"\n")
s=s。replace(Regex("(？i)</(p|div|tr|li|h[1-6]|table|dd|dt)>")，"\n")
        s = s.replace(Regex("<[^>]*>"), "")
s=s.replace(""，"").replace("&amp；"，"&").replace("&lt；"，"<")
。替换("&gt；"，">")。替换("&quot；"，"\"")。替换("&#39；"，"'")
s=s.replace(Regex("[\\t]+")，"").replace(Regex("\n{3，}")，"\n\n")
返回s.trim (如果没有)
    }
}

对象存储{
private fun SP(c:Context)=c.getSharedPreferences("look"，Context.mode_PRIVATE)
没有一个字符串. 没有一个字符串.
,我不认为我们会有任何问题.
SP(c).edit().putString(k，v).apply()
    }
"GBK"，"GB2312"，"GB18030"->字符集.forname("GBK")
