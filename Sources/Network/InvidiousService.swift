import Foundation

final class InvidiousService {
    static let shared = InvidiousService()

    private let customURLKey = "TubeA7.CustomInvidiousURL"
    private let preferredQualityKey = "TubeA7.PreferredQuality"
    private let historyKey = "TubeA7.WatchHistory"
    private let savedKey = "TubeA7.SavedVideos"

    // URL thuần, KHÔNG dùng cú pháp markdown [text](url).
    // Instance công khai hay chết/bị chặn, hãy thử trong Safari trước khi thêm.
    let fallbackInstances: [String] = [
        "https://inv.nadeko.net",
        "https://invidious.nerdvpn.de",
        "https://invidious.f5.si",
        "https://yewtu.be",
        "https://invidious.privacyredirect.com"
    ]

    private var currentInstanceIndex: Int = 0
    private let indexLock = NSLock()
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 8.0
        config.timeoutIntervalForResource = 40.0
        config.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPad; CPU OS 10_3_3 like Mac OS X) AppleWebKit/603.3.8 (KHTML, like Gecko) Mobile/14G60",
            "Accept": "application/json"
        ]
        self.session = URLSession(configuration: config, delegate: LegacyTLSHandler.shared, delegateQueue: nil)
    }

    // MARK: - URL helpers

    /// Làm sạch URL máy chủ: bỏ khoảng trắng, bóc cú pháp markdown "[x](url)",
    /// tự thêm https:// nếu thiếu, bỏ dấu "/" cuối. Trả về nil nếu không hợp lệ.
    static func normalizeBaseURL(_ raw: String) -> String? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        if s.hasPrefix("["), s.hasSuffix(")"), let open = s.range(of: "](") {
            s = String(s[open.upperBound..<s.index(before: s.endIndex)])
        }

        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s.removeLast() }
        if s.isEmpty { return nil }

        let lower = s.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            s = "https://" + s
        }

        guard let comps = URLComponents(string: s),
              let host = comps.host, !host.isEmpty, host.contains(".") else {
            return nil
        }
        return s
    }

    private static let queryValueAllowed: CharacterSet = {
        var cs = CharacterSet.urlQueryAllowed
        cs.remove(charactersIn: "&+=#;?/:@$,")
        return cs
    }()

    private static func encodeQueryValue(_ value: String) -> String {
        return value.addingPercentEncoding(withAllowedCharacters: queryValueAllowed) ?? value
    }

    private static func encodePathComponent(_ value: String) -> String {
        var cs = CharacterSet.urlPathAllowed
        cs.remove(charactersIn: "/")
        return value.addingPercentEncoding(withAllowedCharacters: cs) ?? value
    }

    // MARK: - Settings

    var customBaseURL: String? {
        get {
            guard let saved = UserDefaults.standard.string(forKey: customURLKey) else { return nil }
            return InvidiousService.normalizeBaseURL(saved)
        }
        set {
            if let value = newValue, let cleaned = InvidiousService.normalizeBaseURL(value) {
                UserDefaults.standard.set(cleaned, forKey: customURLKey)
            } else {
                UserDefaults.standard.removeObject(forKey: customURLKey)
            }
        }
    }

    var preferredQuality: String {
        get {
            return UserDefaults.standard.string(forKey: preferredQualityKey) ?? "720p"
        }
        set {
            UserDefaults.standard.set(newValue, forKey: preferredQualityKey)
        }
    }

    // MARK: - Instance management

    /// Danh sách mặc định đã được làm sạch (phòng khi ai đó dán lại URL kiểu markdown).
    private var instances: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for raw in fallbackInstances {
            if let url = InvidiousService.normalizeBaseURL(raw), !seen.contains(url) {
                seen.insert(url)
                result.append(url)
            }
        }
        return result
    }

    var currentBaseURL: String {
        if let custom = customBaseURL {
            return custom
        }
        let list = instances
        guard !list.isEmpty else { return "https://yewtu.be" }
        indexLock.lock()
        let idx = currentInstanceIndex
        indexLock.unlock()
        return list[idx % list.count]
    }

    /// Dùng cho LegacyTLSHandler: chỉ cho phép nới lỏng TLS với đúng các máy chủ của app.
    func isKnownHost(_ host: String) -> Bool {
        var all = instances
        if let custom = customBaseURL { all.append(custom) }
        let target = host.lowercased()
        return all.contains { URLComponents(string: $0)?.host?.lowercased() == target }
    }

    private func orderedInstances() -> [String] {
        var list: [String] = []
        if let custom = customBaseURL {
            list.append(custom)
        }
        let base = instances
        guard !base.isEmpty else { return list }

        indexLock.lock()
        let start = currentInstanceIndex
        indexLock.unlock()

        for i in 0..<base.count {
            let candidate = base[(start + i) % base.count]
            if !list.contains(candidate) {
                list.append(candidate)
            }
        }
        return list
    }

    private func markSuccess(base: String) {
        guard let idx = instances.firstIndex(of: base) else { return }
        indexLock.lock()
        currentInstanceIndex = idx
        indexLock.unlock()
    }

    private func markFailure(base: String) {
        let list = instances
        guard let idx = list.firstIndex(of: base), !list.isEmpty else { return }
        indexLock.lock()
        currentInstanceIndex = (idx + 1) % list.count
        indexLock.unlock()
    }

    // MARK: - Networking

    private func failure(base: String, reason: String) -> NSError {
        let host = URLComponents(string: base)?.host ?? base
        return NSError(domain: "InvidiousService", code: -2,
                       userInfo: [NSLocalizedDescriptionKey: "\(host): \(reason)"])
    }

    private func requestJSON<T: Decodable>(pathAndQuery: String,
                                           instanceQueue: [String],
                                           lastError: Error? = nil,
                                           cache: Bool = false,
                                           timeout: TimeInterval = 8,
                                           completion: @escaping (Result<T, Error>) -> Void) {
        guard let base = instanceQueue.first else {
            var message = "Tất cả máy chủ Invidious đều không phản hồi. Vui lòng đổi URL trong tab Bạn -> Cài đặt."
            if let last = lastError {
                message += "\nChi tiết:\n" + last.localizedDescription
            }
            let err = NSError(domain: "InvidiousService", code: -1001,
                              userInfo: [NSLocalizedDescriptionKey: message])
            DispatchQueue.main.async { completion(.failure(err)) }
            return
        }

        let remaining = Array(instanceQueue.dropFirst())

        guard let url = URL(string: base + pathAndQuery) else {
            let err = failure(base: base, reason: "URL không hợp lệ")
            requestJSON(pathAndQuery: pathAndQuery, instanceQueue: remaining, lastError: err, cache: cache, timeout: timeout, completion: completion)
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = timeout

        let task = session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            func tryNext(_ reason: String) {
                self.markFailure(base: base)
                let newErr = self.failure(base: base, reason: reason)
                let previous = lastError.map { $0.localizedDescription + "\n" } ?? ""
                let err = NSError(domain: "InvidiousService", code: -2,
                                  userInfo: [NSLocalizedDescriptionKey: previous + newErr.localizedDescription])
                self.requestJSON(pathAndQuery: pathAndQuery, instanceQueue: remaining, lastError: err, cache: cache, timeout: timeout, completion: completion)
            }

            if let error = error {
                tryNext(error.localizedDescription)
                return
            }

            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                tryNext("HTTP \(http.statusCode)")
                return
            }

            guard let data = data, !data.isEmpty else {
                tryNext("phản hồi rỗng")
                return
            }

            do {
                let decoded = try JSONDecoder().decode(T.self, from: data)
                self.markSuccess(base: base)
                if cache { self.writeCache(data, path: pathAndQuery) }
                DispatchQueue.main.async { completion(.success(decoded)) }
            } catch {
                tryNext("dữ liệu không đọc được (có thể instance đã tắt API)")
            }
        }
        task.resume()
    }

    // MARK: - Feed cache (hiện dữ liệu cũ ngay, làm mới ngầm)

    private func cacheFileURL(for path: String) -> URL? {
        guard let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let safe = path.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? String($0) : "_" }.joined()
        return dir.appendingPathComponent("tubea7_feed_" + String(safe.prefix(120)) + ".json")
    }

    private func writeCache(_ data: Data, path: String) {
        guard let url = cacheFileURL(for: path) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func readCache<T: Decodable>(path: String) -> T? {
        guard let url = cacheFileURL(for: path),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // MARK: - API Endpoints

    func fetchTrending(type: String? = nil, completion: @escaping (Result<[VideoItem], Error>) -> Void) {
        var path = "/api/v1/trending?region=VN"
        if let t = type, !t.isEmpty {
            path += "&type=" + InvidiousService.encodeQueryValue(t)
        }

        // Có cache: hiện ngay, rồi làm mới ngầm. completion có thể được gọi 2 lần
        // (lần 1 từ cache, lần 2 khi có dữ liệu mới). Lỗi mạng lúc làm mới thì bỏ qua.
        if let cached: [VideoItem] = readCache(path: path), !cached.isEmpty {
            DispatchQueue.main.async { completion(.success(cached)) }
            requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), cache: true) { (result: Result<[VideoItem], Error>) in
                if case .success = result { completion(result) }
            }
            return
        }

        requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), cache: true, completion: completion)
    }

    func searchVideos(query: String, sortBy: String = "relevance", type: String = "video",
                      completion: @escaping (Result<[VideoItem], Error>) -> Void) {
        let q = InvidiousService.encodeQueryValue(query)
        let sort = InvidiousService.encodeQueryValue(sortBy)
        let t = InvidiousService.encodeQueryValue(type)
        let path = "/api/v1/search?q=\(q)&region=VN&sort_by=\(sort)&type=\(t)"
        requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), completion: completion)
    }

    func fetchVideoDetail(videoId: String, completion: @escaping (Result<VideoDetailResponse, Error>) -> Void) {
        let id = InvidiousService.encodePathComponent(videoId)
        // local=true: instance làm proxy cho link stream (link gốc của YouTube bị khoá theo IP của instance)
        let path = "/api/v1/videos/\(id)?region=VN&local=true"
        // Lấy chi tiết video (kèm link proxy) thường mất lâu hơn các API khác nên cho 20 giây mỗi máy chủ.
        requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), timeout: 20, completion: completion)
    }

    // MARK: - Local History & Saved Videos

    private func loadList(key: String) -> [VideoItem] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let items = try? JSONDecoder().decode([VideoItem].self, from: data) else {
            return []
        }
        return items
    }

    private func storeList(_ items: [VideoItem], key: String) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func getHistory() -> [VideoItem] {
        return loadList(key: historyKey)
    }

    func addToHistory(_ item: VideoItem) {
        var current = getHistory().filter { $0.videoId != item.videoId }
        current.insert(item, at: 0)
        if current.count > 40 {
            current = Array(current.prefix(40))
        }
        storeList(current, key: historyKey)
    }

    func clearHistory() {
        UserDefaults.standard.removeObject(forKey: historyKey)
    }

    func getSavedVideos() -> [VideoItem] {
        return loadList(key: savedKey)
    }

    @discardableResult
    func toggleSaveVideo(_ item: VideoItem) -> Bool {
        var current = getSavedVideos()
        if let idx = current.firstIndex(where: { $0.videoId == item.videoId }) {
            current.remove(at: idx)
            storeList(current, key: savedKey)
            return false
        } else {
            current.insert(item, at: 0)
            storeList(current, key: savedKey)
            return true
        }
    }

    func isVideoSaved(videoId: String) -> Bool {
        return getSavedVideos().contains(where: { $0.videoId == videoId })
    }
}
