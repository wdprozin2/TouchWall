import ARKit
import Vision
extension Sensor {
 func markers(_ frame:ARFrame,aspect:Double)->(Projection?,Int){
  let image = frame.capturedImage
  do{try VNImageRequestHandler(cvPixelBuffer:image,orientation:.up).perform([rect])}catch{return(nil,0)}
  CVPixelBufferLockBaseAddress(image,.readOnly)
  defer{CVPixelBufferUnlockBaseAddress(image,.readOnly)}
  guard let luma = CVPixelBufferGetBaseAddressOfPlane(image,0)?.assumingMemoryBound(to:UInt8.self) else{return(nil,0)}
  let w = CVPixelBufferGetWidthOfPlane(image,0),h = CVPixelBufferGetHeightOfPlane(image,0)
  let stride = CVPixelBufferGetBytesPerRowOfPlane(image,0)
  let scale = P(Double(w),Double(h))
  func pixel(_ p:P)->Int {
   guard p.x.isFinite,p.y.isFinite,abs(p.x)<2,abs(p.y)<2 else{return 0}
   return Int(luma[max(0,min(h-1,Int(p.y*Double(h))))*stride+max(0,min(w-1,Int(p.x*Double(w))))])
  }
  // Gradient-weighted local corner refinement on the full RGB luma plane.
  func refine(_ p:P)->P{
   var center = P.zero,total = 0.0
   let dx = P(1,0)/scale,dy = P(0,1)/scale
   for i in -3...3{for j in -3...3{
    let q = p+P(Double(i),Double(j))/scale
    let weight = Double(abs((pixel(q+dx)-pixel(q-dx))*(pixel(q+dy)-pixel(q-dy))))
    center += q*weight;total += weight
   }}
   return total>150 ? center/total:p
  }
  var found = [Int:[P]]()
  for r in rect.results ?? []{
   let c = [r.topLeft,r.topRight,r.bottomRight,r.bottomLeft].map{P($0.x,1-$0.y)}
   guard let map = H(Array(zip(square,c))) else{continue}
   var gray = [Int]()
   for j in 0..<6{for i in 0..<6{gray.append(pixel(map(P(Double(i)+0.5,Double(j)+0.5)/6)))}}
   if let (id,rot) = Tags.decode(gray){
    found[id] = (0..<4).map{refine(c[($0+rot)%4])}
   }
  }
  guard found.count == 5 else{return(nil,found.count)}
  var pairs = [(P,P)]()
  for (id,c) in found{pairs += Array(zip(c,Tags.corners(id,aspect)))}
  return(Projection(pairs),5)
 }
}
