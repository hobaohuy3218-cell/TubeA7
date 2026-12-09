import UIKit

final class RelatedVideoCell: UITableViewCell {
    static let reuseId = "RelatedVideoCell"

    private let thumbView = UIImageView()
    private let durationBadge = UILabel()
    private let titleLabel = UILabel()
    private let metaLabel = UILabel()
    private var token: String?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = .ytBackground
        selectionStyle = .none

        thumbView.translatesAutoresizingMaskIntoConstraints = false
        thumbView.backgroundColor = UIColor(hex: 0xEAEAEA)
        thumbView.contentMode = .scaleAspectFill
        thumbView.layer.cornerRadius = 8
        thumbView.layer.masksToBounds = true
        contentView.addSubview(thumbView)

        durationBadge.translatesAutoresizingMaskIntoConstraints = false
        durationBadge.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        durationBadge.textColor = .white
        durationBadge.font = UIFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
        durationBadge.textAlignment = .center
        durationBadge.layer.cornerRadius = 3
        durationBadge.layer.masksToBounds = true
        thumbView.addSubview(durationBadge)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        titleLabel.textColor = .ytPrimaryText
        titleLabel.numberOfLines = 2
        contentView.addSubview(titleLabel)

        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        metaLabel.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        metaLabel.textColor = .ytSecondaryText
        metaLabel.numberOfLines = 2
        contentView.addSubview(metaLabel)

        NSLayoutConstraint.activate([
            thumbView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            thumbView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            thumbView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            thumbView.widthAnchor.constraint(equalToConstant: 150),
            thumbView.heightAnchor.constraint(equalToConstant: 84),

            durationBadge.trailingAnchor.constraint(equalTo: thumbView.trailingAnchor, constant: -5),
            durationBadge.bottomAnchor.constraint(equalTo: thumbView.bottomAnchor, constant: -5),

            titleLabel.topAnchor.constraint(equalTo: thumbView.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: thumbView.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),

            metaLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            metaLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            metaLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor)
        ])
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        ImageLoader.shared.cancelLoad(token: token)
        token = nil
        thumbView.image = nil
    }

    func configure(with video: VideoItem) {
        titleLabel.text = video.title
        let meta = VietnameseFormatter.formatMetadata(views: video.viewCount, published: video.published, fallbackText: video.publishedText)
        metaLabel.text = "\(video.author)\n\(meta)"
        let dur = VietnameseFormatter.formatDuration(seconds: video.lengthSeconds, isLive: video.liveNow)
        durationBadge.text = " \(dur) "

        token = ImageLoader.shared.loadImage(from: video.bestThumbnailURL, targetSize: CGSize(width: 160, height: 90)) { [weak self] img in
            self?.thumbView.image = img
        }
    }
}
