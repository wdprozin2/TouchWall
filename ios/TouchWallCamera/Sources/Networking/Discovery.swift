import Network
import Security
import Foundation
final class Discovery{
 private var browser:NWBrowser?
 func start(_ found:@escaping(Int)->Void){
  stop()
  let b = NWBrowser(for:.bonjour(type:"_touchwall._tcp",domain:nil),using:.tcp)
  b.browseResultsChangedHandler = {results,_ in found(results.count)}
  b.start(queue:.main);browser = b
 }
 func stop(){browser?.cancel();browser = nil}
}
// Only a short-lived reconnect credential, never the original QR secret.
enum Ticket{
 private static var query:[String:Any]{
  [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"br.touchwall.resume",kSecAttrAccount as String:"current"]
 }
 static func clear(){SecItemDelete(query as CFDictionary)}
 static func save(_ value:String){
  clear();var q = query
  q[kSecValueData as String] = Data(value.utf8)
  q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
  SecItemAdd(q as CFDictionary,nil)
 }
 static func read()->String?{
  var q = query;q[kSecReturnData as String] = true
  var data:CFTypeRef?
  guard SecItemCopyMatching(q as CFDictionary,&data) == errSecSuccess,let d = data as? Data else{return nil}
  return String(data:d,encoding:.utf8)
 }
}
