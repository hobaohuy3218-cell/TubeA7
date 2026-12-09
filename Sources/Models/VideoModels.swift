import Foundation

struct VideoItem: Codable {
    let videoId: String
    let title: String
    let author: String
    let authorId: String?
    let viewCount: Int64?
    let published: Int64?
    let publishedText: String?
    let lengthSeconds: Int?
    let liveNow: Bool?
    let videoThumbnails: [VideoThumbnail]?
    let authorThumbnails: [AuthorThumbnail]?

    var bestThumbnailURL: String? {
        guard let thumbs = videoThumbnails, !thumbs.isEmpty else {
            return "[https://i.ytimg.com/vi/](https://i.ytimg.com/vi/)\(videoId)/mqdefault.jpg"
        }
        // Ưu tiên chất lượng medium/high (320x180 hoặc 480x360) để tiết kiệm RAM 1GB trên iPad Air 1
        if let medium = thumbs.first(where: { $0.quality == "medium" || $0.quality == "mqdefault" }) {
            return medium.url
        }
        if let high = thumbs.first(where: { $0.quality == "high" || $0.quality == "hqdefault" }) {
            return high.url
        }
        return thumbs.first?.url
    }

    var avatarURL: String? {
        guard let avatars = authorThumbnails, !avatars.isEmpty else { return nil }
        if let small = avatars.first(where: { ($0.width ?? 0) >= 48 && ($0.width ?? 0) <= 100 }) {
            return small.url
        }
        return avatars.last?.url
    }

    var isShort: Bool {
        if liveNow == true { return false }
        let len = lengthSeconds ?? 0
        return (len > 0 && len <= 60) || title.lowercased().contains("#shorts")
    }
}

struct VideoThumbnail: Codable {
    let quality: String?
    let url: String
    let width: Int?
    let height: Int?
}

struct AuthorThumbnail: Codable {
    let url: String
    let width: Int?
    let height: Int?
}

struct VideoDetailResponse: Codable {
    let videoId: String
    let title: String
    let description: String?
    let author: String
    let authorId: String?
    let subCountText: String?
    let viewCount: Int64?
    let published: Int64?
    let publishedText: String?
    let lengthSeconds: Int?
    let liveNow: Bool?
    let hlsUrl: String?
    let formatStreams: [FormatStream]?
    let recommendedVideos: [VideoItem]?
    let authorThumbnails: [AuthorThumbnail]?
}

struct FormatStream: Codable {
    let url: String
    let itag: String?
    let type: String?
    let quality: String?
    let qualityLabel: String?
    let container: String?
    let encoding: String?
}

enum FeedRowItem {
    case video(VideoItem)
    case shortsShelf([VideoItem])
}
