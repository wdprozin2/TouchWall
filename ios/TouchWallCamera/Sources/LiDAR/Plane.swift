import Foundation
import simd
typealias V = SIMD3<Float>
struct Plane {
 let n:V,d:Float,noise:Float,coverage:Double
 func gap(_ v:V)->Float{simd_dot(n,v)+d}
 func hit(_ ray:V)->V{ray*(-d/simd_dot(n,ray))}
 static func fit(_ frames:[[V?]])->Plane?{
  guard let first = frames.first,frames.count>=12 else{return nil}
  var cloud = [V]()
  for i in first.indices{
   let samples = frames.compactMap{$0[i]}.sorted{$0.z<$1.z}
   if samples.count>=8{cloud.append(samples[samples.count/2])}
  }
  guard cloud.count>first.count*7/10 else{return nil}
  var best = [V](),normal = V.zero
  for _ in 0..<100{
   let a = cloud.randomElement()!,b = cloud.randomElement()!,c = cloud.randomElement()!
   let v = simd_cross(b-a,c-a)
   guard simd_length(v)>0.015 else{continue}
   let n = simd_normalize(v)
   let good = cloud.filter{abs(simd_dot($0-a,n))<0.018}
   if good.count>best.count{best = good;normal = n}
  }
  guard best.count*5>cloud.count*4 else{return nil}
  let center = best.reduce(V.zero,+)/Float(best.count)
  // Cofactors of the covariance matrix approximate its least-variance direction.
  var a = V.zero,b = V.zero,c = V.zero
  for sample in best{let u = sample-center;a += u*u.x;b += u*u.y;c += u*u.z}
  let axes = [simd_cross(a,b),simd_cross(b,c),simd_cross(c,a)]
  if let axis = axes.max(by:{simd_length($0)<simd_length($1)}),simd_length(axis)>0.0001{normal = simd_normalize(axis)}
  if simd_dot(normal,center)>0{normal = -normal}
  let errors = best.map{abs(simd_dot($0-center,normal))}.sorted()
  guard normal.z < -0.28,errors[errors.count/2]<0.012 else{return nil}
  return Plane(n:normal,d: -simd_dot(normal,center),noise:errors[errors.count/2],coverage:Double(best.count)/Double(first.count))
 }
}
extension Depth {
 func cloud(_ projection:Projection,_ rgb:P)->[V?]{
  var result = [V?]()
  for j in 1...15{for i in 1...21{
   let p = projection.back(P(Double(i)/22,Double(j)/16))
   result.append(samples(p,radius:0,rgb).first)
  }}
  return result
 }
}
