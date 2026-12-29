import ARKit
import AVFoundation
import SwiftUI
import CoreImage
import simd

enum Mode {case qr,waiting,connected,markers,manual,wall,training,live,paused}
final class Camera:NSObject,ObservableObject,ARSessionDelegate{
 @Published var dual = false
 @Published var secondJoints = [P]()
 var pinch = Pinch()
 let discovery = Discovery(),impact = Impact()
 @Published var display = 0
 @Published var sound = false
 @Published var historyMM = [Double]()
 private var brightness:CGFloat?
 func dim(_ on:Bool){
  if on{if brightness == nil{brightness = UIScreen.main.brightness};UIScreen.main.brightness = 0.12}
  else if let saved = brightness{UIScreen.main.brightness = saved;brightness = nil}
 }
 private var profileKey:String{"calibration."+String(UserDefaults.standard.integer(forKey:"slot"))}
 let prefs = UserDefaults.standard
 @Published var ping = 0
 let session = ARSession(),link = Link(),sensor = Sensor()
 let worker = DispatchQueue(label:"wall.rgbd",qos:.userInitiated)
 private let ci = CIContext(options:[.cacheIntermediates:false])
 @Published var image:CGImage?
 @Published var mode = Mode.qr
 @Published var message = "Scan the Receiver QR code"
 @Published var corners = [P]()
 @Published var joints = [P]()
 @Published var stats = ""
 @Published var geometry = ""
 @Published var fps = 0
 @Published var active = false
 @Published var hidden = false
 var engine = ContactDetectionEngine(),profile = Profile()
 var aspect = 16.0/9,projection:Projection?,plane:Plane?,pose:Pose?
 var badPlane = 0,lastCheck = 0.0
 var widthMM = 0.0,heightMM = 0.0
 var frames = [[V?]](),history = [(P,Double)]()
 var busy = false,started = false,last = 0.0,second = 0.0,total = 0,epoch = 0
 var withdrew = false,confirmed = false
 var candidate:Projection?,consistent = 0,unstable = 0
 override init(){
  super.init();session.delegate = self;session.delegateQueue = .main
  link.event = {[weak self] kind,data in self?.network(kind,data)}
 }
 func start(){
  guard !started else{return}
  guard ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) else{message = "LiDAR unavailable on this device";return}
  if AVCaptureDevice.authorizationStatus(for:.video) == .notDetermined{
   AVCaptureDevice.requestAccess(for:.video){[weak self] _ in DispatchQueue.main.async{self?.start()}};return
  }
  guard AVCaptureDevice.authorizationStatus(for:.video) == .authorized else{message = "Allow camera access in Settings";return}
  discovery.start{[weak self] count in
   if let self,self.mode == .qr,count>0{self.message = "Receivers found: \(count) • scan the QR code"}
  }
  started = true;UIApplication.shared.isIdleTimerDisabled = true;UIDevice.current.isBatteryMonitoringEnabled = true
  let config = ARWorldTrackingConfiguration();config.frameSemantics = [.sceneDepth];config.planeDetection = [.vertical]
  session.run(config,options:[.resetTracking,.removeExistingAnchors])
 }
 func stop(){
  guard started else{return}
  impact.stop();sound = false;dim(false);discovery.stop();started = false;reset();session.pause();UIApplication.shared.isIdleTimerDisabled = false
 }
 func reset(){
  pause();link.close();mode = .qr;message = "Scan the Receiver QR code";corners = [];joints = [];geometry = "";stats = "";projection = nil;pose = nil;plane = nil
 }
 func pause(){
  epoch += 1;impact.stop();cancel();link.send("PAUSE");mode = .paused;message = "Paused • check alignment"
 }
 func cancel(){
  if let e = engine.lost(){link.send(e)}
  pinch = Pinch();secondJoints = [];active = false;joints = [];history.removeAll()
 }
 func calibrate(_ manual:Bool){
  pause();link.send("CALIBRATION_START");mode = manual ? .manual:.markers
  corners = [];geometry = "";stats = "";profile = Profile();frames = [];pose = nil;projection = nil;plane = nil;consistent = 0;candidate = nil
  message = manual ? "Tap the outer corners ↖ ↗ ↘ ↙":"Frame all 5 markers"
 }
 func select(_ p:P){
  guard mode == .manual,corners.count<4 else{return}
  corners.append(p)
  if corners.count == 4{
   if let pr = Projection(Array(zip(corners,square))),let cam = session.currentFrame?.camera{wall(pr,cam)}
   else{corners = [];message = "Invalid geometry • repeat ↖ ↗ ↘ ↙"}
  }
 }
 func wall(_ pr:Projection,_ camera:ARCamera){
  pose = Pose(transform:camera.transform);projection = pr;corners = pr.corners
  mode = .wall;message = "Clear the wall and keep the mount still";frames = [];unstable = 0
 }
 func target(){
  confirmed = false;withdrew = false;history = []
  link.send("CALIBRATION_DATA",["target":profile.index])
  message = "Target \(profile.index+1)/9 • start 8 cm away and touch the target"
 }
 func network(_ kind:String,_ data:[String:Any]){
  switch kind{
  case "PING":
   ping = data["rtt"] as? Int ?? 0
   link.send("DEVICE_INFO",["fps":fps,"coverage":Int((plane?.coverage ?? 0)*100)])
  case "RETRY":pause();mode = .waiting;message = "Network lost • reconnecting"
  case "CONNECTING":mode = .waiting;message = "Confirm using the projector remote"
  case "CAPABILITIES":
   guard let w = data["width"] as? Double,let h = data["height"] as? Double,w>=h,h>0 else{reset();return}
   aspect = w/h;mode = .connected;message = "Connected • mount the iPhone"
  case "CALIBRATION_DATA":
   guard mode == .training,!confirmed,withdrew,data["target"] as? Int == profile.index else{return}
   if profile.confirm(history){
    if prefs.bool(forKey:"reuse"),let data = prefs.data(forKey:profileKey),let saved = try? JSONDecoder().decode(SavedProfile.self,from:data),let plane,let valid = saved.validated(corners,plane.d,profile){profile = valid}
    confirmed = true;message = "Confirmed • pull back at least 6 cm"}
   else{message = "Hold your finger on the target longer and press OK"}
  case "DISCONNECT":reset()
  default:break
  }
 }
 func session(_ session:ARSession,didFailWithError error:Error){pause();message = error.localizedDescription}
 func sessionWasInterrupted(_ session:ARSession){pause()}
 func session(_ session:ARSession,didUpdate frame:ARFrame){
  let t = frame.timestamp,thermal = ProcessInfo.processInfo.thermalState
  let hz = max(10,min(60,prefs.object(forKey:"rate") as? Double ?? 30))
  guard started,!busy,t-last>=(thermal.rawValue>=2 ? 0.085:0.93/hz) else{return}
  if thermal == .critical {if mode != .paused{pause();message = "Critical temperature"};return}
  if [.wall,.training,.live].contains(mode),pose?.stable(frame.camera) != true{
   cancel();unstable += 1
   if unstable>3{pause();message = "Camera moved or tracking lost • recalibrate"}
   return
  }
  unstable = 0
  let size = frame.camera.imageResolution,rgb = P(size.width,size.height)
  last = t;busy = true;total += 1
  if t-second>=1{fps = total;total = 0;second = t}
  let useTwo = dual && mode == .live
  let layer = display
  let current = mode,version = epoch,a = aspect,pr = projection,pl = plane
  worker.async{[self] in
   let buffer = frame.capturedImage
   let image = CIImage(cvPixelBuffer:buffer).transformed(by:CGAffineTransform(scaleX:0.5,y:0.5))
   var rendered = ci.createCGImage(image,from:image.extent)
   let code = current == .qr ? sensor.code(frame):nil
   let marker = current == .markers ? sensor.markers(frame,aspect:a):nil
   let depth = [Mode.wall,.training,.live].contains(current) ? Depth(frame):nil
   var finger = [Finger]()
   if let depth,let pr,let pl,current == .live || current == .training{finger = sensor.fingers(frame,depth,pl,pr,rgb,useTwo)}
   if layer>0,let depth{rendered = depth.render(frame,confidence:layer==2)}
   let preview = rendered
   let result = finger
   DispatchQueue.main.async{[self] in
    busy = false
    guard started,version == epoch,mode == current,useTwo == (dual && mode == .live) else{return}
    self.image = preview
    if let code{link.connect(code)}
    if let (map,count) = marker{
     message = "\(count)/5 markers • keep the entire border visible"
     if count<4{message = "Move back until the border and all 5 markers are visible"}
     if count==5 && map==nil{message = "Unstable perspective • reduce tilt or glare"}
     if let map,case .normal = frame.camera.trackingState {
      if let old = candidate,zip(old.corners,map.corners).allSatisfy({length2($0-$1)<0.004}){consistent += 1}else{consistent = 0}
      candidate = map;corners = map.corners
      if consistent>=3{wall(map,frame.camera)}
     }else{consistent = 0}
    }
    guard [.wall,.training,.live].contains(current) else{return}
    guard let depth,let pr,ProcessInfo.processInfo.systemUptime-t<0.23 else{cancel();message = "Insufficient depth or late frame";return}
    if let pl,t-lastCheck>0.4{
     lastCheck = t
     let samples = depth.cloud(pr,rgb).compactMap{$0}
     let good = samples.filter{abs(pl.gap($0))<0.035}
     badPlane = good.count<125 ? badPlane+1:0
     if badPlane>0{
      cancel()
      if badPlane>=3{pause();message = "Wall reference lost • recalibrate"}
      return
     }
    }
    if badPlane>0 && current != .wall{return}
    if current == .wall{
     frames.append(depth.cloud(pr,rgb))
     if frames.count>=12{
      guard let plane = Plane.fit(frames) else{frames = [];message = "Unstable plane • move the iPhone closer";return}
      self.plane = plane;frames = [];badPlane = 0
      let c = pr.corners.map{plane.hit(depth.ray($0,rgb))}
      widthMM = Double(simd_distance(c[0],c[1]))*1000
      heightMM = Double(simd_distance(c[0],c[3]))*1000
      geometry = String(format:"%.2f × %.2f m   •   plane %.0f%%   •   residual %.2f%%",simd_distance(c[0],c[1]),simd_distance(c[0],c[3]),plane.coverage*100,pr.error*100)
      mode = .training;target()
     }
    }else if useTwo{
     guard result.count == 2 else{cancel();stats = "Keep both index fingers in view";return}
     joints = result[0].joints;secondJoints = result[1].joints
     if let gesture = pinch.process(result,profile,t){link.send("GESTURE",gesture)}
     active = pinch.started != nil;stats = active ? "Pinch in progress":"Two index fingers • pull back and touch"
    }else{track(result.first,t)}
   }
  }
 }
 func track(_ finger:Finger?,_ t:Double){
  guard let f = finger else{cancel();stats = "Index finger not found";return}
  joints = f.joints
  historyMM.append(f.mm);if historyMM.count>80{historyMM.removeFirst()}
  stats = String(format:"%.1f mm   •   %.0f%%   •   %@",f.mm,100*f.quality,engine.state.rawValue)
  if mode == .training{
   if confirmed{
    if f.mm>60{
     if profile.ready{
      if let plane,let data = try? JSONEncoder().encode(SavedProfile(corners:corners,distance:plane.d,profile:profile)){prefs.set(data,forKey:profileKey)}
      link.send("CALIBRATION_COMPLETE",["widthMM":widthMM,"heightMM":heightMM]);resume()
     }else{target()}
    }
    return
   }
   if f.mm>55{withdrew = true}
   if withdrew && f.quality>=0.72 && length2(f.point-profile.target)<0.065 && f.mm<44{
    history.append((f.point,f.mm));if history.count>7{history.removeFirst()}
    if history.count>=5{message = "Hold contact and press OK on the remote"}
   }else{history = []}
   return
  }
  let (p,gap) = profile.correct(f.point,f.mm)
  let confidence = min(1,f.quality + (sound && abs(t-impact.last)<0.09 && abs(gap)<5 ? 0.035:0))
  if let event = engine.step(t,p,gap,confidence){
   if event == "TOUCH_CANCEL"{link.send(event)}
   else{
    let contact:[String:Any] = ["id":1,"x":engine.point.x,"y":engine.point.y,"distanceMm":gap,"confidence":confidence]
    link.send(event,["contacts":[contact]])
   }
  }
  active = engine.active
 }
 func resume(){
  guard profile.ready,let cam = session.currentFrame?.camera,pose?.stable(cam)==true else{message = "Recalibrate the projection";return}
  engine.threshold = UserDefaults.standard.object(forKey:"limit") as? Double ?? 5
  engine.debounce = UserDefaults.standard.object(forKey:"delay") as? Double ?? 0.055
  engine.release = max(engine.threshold+5,prefs.object(forKey:"release") as? Double ?? 16)
  engine.minimum = prefs.object(forKey:"confidence") as? Double ?? 0.72
  if sound{impact.start()}
  mode = .live;link.send("RESUME");message = "Sensor active • touch the green target"
 }
}
