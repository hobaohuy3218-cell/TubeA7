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
    private let lock = NSLock()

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

        guard let url = URL(string: normalizedUrl) else {
            completion(nil)
            return nil
        }

        let token = UUID().uuidString
        let task = session.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self else { return }

            self.lock.lock()
            self.runningTasks.removeValue(forKey: token)
            self.lock.unlock()

            // Task bị huỷ (cell đã được dùng lại): không gọi completion
            // để tránh ghi đè ảnh mới bằng nil.
            if let nsError = error as NSError?, nsError.code == NSURLErrorCancelled {
                return
            }

            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            guard error == nil, let data = data, let rawImage = UIImage(data: data) else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            // Downsample ngay trên luồng nền để giảm memory footprint
            let processedImage = self.downsample(image: rawImage, to: targetSize)
            let cost = Int(processedImage.size.width * processedImage.size.height * 4)
            self.cache.setObject(processedImage, forKey: cacheKey, cost: cost)

            DispatchQueue.main.async {
                completion(processedImage)
            }
        }

        lock.lock()
        runningTasks[token] = task
        lock.unlock()

        task.resume()
        return token
    }

    func cancelLoad(token: String?) {
        guard let token = token else { return }
        lock.lock()
        let task = runningTasks.removeValue(forKey: token)
        lock.unlock()
        task?.cancel()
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
