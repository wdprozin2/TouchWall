import Vision
import ARKit
extension Sensor{
 func fingers(_ frame:ARFrame,_ depth:Depth,_ plane:Plane,_ projection:Projection,_ rgb:P,_ dual:Bool)->[Finger]{
  hand.maximumHandCount = dual ? 2:1
  do{try VNImageRequestHandler(cvPixelBuffer:frame.capturedImage,orientation:.up).perform([hand])}catch{return []}
  return (hand.results ?? []).compactMap{measure($0,depth,plane,projection,rgb)}.sorted{$0.point.x<$1.point.x}
 }
 private func measure(_ hand:VNHumanHandPoseObservation,_ depth:Depth,_ plane:Plane,_ projection:Projection,_ rgb:P)->Finger?{
  var joints = [P](),confidence = 1.0
  for name:VNHumanHandPoseObservation.JointName in [.indexTip,.indexDIP,.indexPIP,.indexMCP,.wrist]{
   guard let p = try? hand.recognizedPoint(name),p.confidence>0.45 else{return nil}
   joints.append(P(p.location.x,1-p.location.y));confidence = min(confidence,Double(p.confidence))
  }
  let tip = joints[0],dip = joints[1],axis = tip-dip
  guard length2(axis)>0.004, length2(tip-joints[2])>length2(axis)*1.1 else{return nil}
  let radius = min(4,max(1,Int(length2(axis)*Double(depth.w)*0.45)))
  let roi = depth.samples(tip-axis*0.18,radius:radius,rgb)
  let base = depth.samples(dip,radius:radius,rgb).map{plane.gap($0)}.filter{$0>0.008}.sorted()
  guard base.count>=3 else{return nil}
  let distal = base[base.count/2]
  let foreground = roi.filter{p in
   let gap = plane.gap(p)
   return gap>max(0.004,plane.noise*1.4) && abs(gap-distal)<0.042
  }.sorted{plane.gap($0)<plane.gap($1)}
  guard foreground.count>=3,foreground.count*5>=roi.count else{return nil}
  let sample = foreground[foreground.count/2]
  let gap = plane.gap(sample)
  guard gap<0.28,foreground.count<4 || plane.gap(foreground[foreground.count*3/4])-plane.gap(foreground[foreground.count/4])<0.028 else{return nil}
  let tip3 = depth.ray(tip,rgb)*sample.z
  let wall = tip3-plane.n*plane.gap(tip3)
  let k = depth.k
  let image = P(Double(wall.x*k[0].x/wall.z+k[2].x),Double(wall.y*k[1].y/wall.z+k[2].y))/rgb
  let normalized = projection.forward(image)
  guard (0...1).contains(normalized.x),(0...1).contains(normalized.y) else{return nil}
  let evidence = min(1.0,Double(foreground.count)/Double(roi.count)*2)
  return Finger(joints:joints,point:normalized,mm:Double(gap)*1000,quality:0.7*confidence+0.3*evidence)
 }
}
