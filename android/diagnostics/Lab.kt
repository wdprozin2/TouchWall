package br.touchwall
import android.content.Context
import android.graphics.*
import android.view.*
import kotlin.math.*
class Lab(c:Context):View(c){
 private val ink=Paint(1)
 private var n=0;private var sum=0.0;private var worst=0.0
 private val trail=Path();private var live=false
 private var zoom=1f
 private var missed=0;private var negatives=0;private var falseHits=0
 private var negative=false;private var detected=false;private var sumMM=0.0
 private val errors=DoubleArray(25);private val hits=IntArray(25)
 private var report=false;private var segments=0
 fun remote(code:Int):Boolean{
  when(code){
   KeyEvent.KEYCODE_DPAD_RIGHT->if(!negative && !live)missed++
   KeyEvent.KEYCODE_DPAD_LEFT->{
    if(negative){negatives++;if(detected)falseHits++}
    negative=!negative;detected=false;end()
   }
   KeyEvent.KEYCODE_DPAD_CENTER,KeyEvent.KEYCODE_ENTER->report=!report
   KeyEvent.KEYCODE_DPAD_DOWN->{trail.reset();segments=0}
   else->return false
  }
  invalidate();return true
 }
 fun pinch(paths:List<List<PointSample>>){
  if(paths.size!=2)return
  fun span(i:Int)=hypot((paths[0][i].x-paths[1][i].x)*width,(paths[0][i].y-paths[1][i].y)*height)
  zoom=(zoom*span(1)/max(1f,span(0))).coerceIn(.5f,2f);invalidate()
 }
 fun end(){live=false;invalidate()}
 fun accept(kind:String,p:PointSample){
  val x=p.x*(width-1);val y=p.y*(height-1)
  when(kind){
   "TOUCH_DOWN"->if(!live){
    live=true;trail.moveTo(x,y)
    if(negative){detected=true;invalidate();return}
    val idx=(n+missed)%25
    val dx=x-(idx%5+.5)*width/5;val dy=y-(idx/5+.5)*height/5
    val d=hypot(dx,dy)
    errors[idx]+=d;hits[idx]++
    sumMM+=hypot(dx*Session.widthMM/width,dy*Session.heightMM/height)
    sum+=d;worst=max(worst,d);n++
   }
   "TOUCH_MOVE"->if(live){if(++segments>4000){trail.reset();trail.moveTo(x,y);segments=0};trail.lineTo(x,y)}
   else->end()
  };invalidate()
 }
 override fun onTouchEvent(e:MotionEvent):Boolean{
  accept(when(e.action){0->"TOUCH_DOWN";2->"TOUCH_MOVE";else->"TOUCH_UP"},PointSample(e.x/width,e.y/height));return true
 }
 override fun onDraw(c:Canvas){
  c.drawColor(0xff090b10.toInt())
  ink.style=Paint.Style.FILL
  repeat(25){i->
   ink.color=if(negative)0xff725cff.toInt() else if(i==(n+missed)%25)0xff30d158.toInt() else 0xff3478f6.toInt()
   c.drawCircle((i%5+.5f)*width/5,(i/5+.5f)*height/5,height*.028f*zoom,ink)
   if(report && hits[i]>0){ink.textSize=height*.026f;ink.color=Color.WHITE;c.drawText("%.1f px".format(errors[i]/hits[i]),(i%5+.34f)*width/5,(i/5+.86f)*height/5,ink)}
  }
  ink.color=Color.WHITE;ink.textSize=height*.032f
  val scale=if(Session.widthMM>0 && Session.heightMM>0 && n>0)" • ≈ %.1f mm".format(sumMM/n) else ""
  ink.textSize=height*.027f
  val title=if(negative)"Do not touch • detected: "+(if(detected)"YES" else "no")+" • ← finish" else "→ missed    ← no contact    OK regions    ↓ clear    Back exit"
  c.drawText(title,20f,height*.038f,ink)
  c.drawText("Detected $n/${n+missed}    False hits $falseHits/$negatives    Mean %.1f px    Max. %.1f px".format(sum/max(n,1),worst)+scale,20f,height*.99f,ink)
  ink.style=Paint.Style.STROKE;ink.strokeWidth=5f;c.drawPath(trail,ink)
 }
}
