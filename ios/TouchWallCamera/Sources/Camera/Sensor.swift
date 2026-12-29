import ARKit
import Vision
import UIKit
import simd

struct Depth {
 let w:Int,h:Int,k:simd_float3x3
 let map:[Float]
 init?(_ frame:ARFrame){
  guard let depth = frame.sceneDepth,let confidence = depth.confidenceMap else{return nil}
  let buffer = depth.depthMap
  w = CVPixelBufferGetWidth(buffer);h = CVPixelBufferGetHeight(buffer)
  k = frame.camera.intrinsics
  CVPixelBufferLockBaseAddress(buffer,.readOnly);CVPixelBufferLockBaseAddress(confidence,.readOnly)
  defer{CVPixelBufferUnlockBaseAddress(buffer,.readOnly);CVPixelBufferUnlockBaseAddress(confidence,.readOnly)}
  guard let d = CVPixelBufferGetBaseAddress(buffer),let c = CVPixelBufferGetBaseAddress(confidence) else{return nil}
  var values = [Float](repeating:0,count:w*h)
  for y in 0..<h {
   let row = d.advanced(by:y*CVPixelBufferGetBytesPerRow(buffer)).assumingMemoryBound(to:Float.self)
   let conf = c.advanced(by:y*CVPixelBufferGetBytesPerRow(confidence)).assumingMemoryBound(to:UInt8.self)
   for x in 0..<w where conf[x] >= 1 && row[x].isFinite && row[x]>0.15 && row[x]<5 {
    values[y*w+x] = row[x]
   }
  }
  map = values
 }
 func ray(_ p:P,_ rgb:P)->SIMD3<Float>{
  SIMD3((Float(p.x*rgb.x)-k[2].x)/k[0].x,(Float(p.y*rgb.y)-k[2].y)/k[1].y,1)
 }
 func samples(_ p:P,radius:Int,_ rgb:P)->[SIMD3<Float>]{
  let x = Int(p.x*Double(w)),y = Int(p.y*Double(h))
  var out = [SIMD3<Float>]()
  for j in (y-radius)...(y+radius) where j>=0 && j<h {
   for i in (x-radius)...(x+radius) where i>=0 && i<w && map[j*w+i]>0{
    out.append(ray(P((Double(i)+0.5)/Double(w),(Double(j)+0.5)/Double(h)),rgb)*map[j*w+i])
   }
  }
  return out
 }
}
final class Sensor {
 let qr = VNDetectBarcodesRequest()
 let hand = VNDetectHumanHandPoseRequest()
 let rect = VNDetectRectanglesRequest()
 init(){
  qr.symbologies = [.qr];hand.maximumHandCount = 1
  rect.maximumObservations = 32;rect.minimumSize = 0.025;rect.minimumAspectRatio = 0.28
  rect.quadratureTolerance = 40;rect.minimumConfidence = 0.45
 }
 func code(_ frame:ARFrame)->String?{
  try? VNImageRequestHandler(cvPixelBuffer:frame.capturedImage,orientation:.up).perform([qr])
  return qr.results?.first?.payloadStringValue
 }
}
