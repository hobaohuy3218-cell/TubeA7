import Foundation
import Security

/// iOS 10 không có chứng chỉ gốc ISRG Root X1 (Let's Encrypt), nên nhiều máy chủ
/// Invidious báo lỗi chứng chỉ dù vẫn hoạt động bình thường.
///
/// Tuỳ chọn này TẮT mặc định. Khi bật, app chấp nhận chứng chỉ không xác thực được
/// nhưng CHỈ với các máy chủ Invidious của chính app (xem InvidiousService.isKnownHost).
/// Chứng chỉ hợp lệ vẫn đi đường kiểm tra bình thường.
final class LegacyTLSHandler: NSObject, URLSessionDelegate {
    static let shared = LegacyTLSHandler()

    private let allowKey = "TubeA7.AllowLegacyTLS"

    var isEnabled: Bool {
        get { return UserDefaults.standard.bool(forKey: allowKey) }
        set { UserDefaults.standard.set(newValue, forKey: allowKey) }
    }

    func urlSession(_ session: URLSession,
                    didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace

        guard isEnabled,
              space.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = space.serverTrust,
              InvidiousService.shared.isKnownHost(space.host) else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        var result = SecTrustResultType.invalid
        let status = SecTrustEvaluate(trust, &result)

        if status == errSecSuccess && (result == .unspecified || result == .proceed) {
            completionHandler(.performDefaultHandling, nil)
        } else {
            completionHandler(.useCredential, URLCredential(trust: trust))
        }
    }
}
