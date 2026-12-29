package br.touchwall
import android.app.*
import android.os.*
import android.content.*
import android.provider.Settings
import android.util.DisplayMetrics
import java.net.*
object AndroidCompatibilityManager {
 fun ip()= runCatching { NetworkInterface.getNetworkInterfaces().toList().flatMap{it.inetAddresses.toList()}.filterIsInstance<Inet4Address>().first{it.isSiteLocalAddress}.hostAddress }.getOrNull()
 @Suppress("DEPRECATION")
 fun report(a:Activity)=with(a){
  val am=getSystemService(ActivityManager::class.java)
  val mem=ActivityManager.MemoryInfo().also{am.getMemoryInfo(it)}
  val dm=DisplayMetrics().also{windowManager.defaultDisplay.getRealMetrics(it)}
  val access=Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).resolveActivity(packageManager)!=null
  """Android ${Build.VERSION.RELEASE}   •   API ${Build.VERSION.SDK_INT}
${Build.SUPPORTED_ABIS.joinToString()}   •   Heap ${am.memoryClass} MB   •   Free ${mem.availMem/1048576} MB
${dm.widthPixels} × ${dm.heightPixels}   •   ${dm.densityDpi} dpi   •   Rotation ${windowManager.defaultDisplay.rotation*90}°
Accessibility settings: $access   •   Service connected: ${Access.live!=null}
Background restricted: ${Build.VERSION.SDK_INT>=28 && am.isBackgroundRestricted}
Local network: ${ip()?:"unavailable"}   •   NSD: ${getSystemService(Context.NSD_SERVICE)!=null}
Physical touchscreen: ${packageManager.hasSystemFeature("android.hardware.touchscreen")}"""
 }
}

