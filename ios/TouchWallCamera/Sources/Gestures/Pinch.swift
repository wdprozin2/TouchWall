import Foundation
struct Finger{
 let joints:[P],point:P,mm:Double,quality:Double
}
// Both contacts must independently pass the same physical evidence checks.
struct Pinch{
 var engines = [ContactDetectionEngine(),ContactDetectionEngine()]
 var started:Double?
 var initial = [P](),end = [P]()
 var released = Set<Int>()
 mutating func process(_ fingers:[Finger],_ profile:Profile,_ t:Double)->[String:Any]?{
  guard fingers.count==2,fingers[1].point.x-fingers[0].point.x>0.035 else{self = Pinch();return nil}
  for i in 0...1 where !released.contains(i){
   let f = fingers[i],(p,g) = profile.correct(f.point,f.mm)
   let event = engines[i].step(t,p,g,f.quality)
   if engines[i].state == .lost{self = Pinch();return nil}
   if started != nil{
    if event == "TOUCH_UP"{released.insert(i)}
    else{end[i] = engines[i].point}
   }
  }
  if started == nil && engines.allSatisfy({$0.active}){
   started = t;initial = engines.map{$0.point};end = initial
  }
  guard let start = started else{return nil}
  if t-start>3{self = Pinch();return nil}
  guard released.count==2 else{return nil}
  defer{self = Pinch()}
  let paths = (0...1).map{i in [initial[i].x,initial[i].y,end[i].x,end[i].y]}
  return ["name":"PINCH","paths":paths,"duration":max(80,Int((t-start)*1000))]
 }
}
