import SwiftUI
struct Monitor:View {
 @ObservedObject var model:Camera
 @State var settings = false
 @AppStorage("reuse") var reuse = false
 @AppStorage("slot") var slot = 0
 @State var dim = false
 @State var code = ""
 @AppStorage("release") var release = 16.0
 @AppStorage("confidence") var confidence = 0.72
 @AppStorage("rate") var rate = 30.0
 @AppStorage("limit") var limit = 5.0
 @AppStorage("delay") var delay = 0.055
 var color:Color{model.active ? .green:model.engine.state == .approaching ? .yellow:.blue}
 var body:some View{
  ZStack{
   Color(red:0.035,green:0.043,blue:0.063).ignoresSafeArea()
   if let image = model.image{
    Image(decorative:image,scale:1).resizable().scaledToFit()
     .overlay{GeometryReader{g in
      let w = g.size.width,h = g.size.height
      if !model.hidden{
       Canvas{ctx,_ in
        func draw(_ points:[P],_ color:Color,_ closed:Bool){
         var path = Path()
         for (i,p) in points.enumerated(){
          let q = CGPoint(x:p.x*w,y:p.y*h)
          if i==0{path.move(to:q)}else{path.addLine(to:q)}
          ctx.fill(Path(ellipseIn:CGRect(x:q.x-5,y:q.y-5,width:10,height:10)),with:.color(color))
         }
         if closed{path.closeSubpath()}
         ctx.stroke(path,with:.color(color),lineWidth:2)
        }
        draw(model.corners,.white,model.corners.count==4);draw(model.joints,model.dual ? .purple:color,false);draw(model.secondJoints,.purple,false)
       }
      }
      Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded{e in model.select(P(e.location.x/w,e.location.y/h))})
     }}
   }
   VStack{
    if !model.hidden{
     HStack{
      VStack(alignment:.leading,spacing:3){
       Label("TouchWall",systemImage:"hand.point.up.left.fill").bold()
       Text(model.message).font(.subheadline)
       if !model.geometry.isEmpty{Text(model.geometry).font(.caption.monospacedDigit())}
      }.padding(12).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:16))
      Spacer()
      VStack(alignment:.trailing){
       Text("\(model.fps) fps   •   \(model.ping) ms   •   \(Int(UIDevice.current.batteryLevel*100))%   •   T\(ProcessInfo.processInfo.thermalState.rawValue)")
       Text(model.stats).foregroundStyle(color)
       if model.display>0{
        Canvas{ctx,g in
         var path = Path()
         for (i,value) in model.historyMM.enumerated(){
          let p = CGPoint(x:Double(i)*g.width/80,y:g.height*(1-min(value/120,1)))
          if i==0{path.move(to:p)}else{path.addLine(to:p)}
         }
         ctx.stroke(path,with:.color(.green),lineWidth:2)
        }.frame(width:145,height:38)
       }
      }.font(.caption.monospacedDigit()).padding(10).background(.black.opacity(0.75),in:RoundedRectangle(cornerRadius:12))
     }
    }
    Spacer()
    HStack{
     if model.mode == .live && !model.hidden{
      Menu("Navigate"){
       Button("Back"){model.link.send("GESTURE",["name":"BACK"])}
       Button("Home"){model.link.send("GESTURE",["name":"HOME"])}
       Button("Recents"){model.link.send("GESTURE",["name":"RECENTS"])}
      }
     }
     if model.mode == .live{Button("Pause",role:.destructive){model.pause()}}
     if !model.hidden{
      if [.connected,.paused,.wall,.markers,.manual,.training].contains(model.mode){
       Button("Calibrate"){model.calibrate(false)}
       Button("Manual"){model.calibrate(true)}
      }
      if model.mode == .paused && model.profile.ready{Button("Resume"){model.resume()}}
      if model.mode != .qr{Button("Disconnect"){model.reset()}}
      Button{settings = true}label:{Image(systemName:"slider.horizontal.3")}
     }
     Button{model.hidden.toggle()}label:{Image(systemName:model.hidden ? "eye":"eye.slash")}
    }.buttonStyle(.borderedProminent)
   }.padding(12)
  }.preferredColorScheme(.dark)
  .sheet(isPresented:$settings){
   NavigationStack{Form{
    Section("Manual pairing"){
     TextField("IP|SHA-256|token",text:$code).textInputAutocapitalization(.never).autocorrectionDisabled()
     Button("Connect"){model.reset();model.link.connect(code);code = "";settings = false}
    }
    Section("Sensors"){
     Toggle("Two-hand pinch",isOn:$model.dual).onChange(of:model.dual){_ in model.cancel()}
     Picker("Image",selection:$model.display){Text("RGB").tag(0);Text("LiDAR").tag(1);Text("Confidence").tag(2)}
     Toggle("Dim screen",isOn:$dim).onChange(of:dim){model.dim($0)}
     Toggle("Local tap sound detection",isOn:$model.sound).onChange(of:model.sound){v in if v{model.impact.start()}else{model.impact.stop()}}
    }
    Section("Profile"){
     Picker("User",selection:$slot){ForEach(0..<4,id:\.self){n in Text("Profile \(n+1)").tag(n)}}
     Toggle("Reuse after validating the first target",isOn:$reuse)
    }
    Section("Apply on resume"){
     Text("Tolerance: \(Int(limit)) mm");Slider(value:$limit,in:2...9,step:1)
     Text("Confirmation: \(Int(delay*1000)) ms");Slider(value:$delay,in:0.035...0.15,step:0.005)
     Text("Release: \(Int(release)) mm");Slider(value:$release,in:14...35,step:1)
     Text("Confidence: \(Int(confidence*100))%");Slider(value:$confidence,in:0.72...0.95,step:0.01)
     Text("Limit: \(Int(rate)) fps");Slider(value:$rate,in:10...60,step:5)
     Button("High precision"){limit = 3;delay = 0.085;confidence = 0.84;rate = 30}
     Button("Low latency"){limit = 5;delay = 0.035;confidence = 0.72;rate = 60}
     Button("Power saving"){rate = 15;delay = 0.07}
     Button("Reset"){limit = 5;delay = 0.055;release = 16;confidence = 0.72;rate = 30}
    }
   }.navigationTitle("Settings").toolbar{Button("Close"){settings = false}}}
  }
 }
}
