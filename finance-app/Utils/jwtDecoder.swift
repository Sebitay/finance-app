import Foundation

struct JWTDecoder {
    static func isExpired(token: String) -> Bool {
        let parts = token.components(separatedBy: ".")
        guard parts.count == 3 else { return true }
        
        let payloadB64 = parts[1]
        let padded = padBase64(payloadB64)
        
        guard let payloadData = Data(base64Encoded: padded),
              let json = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any],
              let exp = json["exp"] as? TimeInterval else {
            return true
        }
        
        let expirationDate = Date(timeIntervalSince1970: exp)

        return Date().addingTimeInterval(60) >= expirationDate
    }
    
    private static func padBase64(_ base64: String) -> String {
        var padded = base64.replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        
        let length = Double(padded.lengthOfBytes(using: String.Encoding.utf8))
        let requiredLength = 4 * ceil(length / 4.0)
        let paddingLength = requiredLength - length
        
        if paddingLength > 0 {
            let padding = "".padding(toLength: Int(paddingLength), withPad: "=", startingAt: 0)
            padded += padding
        }
        
        return padded
    }
}