import Foundation
import CryptoKit
import Security

final class Link:NSObject,URLSessionDelegate,@unchecked Sendable {
 private var pin = "", token = ""
 private var socket:URLSessionWebSocketTask?
 private var session:URLSession?
 private var seq = 0, last = 0
 private var address = "",retry = 0,serial = 0
 private var watchdog:Timer?
 private func monitor(_ s:URLSessionWebSocketTask){
  watchdog?.invalidate()
  watchdog = Timer.scheduledTimer(withTimeInterval:5,repeats:false){[weak self] _ in self?.lost(s)}
 }
 var event:((String,[String:Any])->Void)?
 var active:Bool { socket != nil }
 func connect(_ code:String){
  let fields = code.trimmingCharacters(in:.whitespacesAndNewlines).components(separatedBy:"|")
  guard fields.count == 3, fields[1].count == 64, fields[2].count == 32 else {return}
  let ip = fields[0].components(separatedBy:".").compactMap{UInt8($0)}
  guard ip.count == 4, ip.map({String($0)}).joined(separator:".") == fields[0],
   ip[0] == 10 || (ip[0] == 192 && ip[1] == 168) || (ip[0] == 172 && (16...31).contains(ip[1])),
   let url = URL(string:"wss://"+fields[0]+":9443/") else {return}
  close();address = fields[0];pin = fields[1];token = fields[2];seq = 0;last = 0
  session = URLSession(configuration:.ephemeral,delegate:self,delegateQueue:.main)
  guard let s = session?.webSocketTask(with:url) else{return}
  socket = s;s.maximumMessageSize = 4096;s.resume();receive(s)
  event?("CONNECTING",[:])
 }
 func urlSession(_ session:URLSession,didReceive challenge:URLAuthenticationChallenge,completionHandler:@escaping (URLSession.AuthChallengeDisposition, URLCredential?)->Void){
  guard session === self.session,challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
   let trust = challenge.protectionSpace.serverTrust,
   let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],let cert = chain.first,
   SHA256.hash(data:SecCertificateCopyData(cert) as Data).map({String(format:"%02x",$0)}).joined() == pin
  else{completionHandler(.cancelAuthenticationChallenge,nil);return}
  completionHandler(.useCredential,URLCredential(trust:trust))
 }
 func close(){serial += 1;watchdog?.invalidate();Ticket.clear();socket?.cancel(with:.goingAway,reason:nil);socket = nil;session?.invalidateAndCancel();session = nil;token = "";pin = ""}
 func send(_ type:String,_ body:[String:Any] = [:]){
  guard let s = socket else{return}
  seq += 1
  var msg = body;msg["type"] = type;msg["protocolVersion"] = 1;msg["sequence"] = seq
  msg["timestamp"] = Int(Date().timeIntervalSince1970*1000)
  guard let data = try? JSONSerialization.data(withJSONObject:msg) else{return}
  s.send(.string(String(decoding:data,as:UTF8.self))){[weak self] error in
   if error != nil {DispatchQueue.main.async{self?.lost(s)}}
  }
 }
 private func lost(_ s:URLSessionWebSocketTask){guard socket === s else{return}
  let code = Ticket.read()
  close()
  if let code,retry<3{
   retry += 1;let id = serial
   event?("RETRY",[:])
   DispatchQueue.main.asyncAfter(deadline:.now()+Double(retry)*1.5){[weak self] in
    guard let self,self.serial == id else{return}
    self.connect(code);Ticket.save(code)
   }
  }else{retry = 0;event?("DISCONNECT",[:])}}
 private func receive(_ s:URLSessionWebSocketTask){
  s.receive{[weak self] result in DispatchQueue.main.async{
   guard let self, self.socket === s else{return}
   guard case let .success(.string(str)) = result,
    let msg = try? JSONSerialization.jsonObject(with:Data(str.utf8)) as? [String:Any],
    msg["protocolVersion"] as? Int == 1,let n = msg["sequence"] as? Int,n>self.last,
    let kind = msg["type"] as? String else{self.lost(s);return}
   self.last = n
   switch kind {
   case "HELLO":self.send("AUTH",["token":self.token]);self.token = ""
   case "AUTH_RESULT":
    if let key = msg["resume"] as? String{Ticket.save(self.address+"|"+self.pin+"|"+key);self.retry = 0}
   case "PING":self.monitor(s);self.event?("PING",msg);self.send("PONG",["echo":msg["timestamp"] ?? 0])
   default:self.event?(kind,msg)
   }
   self.receive(s)
  }}
 }
}
