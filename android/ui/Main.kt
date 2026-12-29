package br.touchwall
import android.app.*
import android.content.*
import android.graphics.*
import android.os.*
import android.provider.Settings
import android.view.*
import android.widget.*
import com.google.zxing.*
import com.google.zxing.qrcode.QRCodeWriter
class Main:androidx.activity.ComponentActivity(){
 private var full=false
 private var board:Board?=null
 override fun onKeyUp(keyCode:Int,e:KeyEvent):Boolean{
  if(full && Session.lab?.remote(keyCode)==true)return true
  val t=board?.target
  if(full && t!=null && t in 0..8 && e.keyCode in listOf(KeyEvent.KEYCODE_DPAD_CENTER,KeyEvent.KEYCODE_ENTER)){
   Session.server?.sendEvent("CALIBRATION_DATA",org.json.JSONObject().put("target",t))
   return true
  }
  return super.onKeyUp(keyCode,e)
 }
 private var info:TextView?=null
 private var qr:ImageView?=null
 private var displayed=""
 private var waiting=false
 private fun dp(x:Int)=(resources.displayMetrics.density*x).toInt()
 @Suppress("DEPRECATION")
 override fun onCreate(b:Bundle?){
  super.onCreate(b)
  onBackPressedDispatcher.addCallback(this,object:androidx.activity.OnBackPressedCallback(true){
   override fun handleOnBackPressed(){if(full)home() else {Session.pause("Paused");finish()}}
  })
  Session.minConfidence=getSharedPreferences("touch",MODE_PRIVATE).getFloat("confidence",.72f)
  window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or WindowManager.LayoutParams.FLAG_SECURE)
  immersive()
  val d=android.util.DisplayMetrics();windowManager.defaultDisplay.getRealMetrics(d)
  Session.width=d.widthPixels;Session.height=d.heightPixels
  runCatching{startService(Intent(this,Receiver::class.java))}.onFailure{Session.status.value="Service unavailable"}
  home()
 }
 @Suppress("DEPRECATION")
 private fun immersive(){window.decorView.systemUiVisibility=5894}
 override fun onResume(){
  super.onResume();Session.screen=this
  if(Session.external || (full && board==null && Session.lab==null))home()
  immersive();refresh.run()
 }
 override fun onPause(){Session.screen=null;Session.main.removeCallbacks(refresh);if(!Session.external){Session.pause("Paused");Session.lab=null};super.onPause()}
 override fun onWindowFocusChanged(has:Boolean){super.onWindowFocusChanged(has);if(has)immersive()}
 private val refresh=object:Runnable{
  override fun run(){
   val h=Session.server
   if(!full && waiting!=(h?.pending!=null))home()
   if(!full && h!=null && h.client==null && h.pending==null && SystemClock.elapsedRealtime()>h.expires)h.renew()
   val ip=AndroidCompatibilityManager.ip()
   val remaining=((h?.expires?:0)-SystemClock.elapsedRealtime())/1000
   val valid=h!=null && h.token.isNotEmpty() && remaining>0 && ip!=null
   info?.text=Session.status.value+"\n"+(ip?:"No local network")+"   •   ${Session.width} × ${Session.height}   •   RTT ${h?.rtt?:0} ms\nAccessibility: "+(if(Access.live==null)"off" else "on")+
    (if(valid)"   •   QR expires in $remaining s" else if(h?.client==null)"   •   Generate a new QR code if needed" else "   •   Paired") + (if(h?.client!=null)"\nCamera: ${h.fps} fps   •   Plane coverage: ${h.coverage}%" else "")
   val code=if(valid)"$ip|${h!!.pin}|${h.token}" else ""
   if(displayed!=code && qr!=null){
    displayed=code;qr?.setImageDrawable(null)
    if(valid){
     val m=QRCodeWriter().encode(code,BarcodeFormat.QR_CODE,384,384)
     qr?.setImageBitmap(Bitmap.createBitmap(IntArray(384*384){if(m[it%384,it/384])Color.BLACK else Color.WHITE},384,384,Bitmap.Config.ARGB_8888))
    }
   }
   Session.main.postDelayed(this,600)
  }
 }
 private fun page(v:View){
  board=v as? Board;full=true;Session.lab=null;info=null;qr=null;setContentView(v);immersive()
 }
 fun showBoard(t:Int){page(Board(this,t))}
 fun lab(){val l=Lab(this);page(l);Session.lab=l;Session.running=true}
 private fun label(s:String,size:Float)=TextView(this).apply{text=s;textSize=size;setTextColor(Color.WHITE);setPadding(0,dp(6),0,dp(6))}
 private fun LinearLayout.action(title:String,go:()->Unit){
  addView(Button(this@Main).apply{
   text=title;isAllCaps=false;textSize=15f;isFocusable=true;setTextColor(Color.WHITE)
   fun style(active:Boolean){background=android.graphics.drawable.GradientDrawable().apply{cornerRadius=dp(12).toFloat();setColor(if(active)0xff3478f6.toInt() else 0xff1a2030.toInt())}}
   style(false);setOnFocusChangeListener{_,f->style(f)};setOnClickListener{go()}
  },LinearLayout.LayoutParams(-1,dp(48)).apply{bottomMargin=dp(5)})
 }
 private fun dialog(title:String,text:String){AlertDialog.Builder(this).setTitle(title).setMessage(text).setPositiveButton("OK",null).show()}
 fun home(){
  board=null;full=false;Session.lab=null;Session.pause(if(Session.server?.client!=null)"Connected • paused" else if(Session.server?.pending!=null)"Confirm connection" else "Ready to pair")
  val root=LinearLayout(this).apply{setBackgroundColor(0xff090b10.toInt());setPadding(dp(24),dp(18),dp(24),dp(18))}
  val menu=LinearLayout(this).apply{orientation=LinearLayout.VERTICAL}
  val h=Session.server
  waiting=h?.pending!=null
  if(h?.pending!=null){
   menu.action("Authorize ${h.pending?.remoteSocketAddress?.address?.hostAddress}"){h.approve();home()}
   menu.action("Decline"){h.revoke();home()}
  }
  menu.action("Getting started"){
   dialog("Initial setup","1. Check the network in Diagnostics.\n2. Try the remote in Touch test.\n3. Enable Accessibility only for external control.\n4. Scan the QR code and approve the iPhone.\n5. Select Calibrate on the iPhone. Keep the wall clear.\n6. Touch each target for 1 s. Press OK while holding, then lift your finger.\n7. Test all 25 targets before launching YouTube.")
  }
  menu.action("Connection • new QR"){Session.server?.renew()}
  menu.action("Manual pairing"){Session.server?.let{dialog("IP | SHA-256 | token","${AndroidCompatibilityManager.ip()}|${it.pin}|${it.token}")}}
  menu.action("Accessibility"){runCatching{startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))}.onFailure{dialog("Unavailable","Use the built-in test.")}}
  menu.action("Calibration"){showBoard(-1)}
  menu.action("Touch test"){lab()}
  menu.action("Start in YouTube"){
   val intent=listOf("com.google.android.youtube.tv","com.google.android.youtube").firstNotNullOfOrNull{packageManager.getLeanbackLaunchIntentForPackage(it)?:packageManager.getLaunchIntentForPackage(it)}
   if(Access.live==null || intent==null || Session.server?.client==null)dialog("Unavailable","Check accessibility, the connection and the YouTube installation.")
   else AlertDialog.Builder(this).setMessage("Use only when already signed in. Pause on the iPhone before entering private information.").setPositiveButton("Enable"){_,_->Session.external=true;Session.running=true;startActivity(intent)}.setNegativeButton("Cancel",null).show()
  }
  menu.action("Pause"){Session.pause("Paused")}
  menu.action("Disconnect"){Session.server?.revoke();home()}
  menu.action("Diagnostics"){dialog("Compatibility",AndroidCompatibilityManager.report(this)+"\nMessages ${Session.server?.count?:0} • Gestures ${Session.done} • Failures ${Session.failed}\n${Session.server?.latency().orEmpty()}")}
  menu.action("Sensitivity"){
   val prefs=getSharedPreferences("touch",MODE_PRIVATE)
   AlertDialog.Builder(this).setTitle("Minimum confidence").setItems(arrayOf("Balanced • 72%","Precision • 82%","Strict • 90%")){_,i->
    Session.minConfidence=floatArrayOf(.72f,.82f,.9f)[i]
    prefs.edit().putFloat("confidence",Session.minConfidence).apply()
   }.show()
  }
  menu.action("About"){dialog("TouchWall 0.1","Local experiment • one index finger. Press Back to exit the lab. Pause before opening sensitive information.")}
  root.addView(ScrollView(this).apply{addView(menu)},LinearLayout.LayoutParams(0,-1,0.36f))
  val panel=LinearLayout(this).apply{orientation=LinearLayout.VERTICAL;setPadding(dp(28),0,0,0)}
  panel.addView(label("TouchWall   /   Receiver",26f))
  info=label(Session.status.value,15f);panel.addView(info)
  qr=ImageView(this);displayed="";panel.addView(qr,LinearLayout.LayoutParams(-1,0,1f))
  panel.addView(label("Scan with your iPhone and confirm using the remote.",14f))
  root.addView(panel,LinearLayout.LayoutParams(0,-1,.64f));setContentView(root);menu.getChildAt(0).requestFocus()
 }

}
