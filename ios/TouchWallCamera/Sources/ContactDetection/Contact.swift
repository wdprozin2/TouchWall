import Foundation
enum Phase:String {case idle,detected,hover,approaching,candidate,down,hold,move,up,lost}
struct ContactDetectionEngine {
 var state = Phase.idle
 var threshold = 5.0,release = 16.0,debounce = 0.055,minimum = 0.72
 private(set) var active = false
 private var armed = false,approach = -1.0,far = -1.0,candidate = -1.0
 private var time = -1.0,velocity = 0.0,filtered = 0.0,variance = 30.0
 private(set) var point = P.zero
 mutating func lost()->String?{
  let event = active ? "TOUCH_CANCEL":nil
  active = false;armed = false;state = .lost;time = -1;far = -1;approach = -1;candidate = -1;variance = 30
  return event
 }
 mutating func step(_ t:Double,_ p:P,_ gap:Double,_ quality:Double)->String?{
  guard gap.isFinite, quality>=minimum,(0...1).contains(p.x),(0...1).contains(p.y) else{return lost()}
  if time<0{filtered = gap;point = p;state = .detected;time = t;velocity = 0;return nil}
  let dt = t-time
  guard dt>0,dt<0.24,abs(gap-filtered)<95,length2(point-p)<0.23 else{return lost()}
  time = t
  let old = filtered,previous = point
  variance += 9+min(60,abs(velocity)*dt)
  let gain = variance/(variance+9)
  filtered += gain*(gap-filtered);variance *= 1-gain
  point += (p-point)*min(0.95,0.55+length2(p-point)*10)
  let prior = velocity
  velocity = 0.35*velocity+0.65*(filtered-old)/dt
  if active{
   if filtered>release && gap>release{
    if far<0{far = t}
    if t-far>=0.03{active = false;armed = false;state = .up;candidate = -1;approach = -1;return "TOUCH_UP"}
    return nil
   }
   far = -1
   state = length2(point-previous)>0.0015 ? .move:.hold
   return "TOUCH_MOVE"
  }
  if filtered>release+6{
   if far<0{far = t}
   if t-far>=0.05{armed = true}
   candidate = -1;state = .hover
  }else{far = -1}
  if armed && velocity < -32{approach = t;state = .approaching}
  guard armed,approach>=0,t-approach<0.55,abs(filtered)<=threshold,abs(gap)<=threshold+1 else{candidate = -1;return nil}
  if candidate<0{
   guard velocity>prior && abs(velocity)<85 else{return nil}
   candidate = t;state = .candidate
  }
  if t-candidate>=debounce && abs(velocity)<30{
   active = true;armed = false;state = .down;far = -1;return "TOUCH_DOWN"
  }
  return nil
 }
}
struct Profile:Codable{
 var offsets = [P](),thickness = [Double]()
 var ready:Bool{thickness.count == 9 && offsets.count == 9}
 var index:Int{thickness.count}
 var target:P{P(0.15+0.35*Double(index%3),0.15+0.35*Double(index/3))}
 mutating func confirm(_ samples:[(P,Double)])->Bool{
  guard !ready,samples.count>=5,samples.allSatisfy({length2($0.0-target)<0.065 && $0.1>4 && $0.1<44}) else{return false}
  let sorted = samples.map{$0.1}.sorted()
  guard sorted.last!-sorted.first!<10 else{return false}
  let mean = samples.map{$0.0}.reduce(P.zero,+)/Double(samples.count)
  offsets.append(target-mean);thickness.append(sorted[sorted.count/2]);return true
 }
 func correct(_ p:P,_ mm:Double)->(P,Double){
  guard ready else{return(p,mm)}
  let q = (p-P(repeating:0.15))/0.35
  let x = max(0,min(2,q.x)),y = max(0,min(2,q.y))
  let i = min(1,Int(x)),j = min(1,Int(y)),a = x-Double(i),b = y-Double(j)
  var result = p,gap = mm
  for (k,w) in zip([j*3+i,j*3+i+1,j*3+i+3,j*3+i+4],[(1-a)*(1-b),a*(1-b),(1-a)*b,a*b]){
   result += offsets[k]*w;gap -= thickness[k]*w
  }
  return(result,gap)
 }
}
