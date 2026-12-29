package br.touchwall
import android.content.Context
import android.graphics.*
import android.view.*
import kotlin.math.*
class Board(c:Context,val target:Int):View(c){
 val ink=Paint()
 override fun onDraw(canvas:Canvas)=with(canvas){
  drawColor(Color.WHITE)
  val w=width.toFloat();val h=height.toFloat()
  fun dot(x:Float,y:Float,r:Float,color:Int){ ink.color=color;drawCircle(x,y,r,ink) }
  if(target in 0..8){
   drawColor(0xff090b10.toInt())
   val x=w*(.15f+.35f*(target%3));val y=h*(.15f+.35f*(target/3))
   dot(x,y,h*.05f,Color.WHITE);dot(x,y,h*.038f,0xff3478f6.toInt());dot(x,y,h*.009f,Color.WHITE)
   ink.color=Color.WHITE;ink.textSize=h*.034f;ink.textAlign=Paint.Align.CENTER
   drawText("Target ${target+1} of 9    •    Approach, touch and hold. Press OK, then lift your finger.",w/2,h*.975f,ink)
   return@with
  }
  ink.color=Color.LTGRAY
  for(i in 1..4){drawLine(i*w/5,0f,i*w/5,h,ink);drawLine(0f,i*h/5,w,i*h/5,ink)}
  ink.color=Color.BLACK;ink.style=Paint.Style.STROKE;ink.strokeWidth=6f;drawRect(3f,3f,w-3,h-3,ink);ink.style=Paint.Style.FILL
  ink.textSize=h*.04f;ink.textAlign=Paint.Align.CENTER;drawText("▲  TOP",w/2,h*.1f,ink)
  val s=min(w,h)*.18f
  listOf(0xb532,0x0f9a,0x332d,0x9946,0x549e).forEachIndexed{i,bits->
   val x=when(i){0,3->s*.25f;4->(w-s)/2;else->w-s*1.25f}
   val y=when(i){0,1->s*.25f;4->(h-s)/2;else->h-s*1.25f}
   for(j in 0..35){
    val a=j%6;val b=j/6
    ink.color=if(a in 1..4 && b in 1..4 && bits and (1 shl (15-(b-1)*4-a+1))!=0)Color.WHITE else Color.BLACK
    drawRect(x+s*a/6,y+s*b/6,x+s*(a+1)/6,y+s*(b+1)/6,ink)
   }
  }
 }
}
