package br.touchwall
import android.app.*
import android.content.*
import android.net.nsd.*
import android.os.*
import android.security.keystore.*
import java.net.*
import java.security.*
import java.util.*
import javax.net.ssl.*
import org.java_websocket.*
import org.java_websocket.server.*
import org.java_websocket.handshake.ClientHandshake
import org.json.JSONObject
class Receiver:Service(){
 private var nsd:NsdManager?=null
 private val listener=object:NsdManager.RegistrationListener{
  override fun onServiceRegistered(i:NsdServiceInfo){registered=true}
  override fun onServiceUnregistered(i:NsdServiceInfo){registered=false}
  override fun onRegistrationFailed(i:NsdServiceInfo,e:Int){registered=false}
  override fun onUnregistrationFailed(i:NsdServiceInfo,e:Int){registered=false}
 }
 private var registered=false
 override fun onBind(i:Intent)=null
 override fun onStartCommand(i:Intent?,f:Int,id:Int):Int{
  if(i?.action=="stop"){Session.pause("Stopped");Session.server?.revoke();stopSelf();return START_NOT_STICKY}
  return START_NOT_STICKY
 }
 @Suppress("DEPRECATION")
 override fun onCreate(){
  super.onCreate()
  val nm=getSystemService(NotificationManager::class.java)
  if(Build.VERSION.SDK_INT>=26)nm.createNotificationChannel(NotificationChannel("tw","Connection",NotificationManager.IMPORTANCE_LOW))
  val b=if(Build.VERSION.SDK_INT>=26)Notification.Builder(this,"tw")else Notification.Builder(this)
  val stop=PendingIntent.getService(this,1,Intent(this,Receiver::class.java).setAction("stop"),PendingIntent.FLAG_IMMUTABLE)
  startForeground(42,b.setSmallIcon(R.drawable.logo).setContentTitle("TouchWall • receiver running").addAction(R.drawable.logo,"Stop",stop).build())
  Thread{
   runCatching{
    val hub=Hub();hub.configure()
    Session.main.post{
     Session.server=hub;hub.start()
     runCatching{
      nsd=getSystemService(NsdManager::class.java)
      nsd?.registerService(NsdServiceInfo().apply{serviceName="TouchWall";serviceType="_touchwall._tcp.";port=9443},1,listener)
     }
    }
   }.onFailure{Session.status.value="TLS unavailable: "+it.javaClass.simpleName}
  }.start()
 }
 override fun onDestroy(){
  if(registered)runCatching{nsd?.unregisterService(listener)}
  val s=Session.server;Session.server=null;s?.revoke();Thread{runCatching{s?.stop(500)}}.start();super.onDestroy()
 }
}
class Hub:WebSocketServer(InetSocketAddress(9443),2){
 var pin="";var token="";var expires=0L
 var client:WebSocket?=null;var pending:WebSocket?=null
 var seq=0L;var incoming=0L;var failures=0;var last=0L;var rtt=0L
 var count=0;var fps=0;var coverage=0
 var reconnect="";var resumeUntil=0L
 var offset:Long?=null
 val timings=ArrayDeque<Long>()
 fun latency():String{
  if(timings.isEmpty())return "waiting for samples"
  val samples=timings.sorted()
  return "Mean RTT %.1f ms • p95 %d ms".format(samples.average(),samples[(samples.size*95-1)/100])
 }
 private fun lost(){
  Session.pause("Network lost • waiting to reconnect")
  val c=client;client=null;resumeUntil=now()+30000;c?.close();renew()
 }
 private fun now()=SystemClock.elapsedRealtime()
 fun renew(){
  if(client!=null)return
  pending?.close();pending=null;failures=0
  token=UUID.randomUUID().toString().replace("-","");expires=now()+120000
 }
 fun configure(){
  val store=KeyStore.getInstance("AndroidKeyStore").apply{load(null)}
  if(!store.containsAlias("wall")){
   val g=KeyPairGenerator.getInstance("RSA","AndroidKeyStore")
   g.initialize(KeyGenParameterSpec.Builder("wall",KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_DECRYPT)
    .setKeySize(2048).setDigests("SHA-256","SHA-384","SHA-512","NONE")
    .setSignaturePaddings("PKCS1","PSS").setEncryptionPaddings("PKCS1").build())
   g.generateKeyPair()
  }
  pin=MessageDigest.getInstance("SHA-256").digest(store.getCertificate("wall").encoded).joinToString(""){"%02x".format(it)}
  val km=KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm()).apply{init(store,null)}
  val ctx=SSLContext.getInstance("TLS").apply{init(km.keyManagers,null,SecureRandom())}
  setWebSocketFactory(DefaultSSLWebSocketServerFactory(ctx));isTcpNoDelay=true;isReuseAddr=true;renew()
 }
 override fun onStart(){Session.main.post{Session.status.value="Waiting for iPhone";tick()}}
 private fun tick(){
  if(Session.server!==this)return
  if(client!=null){
   if(now()-last>3500)lost() else sendEvent("PING",JSONObject().put("rtt",rtt))
  }
  if(pending!=null && now()>expires)renew()
  Session.main.postDelayed({tick()},1000)
 }
 override fun onOpen(c:WebSocket,h:ClientHandshake){
  if(!c.remoteSocketAddress.address.isSiteLocalAddress || connections.size>3){c.close();return}
  Session.main.post{emit(c,"HELLO",JSONObject());Session.main.postDelayed({if(client!==c && pending!==c)c.close()},8000)}
 }
 override fun onError(c:WebSocket?,e:Exception){if(c==null)Session.status.value="Server: "+e.javaClass.simpleName else c.close()}
 override fun onClose(c:WebSocket,code:Int,reason:String,remote:Boolean){Session.main.post{
  if(client===c)lost() else if(pending===c){pending=null;renew()}
 }}
 fun revoke(){
  reconnect="";resumeUntil=0
  Session.pause("Disconnected");val c=client;client=null;c?.close();renew()
 }
 fun approve(){
  val c=pending?:return
  if(!c.isOpen || now()>expires){renew();return}
  pending=null;client=c;token="";last=now();incoming=0
  offset=null;timings.clear();reconnect=UUID.randomUUID().toString().replace("-","")
  sendEvent("AUTH_RESULT",JSONObject().put("ok",true).put("resume",reconnect))
  sendEvent("PING",JSONObject().put("rtt",0))
  sendEvent("CAPABILITIES",JSONObject().put("width",Session.width).put("height",Session.height))
  Session.status.value="iPhone connected • calibrate the projection"
 }
 private fun emit(c:WebSocket,t:String,o:JSONObject){
  if(c.isOpen)runCatching{c.send(o.put("type",t).put("protocolVersion",1).put("sequence",++seq).put("timestamp",System.currentTimeMillis()).toString())}
 }
 fun sendEvent(t:String,o:JSONObject=JSONObject()){client?.let{emit(it,t,o)}}
 override fun onMessage(c:WebSocket,s:String){
  if(s.length>4096){c.close();return}
  Session.main.post{runCatching{handle(c,JSONObject(s))}.onFailure{if(client===c)revoke() else c.close()}}
 }
 private fun handle(c:WebSocket,o:JSONObject){
  if(!c.isOpen || Session.server!==this)return
  require(o.getInt("protocolVersion")==1)
  val type=o.getString("type")
  if(c!==client){
   if(type=="AUTH" && client==null && pending==null && failures<5 && now()<resumeUntil && reconnect.isNotEmpty() && reconnect==o.optString("token")){
    pending=c;expires=now()+1000;approve();return
   }
   if(type=="AUTH" && client==null && pending==null && failures<5 && now()<expires && token.isNotEmpty() && token==o.optString("token")){
    pending=c;token="";Session.status.value="Confirm on projector";Session.screen?.home()
   }else{failures++;c.close()}
   return
  }
  val n=o.getLong("sequence");if(n<=incoming)return
  incoming=n;count++;last=now()
  when(type){
   "PONG"->{
    val wall=System.currentTimeMillis()
    rtt=wall-o.getLong("echo")
    if(rtt in 0..1000){
     if(timings.size>=120)timings.removeFirst()
     timings.addLast(rtt)
     offset=wall-rtt/2-o.getLong("timestamp")
    }
   }
   "DEVICE_INFO"->{fps=o.optInt("fps").coerceIn(0,120);coverage=o.optInt("coverage").coerceIn(0,100)}
   "DISCONNECT"->revoke()
   "PAUSE"->Session.pause("Paused by iPhone")
   "RESUME"->if(Session.lab!=null || Session.external)Session.running=true
   "CALIBRATION_START"->{Session.widthMM=0.0;Session.heightMM=0.0;Session.pause("Calibrating");Session.screen?.showBoard(-1)}
   "CALIBRATION_DATA"->Session.screen?.showBoard(o.getInt("target").also{require(it in 0..8)})
   "CALIBRATION_COMPLETE"->{
    Session.widthMM=o.optDouble("widthMM",0.0).takeIf{it in 100.0..10000.0}?:0.0
    Session.heightMM=o.optDouble("heightMM",0.0).takeIf{it in 100.0..10000.0}?:0.0
    Session.screen?.lab()
   }
   "GESTURE"->{
    if(!Session.running || System.currentTimeMillis()-o.getLong("timestamp")-(offset?:return) !in -150..250)return
    val name=o.getString("name")
    val paths=if(name=="PINCH")List(2){i->
     val a=o.getJSONArray("paths").getJSONArray(i)
     List(2){j->PointSample(a.getDouble(j*2).toFloat(),a.getDouble(j*2+1).toFloat()).also{require(it.valid())}}
    }else emptyList()
    if(Session.lab!=null)Session.lab?.pinch(paths) else Access.live?.command(name,paths,o.optLong("duration",0))
   }
   "TOUCH_CANCEL"->{Access.live?.engine?.abort();Session.lab?.end()}
   "TOUCH_DOWN","TOUCH_MOVE","TOUCH_UP"->{
    val a=o.getJSONArray("contacts");require(a.length()==1)
    val p=a.getJSONObject(0)
    val point=PointSample(p.getDouble("x").toFloat(),p.getDouble("y").toFloat(),p.getDouble("confidence").toFloat())
    require(point.valid() && p.getInt("id")==1)
    val delta=offset?:return
    val age=System.currentTimeMillis()-o.getLong("timestamp")-delta
    if(age !in -150..250){
     Access.live?.engine?.abort();Session.lab?.end();return
    }
    Session.touch(type,point)
   }
  }
 }
}
