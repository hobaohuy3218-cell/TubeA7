import UIKit

final class ImageLoader {
    static let shared = ImageLoader()

    // Giới hạn nghiêm ngặt 35MB cache và tối đa 90 ảnh trong RAM cho iPad Air 1 (1GB RAM)
    private let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 35 * 1024 * 1024
        c.countLimit = 90
        return c
    }()

    private let session: URLSession
    private var runningTasks: [String: URLSessionDataTask] = [:]
    private var activeTokens = Set<String>()
    private let lock = NSLock()

    private static let videoIdRegex = try? NSRegularExpression(pattern: "/vi/([A-Za-z0-9_-]{11})/", options: [])

    private init() {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.urlCache = URLCache(memoryCapacity: 10 * 1024 * 1024, diskCapacity: 60 * 1024 * 1024, diskPath: "tubea7_img_cache")
        config.timeoutIntervalForRequest = 12
        self.session = URLSession(configuration: config, delegate: LegacyTLSHandler.shared, delegateQueue: nil)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }

    @objc private func handleMemoryWarning() {
        clearMemoryCache()
    }

    func clearMemoryCache() {
        cache.removeAllObjects()
    }

    // MARK: - Public API

    /// Trả về token để huỷ khi cell bị tái sử dụng. Nếu ảnh có sẵn trong cache,
    /// completion được gọi ngay và token là nil.
    @discardableResult
    func loadImage(from urlString: String?, targetSize: CGSize? = nil, completion: @escaping (UIImage?) -> Void) -> String? {
        guard let rawUrl = urlString?.trimmingCharacters(in: .whitespacesAndNewlines), !rawUrl.isEmpty else {
            completion(nil)
            return nil
        }

        let normalizedUrl: String
        if rawUrl.hasPrefix("//") {
            normalizedUrl = "https:" + rawUrl
        } else if rawUrl.hasPrefix("/") {
            normalizedUrl = InvidiousService.shared.currentBaseURL + rawUrl
        } else {
            normalizedUrl = rawUrl
        }

        let cacheKey = normalizedUrl as NSString
        if let cached = cache.object(forKey: cacheKey) {
            completion(cached)
            return nil
        }

        let candidates = buildCandidates(for: normalizedUrl)
        let token = UUID().uuidString

        lock.lock()
        activeTokens.insert(token)
        lock.unlock()

        attempt(candidates: candidates, index: 0, token: token, cacheKey: cacheKey,
                targetSize: targetSize, completion: completion)
        return token
    }

    func cancelLoad(token: String?) {
        guard let token = token else { return }
        lock.lock()
        activeTokens.remove(token)
        let task = runningTasks.removeValue(forKey: token)
        lock.unlock()
        task?.cancel()
    }

    // MARK: - Internals

    /// Thử URL gốc trước. Nếu hỏng (thường là thumbnail của livestream hoặc ảnh qua proxy
    /// của instance), thử lấy thẳng từ i.ytimg.com với nhiều kích thước.
    private func buildCandidates(for url: String) -> [String] {
        var list = [url]
        if let regex = ImageLoader.videoIdRegex,
           let match = regex.firstMatch(in: url, options: [], range: NSRange(location: 0, length: (url as NSString).length)),
           match.numberOfRanges > 1 {
            let id = (url as NSString).substring(with: match.range(at: 1))
            let fallbacks = [
                "https://i.ytimg.com/vi/\(id)/mqdefault.jpg",
                "https://i.ytimg.com/vi/\(id)/hqdefault.jpg",
                "https://i.ytimg.com/vi/\(id)/mqdefault_live.jpg"
            ]
            for f in fallbacks where !list.contains(f) {
                list.append(f)
            }
        }
        return list
    }

    private func isActive(_ token: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return activeTokens.contains(token)
    }

    private func finish(token: String) {
        lock.lock()
        activeTokens.remove(token)
        runningTasks.removeValue(forKey: token)
        lock.unlock()
    }

    private func attempt(candidates: [String], index: Int, token: String, cacheKey: NSString,
                         targetSize: CGSize?, completion: @escaping (UIImage?) -> Void) {
        guard isActive(token) else { return }

        guard index < candidates.count else {
            finish(token: token)
            DispatchQueue.main.async { completion(nil) }
            return
        }

        guard let url = URL(string: candidates[index]) else {
            attempt(candidates: candidates, index: index + 1, token: token, cacheKey: cacheKey,
                    targetSize: targetSize, completion: completion)
            return
        }

        let task = session.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self else { return }

            // Task bị huỷ (cell đã được dùng lại): không gọi completion.
            if let nsError = error as NSError?, nsError.code == NSURLErrorCancelled {
                self.finish(token: token)
                return
            }
            guard self.isActive(token) else { return }

            var statusOK = true
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                statusOK = false
            }

            guard error == nil, statusOK, let data = data, let rawImage = UIImage(data: data) else {
                self.attempt(candidates: candidates, index: index + 1, token: token, cacheKey: cacheKey,
                             targetSize: targetSize, completion: completion)
                return
            }

            // Downsample ngay trên luồng nền để giảm memory footprint
            let processedImage = self.downsample(image: rawImage, to: targetSize)
            let cost = Int(processedImage.size.width * processedImage.size.height * 4)
            self.cache.setObject(processedImage, forKey: cacheKey, cost: cost)
            self.finish(token: token)

            DispatchQueue.main.async {
                completion(processedImage)
            }
        }

        lock.lock()
        guard activeTokens.contains(token) else {
            lock.unlock()
            return
        }
        runningTasks[token] = task
        lock.unlock()

        task.resume()
    }

    private func downsample(image: UIImage, to targetSize: CGSize?) -> UIImage {
        guard let target = targetSize, target.width > 0, target.height > 0 else {
            return image
        }
        let maxDimension = max(target.width, target.height) * UIScreen.main.scale
        let currentMax = max(image.size.width, image.size.height)
        if currentMax <= maxDimension {
            return image
        }
        let ratio = maxDimension / currentMax
        let newSize = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)

        UIGraphicsBeginImageContextWithOptions(newSize, true, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let scaled = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return scaled ?? image
    }
}
