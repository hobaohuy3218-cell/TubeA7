import Foundation

final class InvidiousService {
    static let shared = InvidiousService()

    private let customURLKey = "TubeA7.CustomInvidiousURL"
    private let preferredQualityKey = "TubeA7.PreferredQuality"
    private let historyKey = "TubeA7.WatchHistory"
    private let savedKey = "TubeA7.SavedVideos"

    let fallbackInstances: [String] = [
        "[https://inv.nadeko.net](https://inv.nadeko.net)",
        "[https://invidious.nerdvpn.de](https://invidious.nerdvpn.de)",
        "[https://invidious.f5.si](https://invidious.f5.si)",
        "[https://yewtu.be](https://yewtu.be)",
        "[https://vid.puffyan.us](https://vid.puffyan.us)",
        "[https://invidious.privacyredirect.com](https://invidious.privacyredirect.com)"
    ]

    private var currentInstanceIndex: Int = 0
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10.0
        config.timeoutIntervalForResource = 15.0
        config.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPad; CPU OS 10_3_3 like Mac OS X) AppleWebKit/603.3.8 (KHTML, like Gecko) Mobile/14G60"
        ]
        self.session = URLSession(configuration: config)
    }

    var customBaseURL: String? {
        get {
            let saved = UserDefaults.standard.string(forKey: customURLKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return (saved?.isEmpty == false) ? saved : nil
        }
        set {
            let cleaned = newValue?.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            UserDefaults.standard.set(cleaned, forKey: customURLKey)
        }
    }

    var currentBaseURL: String {
        if let custom = customBaseURL, !custom.isEmpty {
            return custom
        }
        return fallbackInstances[currentInstanceIndex % fallbackInstances.count]
    }

    var preferredQuality: String {
        get {
            return UserDefaults.standard.string(forKey: preferredQualityKey) ?? "720p"
        }
        set {
            UserDefaults.standard.set(newValue, forKey: preferredQualityKey)
        }
    }

    private func orderedInstances() -> [String] {
        var list: [String] = []
        if let custom = customBaseURL, !custom.isEmpty {
            list.append(custom)
        }
        for i in 0..<fallbackInstances.count {
            let idx = (currentInstanceIndex + i) % fallbackInstances.count
            let candidate = fallbackInstances[idx]
            if !list.contains(candidate) {
                list.append(candidate)
            }
        }
        return list
    }

    private func requestJSON<T: Decodable>(pathAndQuery: String, instanceQueue: [String], completion: @escaping (Result<T, Error>) -> Void) {
        guard !instanceQueue.isEmpty else {
            let err = NSError(domain: "InvidiousService", code: -1001, userInfo: [NSLocalizedDescriptionKey: "Tất cả máy chủ Invidious đều không phản hồi. Vui lòng đổi URL trong tab Bạn -> Cài đặt."])
            DispatchQueue.main.async { completion(.failure(err)) }
            return
        }

        var remaining = instanceQueue
        let base = remaining.removeFirst()
        let fullString = base + pathAndQuery

        guard let url = URL(string: fullString) else {
            requestJSON(pathAndQuery: pathAndQuery, instanceQueue: remaining, completion: completion)
            return
        }

        let task = session.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self else { return }

            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                self.advanceInstanceIfNeeded(failedBase: base)
                self.requestJSON(pathAndQuery: pathAndQuery, instanceQueue: remaining, completion: completion)
                return
            }

            guard error == nil, let data = data, !data.isEmpty else {
                self.advanceInstanceIfNeeded(failedBase: base)
                self.requestJSON(pathAndQuery: pathAndQuery, instanceQueue: remaining, completion: completion)
                return
            }

            do {
                let decoded = try JSONDecoder().decode(T.self, from: data)
                DispatchQueue.main.async {
                    completion(.success(decoded))
                }
            } catch {
                self.advanceInstanceIfNeeded(failedBase: base)
                self.requestJSON(pathAndQuery: pathAndQuery, instanceQueue: remaining, completion: completion)
            }
        }
        task.resume()
    }

    private func advanceInstanceIfNeeded(failedBase: String) {
        if let idx = fallbackInstances.firstIndex(of: failedBase) {
            currentInstanceIndex = (idx + 1) % fallbackInstances.count
        }
    }

    // MARK: - API Endpoints

    func fetchTrending(type: String? = nil, completion: @escaping (Result<[VideoItem], Error>) -> Void) {
        var path = "/api/v1/trending?region=VN"
        if let t = type, !t.isEmpty {
            path += "&type=\(t)"
        }
        requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), completion: completion)
    }

    func searchVideos(query: String, sortBy: String = "relevance", type: String = "video", completion: @escaping (Result<[VideoItem], Error>) -> Void) {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let path = "/api/v1/search?q=\(encoded)&region=VN&sort_by=\(sortBy)&type=\(type)"
        requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), completion: completion)
    }

    func fetchVideoDetail(videoId: String, completion: @escaping (Result<VideoDetailResponse, Error>) -> Void) {
        let path = "/api/v1/videos/\(videoId)?region=VN"
        requestJSON(pathAndQuery: path, instanceQueue: orderedInstances(), completion: completion)
    }

    // MARK: - Local History & Saved Videos

    func getHistory() -> [VideoItem] {
        guard let data = UserDefaults.standard.data(forKey: historyKey),
              let items = try? JSONDecoder().decode([VideoItem].self, from: data) else {
            return []
        }
        return items
    }

    func addToHistory(_ item: VideoItem) {
        var current = getHistory().filter { $0.videoId != item.videoId }
        current.insert(item, at: 0)
        if current.count > 40 {
            current = Array(current.prefix(40))
        }
        if let data = try? JSONEncoder().encode(current) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    func clearHistory() {
        UserDefaults.standard.removeObject(forKey: historyKey)
    }

    func getSavedVideos() -> [VideoItem] {
        guard let data = UserDefaults.standard.data(forKey: savedKey),
              let items = try? JSONDecoder().decode([VideoItem].self, from: data) else {
            return []
        }
        return items
    }

    func toggleSaveVideo(_ item: VideoItem) -> Bool {
        var current = getSavedVideos()
        if let idx = current.firstIndex(where: { $0.videoId == item.videoId }) {
            current.remove(at: idx)
            if let data = try? JSONEncoder().encode(current) {
                UserDefaults.standard.set(data, forKey: savedKey)
            }
            return false
        } else {
            current.insert(item, at: 0)
            if let data = try? JSONEncoder().encode(current) {
                UserDefaults.standard.set(data, forKey: savedKey)
            }
            return true
        }
    }

    func isVideoSaved(videoId: String) -> Bool {
        return getSavedVideos().contains(where: { $0.videoId == videoId })
    }
}
