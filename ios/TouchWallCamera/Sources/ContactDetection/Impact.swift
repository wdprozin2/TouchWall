#if canImport(AVFoundation)
import AVFoundation
import Accelerate
final class Impact {
 private let audio = AVAudioEngine()
 private var installed = false,enabled = false
 private(set) var last = -1.0
 func start(){
  enabled = true
  AVAudioSession.sharedInstance().requestRecordPermission{[weak self] ok in
   DispatchQueue.main.async{
    guard let self,self.enabled,ok,!self.installed else{return}
    do{
     let session = AVAudioSession.sharedInstance()
     try session.setCategory(.playAndRecord,options:[.mixWithOthers,.defaultToSpeaker])
     try session.setActive(true)
     let input = self.audio.inputNode
     guard input.outputFormat(forBus:0).sampleRate>0 else{return}
     var noise:Float = 0.02
     input.installTap(onBus:0,bufferSize:512,format:nil){[weak self] buffer,_ in
      guard buffer.frameLength>0,let samples = buffer.floatChannelData?[0] else{return}
      var peak:Float = 0,rms:Float = 0
      vDSP_maxmgv(samples,1,&peak,vDSP_Length(buffer.frameLength))
      vDSP_rmsqv(samples,1,&rms,vDSP_Length(buffer.frameLength))
      if peak>max(0.08,noise*6),peak>rms*3{
       let stamp = ProcessInfo.processInfo.systemUptime
       DispatchQueue.main.async{self?.last = stamp}
      }
      noise = 0.96*noise+0.04*rms
     }
     self.installed = true;try self.audio.start()
    }catch{self.stop()}
   }
  }
 }
 func stop(){
  enabled = false;last = -1
  if installed{audio.inputNode.removeTap(onBus:0);audio.stop();installed = false;try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)}
 }
}
#endif
