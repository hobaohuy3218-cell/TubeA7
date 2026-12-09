import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    static let ytBackground = UIColor(hex: 0xFFFFFF)
    static let ytPrimaryText = UIColor(hex: 0x0F0F0F)
    static let ytSecondaryText = UIColor(hex: 0x606060)
    static let ytDivider = UIColor(hex: 0xE5E5E5)
    static let ytChipBg = UIColor(hex: 0xF2F2F2)
    static let ytRed = UIColor(hex: 0xFF0000)
}

struct VietnameseFormatter {
    static func formatDuration(seconds: Int?, isLive: Bool?) -> String {
        if isLive == true {
            return "TRỰC TIẾP"
        }
        guard let totalSeconds = seconds, totalSeconds > 0 else {
            return "0:00"
        }
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%d:%02d", minutes, secs)
        }
    }

    static func formatViews(_ count: Int64?) -> String {
        guard let views = count, views >= 0 else {
            return "0 lượt xem"
        }
        if views < 1_000 {
            return "\(views) lượt xem"
        } else if views < 1_000_000 {
            let k = Double(views) / 1_000.0
            let formatted = k >= 10 ? String(format: "%.0f", k) : String(format: "%.1f", k).replacingOccurrences(of: ".", with: ",")
            return "\(formatted) N lượt xem"
        } else if views < 1_000_000_000 {
            let m = Double(views) / 1_000_000.0
            let formatted = m >= 10 ? String(format: "%.0f", m) : String(format: "%.1f", m).replacingOccurrences(of: ".", with: ",")
            return "\(formatted) Tr lượt xem"
        } else {
            let b = Double(views) / 1_000_000_000.0
            let formatted = String(format: "%.1f", b).replacingOccurrences(of: ".", with: ",")
            return "\(formatted) T lượt xem"
        }
    }

    static func formatPublished(timestamp: Int64?, fallbackText: String?) -> String {
        if let ts = timestamp, ts > 0 {
            let now = Int64(Date().timeIntervalSince1970)
            let diff = max(1, now - ts)
            let minute: Int64 = 60
            let hour: Int64 = 3600
            let day: Int64 = 86400
            let week: Int64 = 604800
            let month: Int64 = 2592000
            let year: Int64 = 31536000

            if diff < minute {
                return "Vừa xong"
            } else if diff < hour {
                return "\(diff / minute) phút trước"
            } else if diff < day {
                return "\(diff / hour) giờ trước"
            } else if diff < week {
                return "\(diff / day) ngày trước"
            } else if diff < month {
                return "\(diff / week) tuần trước"
            } else if diff < year {
                return "\(diff / month) tháng trước"
            } else {
                return "\(diff / year) năm trước"
            }
        }

        if let raw = fallbackText?.lowercased() {
            return raw
                .replacingOccurrences(of: "years ago", with: "năm trước")
                .replacingOccurrences(of: "year ago", with: "năm trước")
                .replacingOccurrences(of: "months ago", with: "tháng trước")
                .replacingOccurrences(of: "month ago", with: "tháng trước")
                .replacingOccurrences(of: "weeks ago", with: "tuần trước")
                .replacingOccurrences(of: "week ago", with: "tuần trước")
                .replacingOccurrences(of: "days ago", with: "ngày trước")
                .replacingOccurrences(of: "day ago", with: "ngày trước")
                .replacingOccurrences(of: "hours ago", with: "giờ trước")
                .replacingOccurrences(of: "hour ago", with: "giờ trước")
                .replacingOccurrences(of: "minutes ago", with: "phút trước")
                .replacingOccurrences(of: "minute ago", with: "phút trước")
                .replacingOccurrences(of: "streamed ", with: "phát trực tiếp ")
        }

        return "Mới đăng"
    }

    static func formatMetadata(views: Int64?, published: Int64?, fallbackText: String?) -> String {
        let v = formatViews(views)
        let p = formatPublished(timestamp: published, fallbackText: fallbackText)
        return "\(v) • \(p)"
    }
}
