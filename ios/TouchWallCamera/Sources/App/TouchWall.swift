import SwiftUI
@main struct TouchWall:App {
 @StateObject private var model = Camera()
 @Environment(\.scenePhase) var phase
 var body:some Scene { WindowGroup { Monitor(model:model).onAppear{model.start()}
  .onChange(of:phase){p in if p == .active {model.start()} else if p == .background{model.stop()}else if model.mode == .live{model.pause()}} } }
}
