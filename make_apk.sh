#!/bin/bash
# Builds the Android project for "Plant Beta Test" from plant.html and icon.png
set -e
A=android
rm -rf $A
mkdir -p $A/app/src/main/java/com/plantbeta/app $A/app/src/main/assets $A/app/src/main/res/values

cat > $A/settings.gradle <<'EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
rootProject.name = "PlantBeta"
include ':app'
EOF
echo "plugins { id 'com.android.application' version '8.5.2' apply false }" > $A/build.gradle
echo "android.useAndroidX=true" > $A/gradle.properties

cat > $A/app/build.gradle <<'EOF'
plugins { id 'com.android.application' }
android {
    namespace 'com.plantbeta.app'
    compileSdk 34
    defaultConfig {
        applicationId 'com.plantbeta.app'
        minSdk 24
        targetSdk 34
        versionCode 1
        versionName '0.1-beta'
    }
    compileOptions { sourceCompatibility JavaVersion.VERSION_17; targetCompatibility JavaVersion.VERSION_17 }
}
EOF

cat > $A/app/src/main/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
    <application android:label="@string/app_name" android:icon="@mipmap/ic_launcher" android:allowBackup="true" android:hardwareAccelerated="true">
        <activity android:name=".MainActivity" android:exported="true"
            android:screenOrientation="sensorLandscape"
            android:configChanges="orientation|screenSize|keyboardHidden|smallestScreenSize|screenLayout"
            android:theme="@android:style/Theme.NoTitleBar.Fullscreen">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

echo '<resources><string name="app_name">Plant Beta Test</string></resources>' > $A/app/src/main/res/values/strings.xml

cat > $A/app/src/main/java/com/plantbeta/app/MainActivity.java <<'EOF'
package com.plantbeta.app;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {
    private WebView web;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        web = new WebView(this);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setAllowFileAccess(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        web.setWebViewClient(new WebViewClient());
        web.setWebChromeClient(new WebChromeClient());
        setContentView(web);
        web.loadUrl("file:///android_asset/index.html");
        hideBars();
    }

    private void hideBars() {
        getWindow().getDecorView().setSystemUiVisibility(
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }

    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) hideBars(); }
    @Override public void onBackPressed() { }
    @Override protected void onPause() { super.onPause(); web.onPause(); }
    @Override protected void onResume() { super.onResume(); web.onResume(); }
}
EOF

# game page: use the local three.js, fall back to the internet copy
python3 - <<'PY'
s=open('plant.html').read()
tag='<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>'
assert tag in s, "three.js tag not found in plant.html"
s=s.replace(tag,'<script src="three.min.js"></script>\n<script>window.THREE||document.write(\'<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"><\\/script>\')</script>')
open('android/app/src/main/assets/index.html','w').write(s)
PY
curl -L --fail https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js -o $A/app/src/main/assets/three.min.js

# icons
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  d=${pair%%:*}; sz=${pair##*:}
  mkdir -p $A/app/src/main/res/mipmap-$d
  convert icon.png -resize ${sz}x${sz} $A/app/src/main/res/mipmap-$d/ic_launcher.png
done
echo "Project ready"
