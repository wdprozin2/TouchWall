package br.touchwall
import android.accessibilityservice.*
import android.graphics.Path
import android.os.*
import android.view.accessibility.AccessibilityEvent
import android.app.KeyguardManager
class Access:AccessibilityService(){
 companion object {var live:Access?=null}
 val engine=TouchInjectionEngine(this)
 private var allowed=false
 override fun onServiceConnected(){live=this}
 override fun onAccessibilityEvent(e:AccessibilityEvent){
  val activity=e.className?.toString().orEmpty()
  val sensitive=listOf("login","sign","account","auth","password","permission","payment","purchase","billing","pinentry","checkout","consent")
  allowed=sensitive.none{activity.contains(it,true)} && e.packageName?.toString() in setOf("com.google.android.youtube","com.google.android.youtube.tv") &&
   activity.endsWith("Activity") && !e.isPassword
  if(!allowed && Session.external)Session.pause("Window not authorized")
 }
 fun command(name:String,paths:List<List<PointSample>>,duration:Long){
  if(!allowed || !Session.external || !Session.running || getSystemService(KeyguardManager::class.java).isKeyguardLocked || !getSystemService(PowerManager::class.java).isInteractive)return
  if(name=="PINCH"){engine.pinch(paths,duration);return}
  val action=when(name){"HOME"->GLOBAL_ACTION_HOME;"BACK"->GLOBAL_ACTION_BACK;"RECENTS"->GLOBAL_ACTION_RECENTS;else->return}
  Session.pause("Navigation • control paused")
  performGlobalAction(action)
 }
 fun inject(kind:String,p:PointSample){
  if(!allowed || getSystemService(KeyguardManager::class.java).isKeyguardLocked || !getSystemService(PowerManager::class.java).isInteractive){
   Session.pause("Control blocked on this screen");return
  }
  engine.feed(kind,p)
 }
 override fun onInterrupt(){Session.pause("Accessibility interrupted")}
 override fun onDestroy(){onInterrupt();live=null;super.onDestroy()}
}
class TouchInjectionEngine(val service:Access){
 private val points=mutableListOf<PointSample>()
 private var stroke:GestureDescription.StrokeDescription?=null
 private var busy=false;private var ending=false;private var start=0L;private var generation=0
 private var active=false
 private val timeout=Runnable{abort()}
 fun abort(){
  Session.main.removeCallbacks(timeout)
  generation++;points.clear();busy=false;ending=false;active=false
  val old=stroke;stroke=null
  if(old!=null && Build.VERSION.SDK_INT>=26){
   val pos=last
   runCatching{service.dispatchGesture(GestureDescription.Builder().addStroke(old.continueStroke(path(listOf(pos)),0,12,false)).build(),null,null)}
  }
 }
 private var last=PointSample(0f,0f)
 private fun path(samples:List<PointSample>)=Path().apply{
  samples.forEachIndexed{i,p->
   val x=p.x*(Session.width-1);val y=p.y*(Session.height-1)
   if(i==0)moveTo(x,y) else lineTo(x,y)
  }
 }
 fun feed(kind:String,p:PointSample){
  if(!p.valid() || ending)return
  if(kind=="TOUCH_DOWN"){
   if(active)return
   active=true;start=SystemClock.elapsedRealtime()
  }
  if(!active)return
  Session.main.removeCallbacks(timeout);Session.main.postDelayed(timeout,650)
  if(points.size>=180)points.removeAt(1)
  points.add(p);ending=kind=="TOUCH_UP";pump()
 }
 fun pinch(paths:List<List<PointSample>>,duration:Long){
  if(active || busy || paths.size!=2 || duration !in 80..3000)return
  val builder=GestureDescription.Builder()
  paths.forEach{builder.addStroke(GestureDescription.StrokeDescription(path(it),0,duration))}
  busy=true
  val cb=object:AccessibilityService.GestureResultCallback(){
   override fun onCompleted(g:GestureDescription){Session.done++;busy=false}
   override fun onCancelled(g:GestureDescription){Session.failed++;busy=false}
  }
  if(!runCatching{service.dispatchGesture(builder.build(),cb,null)}.getOrDefault(false)){busy=false;Session.failed++}
 }
 private fun pump(){
  if(busy || points.isEmpty() || !active)return
  val modern=Build.VERSION.SDK_INT>=26
  if(!modern && !ending)return
  val prev=stroke;val finish=ending
  val route=path(if(prev==null)points else listOf(last)+points)
  last=points.last();points.clear()
  val next=if(Build.VERSION.SDK_INT>=26)prev?.continueStroke(route,0,32,!finish)?:GestureDescription.StrokeDescription(route,0,32,!finish)
   else GestureDescription.StrokeDescription(route,0,(SystemClock.elapsedRealtime()-start).coerceIn(45,9000))
  stroke=if(finish)null else next;busy=true
  val epoch=generation
  val cb=object:AccessibilityService.GestureResultCallback(){
   override fun onCompleted(g:GestureDescription){
    if(epoch!=generation)return
    busy=false
    if(finish){Session.done++;abort()}else pump()
   }
   override fun onCancelled(g:GestureDescription){if(epoch==generation){Session.failed++;abort()}}
  }
  if(!runCatching{service.dispatchGesture(GestureDescription.Builder().addStroke(next).build(),cb,null)}.getOrDefault(false)){
   Session.failed++;Session.pause("Firmware rejected the gesture")
  }
 }
}
