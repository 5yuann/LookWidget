cat > app/src/main/res/drawable/bg_tile.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <solid android:color="@color/card_bg" />
    <corners android:radius="14dp" />
</shape>
EOF

cat > app/src/main/res/layout/activity_quick.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="@color/sheet_bg"
    android:fitsSystemWindows="true"
    android:orientation="vertical">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="8dp"
        android:paddingTop="8dp"
        android:paddingEnd="20dp">

        <TextView
            android:id="@+id/q_back"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:padding="12dp"
            android:text="←"
            android:textColor="@color/text_main"
            android:textSize="20sp" />

        <TextView
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:text="@string/app_name"
            android:textColor="@color/text_main"
            android:textSize="17sp"
            android:textStyle="bold" />
    </LinearLayout>

    <TextView
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:paddingStart="20dp"
        android:paddingEnd="20dp"
        android:text="输入单词，即刻查看释义"
        android:textColor="@color/text_hint"
        android:textSize="13sp" />

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginStart="16dp"
        android:layout_marginTop="14dp"
        android:layout_marginEnd="16dp"
        android:background="@drawable/bg_card"
        android:orientation="vertical"
        android:padding="16dp">

        <EditText
            android:id="@+id/q_input"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:background="@null"
            android:hint="@string/q_hint"
            android:imeOptions="actionSearch"
            android:inputType="text"
            android:maxLines="1"
            android:textColor="@color/text_main"
            android:textColorHint="@color/text_hint"
            android:textSize="22sp" />
    </LinearLayout>

    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_marginTop="6dp"
        android:layout_weight="1"
        android:paddingStart="20dp"
        android:paddingEnd="20dp">

        <TextView
            android:id="@+id/q_tip"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:lineSpacingExtra="5dp"
            android:paddingBottom="12dp"
            android:textColor="@color/text_sub"
            android:textSize="15sp" />
    </ScrollView>

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:paddingStart="12dp"
        android:paddingEnd="12dp">

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_margin="4dp"
            android:layout_weight="1"
            android:background="@drawable/bg_tile"
            android:orientation="vertical"
            android:padding="10dp">

            <TextView
                android:id="@+id/s_words"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="—"
                android:textColor="@color/text_main"
                android:textSize="17sp"
                android:textStyle="bold" />

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="2dp"
                android:text="词条"
                android:textColor="@color/text_hint"
                android:textSize="11sp" />
        </LinearLayout>

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_margin="4dp"
            android:layout_weight="1"
            android:background="@drawable/bg_tile"
            android:orientation="vertical"
            android:padding="10dp">

            <TextView
                android:id="@+id/s_time"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="—"
                android:textColor="@color/text_main"
                android:textSize="17sp"
                android:textStyle="bold" />

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="2dp"
                android:text="耗时 ms"
                android:textColor="@color/text_hint"
                android:textSize="11sp" />
        </LinearLayout>

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_margin="4dp"
            android:layout_weight="1"
            android:background="@drawable/bg_tile"
            android:orientation="vertical"
            android:padding="10dp">

            <TextView
                android:id="@+id/s_len"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="—"
                android:textColor="@color/text_main"
                android:textSize="17sp"
                android:textStyle="bold" />

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="2dp"
                android:text="释义字数"
                android:textColor="@color/text_hint"
                android:textSize="11sp" />
        </LinearLayout>

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_margin="4dp"
            android:layout_weight="1"
            android:background="@drawable/bg_tile"
            android:orientation="vertical"
            android:padding="10dp">

            <TextView
                android:id="@+id/s_state"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="—"
                android:textColor="@color/text_main"
                android:textSize="17sp"
                android:textStyle="bold" />

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="2dp"
                android:text="状态"
                android:textColor="@color/text_hint"
                android:textSize="11sp" />
        </LinearLayout>
    </LinearLayout>

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="20dp"
        android:paddingTop="10dp"
        android:paddingEnd="14dp"
        android:paddingBottom="16dp">

        <TextView
            android:id="@+id/q_dict"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:ellipsize="end"
            android:maxLines="1"
            android:textColor="@color/text_hint"
            android:textSize="11sp" />

        <TextView
            android:id="@+id/q_clear"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:paddingStart="12dp"
            android:paddingTop="10dp"
            android:paddingEnd="12dp"
            android:paddingBottom="10dp"
            android:text="清空"
            android:textColor="@color/text_sub"
            android:textSize="14sp" />

        <TextView
            android:id="@+id/q_import"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:paddingStart="12dp"
            android:paddingTop="10dp"
            android:paddingEnd="4dp"
            android:paddingBottom="10dp"
            android:text="@string/q_import"
            android:textColor="#1667D9"
            android:textSize="14sp" />
    </LinearLayout>
</LinearLayout>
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
        setTheme(R.style.Theme_Look)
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

python3 - <<'PY'
import pathlib
p = pathlib.Path('app/src/main/AndroidManifest.xml')
s = p.read_text(encoding='utf-8')
s = s.replace('@style/Theme.Look.Quick', '@style/Theme.Look')
p.write_text(s, encoding='utf-8')
print('theme ok')
PY
