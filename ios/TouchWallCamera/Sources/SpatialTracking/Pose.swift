import ARKit
struct Pose {
 let transform:simd_float4x4
 func stable(_ camera:ARCamera)->Bool{
  guard case .normal = camera.trackingState else{return false}
  let t = camera.transform
  return simd_distance(t.columns.3,transform.columns.3)<0.008 &&
   simd_dot(t.columns.2,transform.columns.2)>0.99998 &&
   simd_dot(t.columns.0,transform.columns.0)>0.99998
 }
}
