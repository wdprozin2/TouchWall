package br.touchwall
data class PointSample(val x:Float,val y:Float,val confidence:Float=1f){
 fun valid()=x in 0f..1f && y in 0f..1f && confidence in .65f..1f
}
