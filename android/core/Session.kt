package br.touchwall
import android.os.*
import kotlinx.coroutines.flow.MutableStateFlow
object Session {
 val main=Handler(Looper.getMainLooper())
 val status=MutableStateFlow("Preparing network…")
 var screen:Main?=null
 var server:Hub?=null
 var width=0;var height=0
 var widthMM=0.0;var heightMM=0.0
 var running=false
 var external=false
 var lab:Lab?=null
 var minConfidence=0.72f
 var done=0;var failed=0
 fun pause(reason:String){
  running=false;external=false;Access.live?.engine?.abort();lab?.end();status.value=reason
 }
 fun touch(kind:String,p:PointSample){
  if(!running)return
  if(p.confidence<minConfidence){lab?.end();Access.live?.engine?.abort();return}
  lab?.let{it.accept(kind,p);return}
  if(external)Access.live?.inject(kind,p)
 }
}
