import UIKit

protocol VideoGridCellDelegate: AnyObject {
    func videoGridCellDidTapMore(_ cell: VideoGridCell, video: VideoItem, sourceView: UIView)
}

final class VideoGridCell: UICollectionViewCell {
    static let reuseId = "VideoGridCell"

    weak var delegate: VideoGridCellDelegate?
    private var currentVideo: VideoItem?
    private var thumbToken: String?
    private var avatarToken: String?

    private let thumbnailImageView = UIImageView()
    private let durationContainer = UIView()
    private let durationLabel = UILabel()
    private let avatarImageView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let moreButton = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        contentView.backgroundColor = .ytBackground

        // Thumbnail 16:9 bo góc 10pt, không dùng shadow/blur để giữ 60fps trên chip A7
        thumbnailImageView.translatesAutoresizingMaskIntoConstraints = false
        thumbnailImageView.backgroundColor = UIColor(hex: 0xEAEAEA)
        thumbnailImageView.contentMode = .scaleAspectFill
        thumbnailImageView.layer.cornerRadius = 10
        thumbnailImageView.layer.masksToBounds = true
        thumbnailImageView.isOpaque = true
        contentView.addSubview(thumbnailImageView)

        durationContainer.translatesAutoresizingMaskIntoConstraints = false
        durationContainer.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        durationContainer.layer.cornerRadius = 4
        durationContainer.layer.masksToBounds = true
        thumbnailImageView.addSubview(durationContainer)

        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        durationLabel.textColor = .white
        durationContainer.addSubview(durationLabel)

        avatarImageView.translatesAutoresizingMaskIntoConstraints = false
        avatarImageView.backgroundColor = UIColor(hex: 0xDDDDDD)
        avatarImageView.contentMode = .scaleAspectFill
        avatarImageView.layer.cornerRadius = 18
        avatarImageView.layer.masksToBounds = true
        contentView.addSubview(avatarImageView)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        titleLabel.textColor = .ytPrimaryText
        titleLabel.numberOfLines = 2
        titleLabel.lineBreakMode = .byTruncatingTail
        contentView.addSubview(titleLabel)

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = .ytSecondaryText
        subtitleLabel.numberOfLines = 2
        subtitleLabel.lineBreakMode = .byTruncatingTail
        contentView.addSubview(subtitleLabel)

        moreButton.translatesAutoresizingMaskIntoConstraints = false
        moreButton.setTitle("⋮", for: .normal)
        moreButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        moreButton.setTitleColor(.ytPrimaryText, for: .normal)
        moreButton.addTarget(self, action: #selector(didTapMore), for: .touchUpInside)
        contentView.addSubview(moreButton)

        NSLayoutConstraint.activate([
            thumbnailImageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            thumbnailImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            thumbnailImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            thumbnailImageView.heightAnchor.constraint(equalTo: thumbnailImageView.widthAnchor, multiplier: 9.0 / 16.0),

            durationContainer.trailingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: -8),
            durationContainer.bottomAnchor.constraint(equalTo: thumbnailImageView.bottomAnchor, constant: -8),

            durationLabel.topAnchor.constraint(equalTo: durationContainer.topAnchor, constant: 2),
            durationLabel.bottomAnchor.constraint(equalTo: durationContainer.bottomAnchor, constant: -2),
            durationLabel.leadingAnchor.constraint(equalTo: durationContainer.leadingAnchor, constant: 5),
            durationLabel.trailingAnchor.constraint(equalTo: durationContainer.trailingAnchor, constant: -5),

            avatarImageView.topAnchor.constraint(equalTo: thumbnailImageView.bottomAnchor, constant: 10),
            avatarImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            avatarImageView.widthAnchor.constraint(equalToConstant: 36),
            avatarImageView.heightAnchor.constraint(equalToConstant: 36),

            moreButton.topAnchor.constraint(equalTo: thumbnailImageView.bottomAnchor, constant: 6),
            moreButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            moreButton.widthAnchor.constraint(equalToConstant: 28),
            moreButton.heightAnchor.constraint(equalToConstant: 32),

            titleLabel.topAnchor.constraint(equalTo: thumbnailImageView.bottomAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: avatarImageView.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: moreButton.leadingAnchor, constant: -4),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor)
        ])
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        ImageLoader.shared.cancelLoad(token: thumbToken)
        ImageLoader.shared.cancelLoad(token: avatarToken)
        thumbToken = nil
        avatarToken = nil
        thumbnailImageView.image = nil
        avatarImageView.image = nil
    }

    func configure(with video: VideoItem, targetThumbWidth: CGFloat) {
        currentVideo = video
        titleLabel.text = video.title

        let meta = VietnameseFormatter.formatMetadata(
            views: video.viewCount,
            published: video.published,
            fallbackText: video.publishedText
        )
        subtitleLabel.text = "\(video.author)\n\(meta)"

        let durationText = VietnameseFormatter.formatDuration(seconds: video.lengthSeconds, isLive: video.liveNow)
        durationLabel.text = durationText
        durationContainer.backgroundColor = (video.liveNow == true) ? UIColor.ytRed.withAlphaComponent(0.92) : UIColor.black.withAlphaComponent(0.8)

        let thumbSize = CGSize(width: targetThumbWidth, height: targetThumbWidth * 9.0 / 16.0)
        thumbToken = ImageLoader.shared.loadImage(from: video.bestThumbnailURL, targetSize: thumbSize) { [weak self] img in
            self?.thumbnailImageView.image = img
        }

        avatarToken = ImageLoader.shared.loadImage(from: video.avatarURL, targetSize: CGSize(width: 48, height: 48)) { [weak self] img in
            self?.avatarImageView.image = img
        }
    }

    @objc private func didTapMore() {
        guard let video = currentVideo else { return }
        delegate?.videoGridCellDidTapMore(self, video: video, sourceView: moreButton)
    }

    static func estimatedHeight(forCellWidth width: CGFloat) -> CGFloat {
        let thumbHeight = floor(width * 9.0 / 16.0)
        // 10pt top + ~40pt title (2 dòng) + 4pt spacing + ~34pt subtitle + 12pt bottom padding
        return thumbHeight + 100.0
    }
}
