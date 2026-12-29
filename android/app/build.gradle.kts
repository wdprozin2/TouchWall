plugins {
 id("com.android.application") version "8.13.2"
 id("org.jetbrains.kotlin.android") version "2.2.21"
}
android {
 namespace="br.touchwall"
 compileSdk=36
 defaultConfig { applicationId="br.touchwall.receiver"; minSdk=24; targetSdk=36; versionCode=1; versionName="0.1.0" }
 sourceSets["main"].java.srcDirs("../core","../compatibility","../accessibility","../networking","../calibration","../gestures","../diagnostics","../ui")
 sourceSets["test"].java.srcDir("../tests")
 buildTypes { release { isMinifyEnabled=false } }
 compileOptions { sourceCompatibility=JavaVersion.VERSION_17; targetCompatibility=JavaVersion.VERSION_17 }
}
dependencies {
 implementation("org.java-websocket:Java-WebSocket:1.6.0")
 implementation("com.google.zxing:core:3.5.3")
 implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
 implementation("androidx.lifecycle:lifecycle-viewmodel:2.8.7")
 implementation("com.google.android.material:material:1.12.0")
 testImplementation("junit:junit:4.13.2")
}
