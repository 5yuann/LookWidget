cat > app/src/main/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <application
        android:allowBackup="false"
        android:label="@string/app_name"
        android:largeHeap="true"
        android:supportsRtl="true"
        android:theme="@style/Theme.Look">

        <activity
            android:name=".QuickActivity"
            android:exported="true"
            android:excludeFromRecents="true"
            android:theme="@style/Theme.Look.Quick"
            android:windowSoftInputMode="stateVisible|adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <receiver
            android:name=".LookWidget"
            android:exported="true"
            android:label="@string/widget_name">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/look_widget_info" />
        </receiver>
    </application>
</manifest>
EOF

cat > app/src/main/res/values/all.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">查词</string>
    <string name="widget_name">查词小组件</string>
    <string name="q_hint">输入单词</string>
    <string name="q_import">导入</string>
    <string name="q_done">完成</string>

    <color name="card_bg">#F7F8FA</color>
    <color name="card_stroke">#14000000</color>
    <color name="sheet_bg">#FFFFFF</color>
    <color name="text_main">#141414</color>
    <color name="text_sub">#4A4F57</color>
    <color name="text_hint">#8A8F98</color>
    <color name="divider">#EEEEEE</color>

    <style name="Theme.Look" parent="android:Theme.Material.Light.NoActionBar" />

    <style name="Theme.Look.Quick" parent="android:Theme.Material.Light.NoActionBar">
        <item name="android:windowIsTranslucent">true</item>
        <item name="android:windowBackground">@android:color/transparent</item>
        <item name="android:backgroundDimEnabled">true</item>
        <item name="android:windowAnimationStyle">@android:style/Animation.Dialog</item>
    </style>
</resources>
EOF

cat > app/src/main/res/values-night/colors.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="card_bg">#1C1D21</color>
    <color name="card_stroke">#1FFFFFFF</color>
    <color name="sheet_bg">#1C1D21</color>
    <color name="text_main">#F2F3F5</color>
    <color name="text_sub">#B8BDC6</color>
    <color name="text_hint">#7C8189</color>
    <color name="divider">#2A2C31</color>
</resources>
EOF

cat > app/src/main/res/xml/look_widget_info.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="250dp"
    android:minHeight="110dp"
    android:updatePeriodMillis="0"
    android:initialLayout="@layout/widget_look"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen" />
EOF

cat > app/src/main/res/layout/widget_look.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/w_root"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="@drawable/bg_card"
    android:orientation="vertical"
    android:padding="16dp">

    <TextView
        android:id="@+id/w_head"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="@string/widget_name"
        android:textColor="@color/text_hint"
        android:textSize="12sp" />

    <TextView
        android:id="@+id/w_word"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="5dp"
        android:ellipsize="end"
        android:maxLines="1"
        android:text="@string/q_hint"
        android:textColor="@color/text_main"
        android:textSize="19sp"
        android:textStyle="bold" />

    <TextView
        android:id="@+id/w_body"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="5dp"
        android:ellipsize="end"
        android:maxLines="4"
        android:text="@string/widget_name"
        android:textColor="@color/text_sub"
        android:textSize="13sp" />
</LinearLayout>
EOF

cat > app/src/main/res/layout/activity_quick.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#66000000"
    android:fitsSystemWindows="true"
    android:padding="18dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="match_parent"
        android:layout_marginTop="48dp"
        android:layout_marginBottom="48dp"
        android:background="@drawable/bg_sheet"
        android:elevation="24dp"
        android:orientation="vertical"
        android:padding="22dp">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <EditText
                android:id="@+id/q_input"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:background="@null"
                android:hint="@string/q_hint"
                android:imeOptions="actionSearch"
                android:inputType="text"
                android:maxLines="1"
                android:textColor="@color/text_main"
                android:textColorHint="@color/text_hint"
                android:textSize="21sp" />

            <TextView
                android:id="@+id/q_import"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:paddingStart="12dp"
                android:paddingTop="10dp"
                android:paddingEnd="12dp"
                android:paddingBottom="10dp"
                android:text="@string/q_import"
                android:textColor="#1667D9"
                android:textSize="14sp" />

            <TextView
                android:id="@+id/q_close"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:paddingStart="12dp"
                android:paddingTop="10dp"
                android:paddingEnd="4dp"
                android:paddingBottom="10dp"
                android:text="@string/q_done"
                android:textColor="@color/text_sub"
                android:textSize="14sp" />
        </LinearLayout>

        <View
            android:layout_width="match_parent"
            android:layout_height="1dp"
            android:layout_marginTop="10dp"
            android:layout_marginBottom="12dp"
            android:background="@color/divider" />

        <ScrollView
            android:layout_width="match_parent"
            android:layout_height="0dp"
            android:layout_weight="1">

            <TextView
                android:id="@+id/q_tip"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:lineSpacingExtra="4dp"
                android:textColor="@color/text_sub"
                android:textSize="15sp" />
        </ScrollView>

        <TextView
            android:id="@+id/q_dict"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:textColor="@color/text_hint"
            android:textSize="11sp" />
    </LinearLayout>
</FrameLayout>
EOF

cat > app/src/main/res/drawable/bg_card.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <solid android:color="@color/card_bg" />
    <corners android:radius="24dp" />
    <stroke android:width="1dp" android:color="@color/card_stroke" />
</shape>
EOF

cat > app/src/main/res/drawable/bg_sheet.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <solid android:color="@color/sheet_bg" />
    <corners android:radius="28dp" />
</shape>
EOF
