import Foundation
typealias P = SIMD2<Double>
let square = [P(0,0),P(1,0),P(1,1),P(0,1)]
func length2(_ p:P)->Double{hypot(p.x,p.y)}
struct H {
 let v:[Double]
 func callAsFunction(_ p:P)->P{
  let x = p.x,y = p.y
  return P(v[0]*x+v[1]*y+v[2],v[3]*x+v[4]*y+v[5])/(v[6]*x+v[7]*y+1)
 }
 // Least squares with pivoting. Coordinates are already normalized.
 init?(_ pairs:[(P,P)]){
  guard pairs.count>=4 else{return nil}
  var a = Array(repeating:Array(repeating:0.0,count:9),count:8)
  for (p,q) in pairs{
   let x = p.x,y = p.y,u = q.x,w = q.y
   for r in [[x,y,1,0,0,0,-u*x,-u*y,u],[0,0,0,x,y,1,-w*x,-w*y,w]] {
    for i in 0..<8{for j in 0...8{a[i][j] += r[i]*r[j]}}
   }
  }
  for i in 0..<8{
   var best = i
   for j in i..<8 where abs(a[j][i])>abs(a[best][i]){best = j}
   a.swapAt(i,best)
   let d = a[i][i];guard abs(d)>1e-11 else{return nil}
   for k in i...8{a[i][k] /= d}
   for j in 0..<8 where j != i{
    let f = a[j][i]
    for k in i...8{a[j][k] -= f*a[i][k]}
   }
  }
  v = a.map{$0[8]}
 }
}
struct Projection {
 let forward:H,back:H
 let corners:[P],error:Double
 init?(_ pairs:[(P,P)]){
  guard pairs.count>=4 else{return nil}
  var best = [(P,P)]()
  for _ in 0..<(pairs.count == 4 ? 1:100){
   guard let h = H(Array(pairs.shuffled().prefix(4))) else{continue}
   let inliers = pairs.filter{length2(h($0.0)-$0.1)<0.009}
   if inliers.count>best.count{best = inliers}
   if best.count == pairs.count{break}
  }
  guard best.count*5>=pairs.count*4,let f = H(best),let b = H(best.map{($0.1,$0.0)}) else{return nil}
  let c = square.map{b($0)}
  guard c.allSatisfy({(0...1).contains($0.x) && (0...1).contains($0.y)}),
   (0..<4).allSatisfy({i in
    let u = c[(i+1)%4]-c[i],v = c[(i+2)%4]-c[(i+1)%4]
    return u.x*v.y-u.y*v.x>0.025
   }) else{return nil}
  error = best.map{length2(f($0.0)-$0.1)}.reduce(0,+)/Double(best.count)
  guard error<0.006, pairs.allSatisfy({length2(f($0.0)-$0.1)<0.024}) else{return nil}
  forward = f;back = b;corners = c
 }
}
enum Tags{
 static let codes = [0xb532,0x0f9a,0x332d,0x9946,0x549e]
 static func corners(_ id:Int,_ aspect:Double)->[P]{
  let size = P(0.18/aspect,0.18)
  let x = [0,3].contains(id) ? 0.25*size.x:1-1.25*size.x
  let y = id<2 ? 0.25*size.y:1-1.25*size.y
  let origin = id == 4 ? (P(1,1)-size)/2:P(x,y)
  return square.map{origin+$0*size}
 }
 static func decode(_ pixels:[Int])->(Int,Int)?{
  guard pixels.count == 36,let lo = pixels.min(),let hi = pixels.max(),hi-lo>48 else{return nil}
  let cut = (hi+lo)/2
  var grid = pixels.map{$0>cut ? 1:0}
  for n in 0..<4{
   var value = 0,border = 0
   for i in 0..<36{
    if i%6 == 0 || i%6 == 5 || i<6 || i>=30{border += grid[i]}
    else{value = value*2+grid[i]}
   }
   if border<=1,let id = codes.firstIndex(of:value){return(id,n)}
   grid = (0..<36).map{grid[($0%6)*6+5-$0/6]}
  }
  return nil
 }
}
