import CoreGraphics
import Foundation
import ARKit
extension Depth{
 func render(_ frame:ARFrame,confidence:Bool)->CGImage?{
  var pixels = [UInt8](repeating:0,count:w*h)
  if confidence,let c = frame.sceneDepth?.confidenceMap{
   CVPixelBufferLockBaseAddress(c,.readOnly)
   defer{CVPixelBufferUnlockBaseAddress(c,.readOnly)}
   guard let ptr = CVPixelBufferGetBaseAddress(c)?.assumingMemoryBound(to:UInt8.self) else{return nil}
   for j in 0..<h{for i in 0..<w{pixels[j*w+i] = min(2,ptr[j*CVPixelBufferGetBytesPerRow(c)+i])*120}}
  }else{
   for i in map.indices where map[i]>0{pixels[i] = UInt8(max(1,255-map[i]*50))}
  }
  guard let provider = CGDataProvider(data:Data(pixels) as CFData) else{return nil}
  return CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGBitmapInfo(rawValue:0),provider:provider,decode:nil,shouldInterpolate:false,intent:.defaultIntent)
 }
}
struct SavedProfile:Codable{
 let corners:[P],distance:Float,profile:Profile
 func validated(_ new:[P],_ d:Float,_ first:Profile)->Profile?{
  guard new.count==4,corners.count==4,profile.ready,first.index==1,abs(distance-d)<0.025,
   abs(profile.thickness[0]-first.thickness[0])<3,length2(first.offsets[0]-profile.offsets[0])<0.009,
   zip(corners,new).allSatisfy({length2($0-$1)<0.006}) else{return nil}
  return profile
 }
}
