import Foundation
var checks = 0
func check(_ v:Bool,_ note:String){precondition(v,note);checks += 1}
let camera = [P(0.13,0.15),P(0.91,0.07),P(0.73,0.87),P(0.23,0.82)]
let inverse = H(Array(zip(square,camera)))!
let markers = (0..<5).flatMap{Tags.corners($0,16.0/9)}
let projection = Projection(markers.map{(inverse($0),$0)})!
for p in square+[P(0.5,0.5)]{check(length2(projection.forward(inverse(p))-p)<0.000001,"perspective")}
check(H(Array(repeating:(P.zero,P.zero),count:4)) == nil,"degenerate")
for (id,value) in Tags.codes.enumerated(){
 var gray = [Int](repeating:0,count:36)
 for i in 0..<16{gray[(i/4+1)*6+i%4+1] = ((value>>(15-i))&1)*255}
 for _ in 0..<4{
  check(Tags.decode(gray)?.0 == id,"aruco")
  gray = (0..<36).map{gray[($0%6)*6+5-$0/6]}
 }
}
var profile = Profile()
for _ in 0..<9{check(profile.confirm(Array(repeating:(profile.target,14),count:6)),"profile")}
check(abs(profile.correct(P(0.2,0.6),14).1)<0.001,"thickness")
func events(_ values:[Double],lose:Bool = false)->[String]{
 var engine = ContactDetectionEngine(),result = [String]()
 for (i,v) in values.enumerated(){
  if let s = engine.step(Double(i)*0.034,P(0.3+Double(i)*0.002,0.5),v,0.9){result.append(s)}
 }
 if lose,let e = engine.lost(){result.append(e)}
 return result
}
let approach:[Double] = [55,55,55,55,55,42,29,17,8,3,1,0,0,0,0,0,0,0]
check(events(Array(repeating:1,count:60)).isEmpty,"proximity")
check(events(approach.map{max(10,$0)}).isEmpty,"hover")
let cycle = approach+[0,0,0,0,12,24,40,55,55,55,55]
let trace = events(cycle)
check(trace.filter{$0=="TOUCH_DOWN"}.count == 1 && trace.contains("TOUCH_MOVE") && trace.last=="TOUCH_UP","cycle")
check(events(approach,lose:true).last=="TOUCH_CANCEL","occlusion")
check(events(cycle+cycle).filter{$0=="TOUCH_DOWN"}.count==2,"rearm")
var pinch = Pinch(),sent = 0
for (i,gap) in cycle.enumerated(){
 let fingers = [0.27,0.73].map{Finger(joints:[],point:P($0,0.5),mm:gap+14,quality:0.95)}
 if let g = pinch.process(fingers,profile,Double(i)*0.034){check(g["name"] as? String == "PINCH","type");sent += 1}
}
check(sent==1,"single pinch")
check(events(approach.map{max(7,$0)}).isEmpty,"stop at 7 mm")
check(events([55,55,55,55,48,35,17,5,0,16,45]).isEmpty,"quick pass")
check(events(approach+Array(repeating:0,count:90)).filter{$0=="TOUCH_DOWN"}.count==1,"hold")
var noise = ContactDetectionEngine()
for i in 0..<25{
 check(noise.step(Double(i)*0.033,P(0.3,0.5),Double(i%3),0.58)==nil,"low confidence noise")
}
var inconsistent = markers.map{(inverse($0),$0)}
inconsistent[19].1 += P(0.08,0.12)
check(Projection(inconsistent)==nil,"reject inconsistent center")
print("OK: \(checks) checks")
