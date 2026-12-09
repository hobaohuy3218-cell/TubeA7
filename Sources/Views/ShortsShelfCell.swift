import UIKit

protocol ShortsShelfCellDelegate: AnyObject {
    func shortsShelfCell(_ cell: ShortsShelfCell, didSelectShort video: VideoItem)
}

final class ShortsShelfCell: UICollectionViewCell, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    static let reuseId = "ShortsShelfCell"

    weak var delegate: ShortsShelfCellDelegate?
    private var shorts: [VideoItem] = []

    private let topDivider = UIView()
    private let badgeView = UIView()
    private let badgeLabel = UILabel()
    private let headerTitleLabel = UILabel()
    private var collectionView: UICollectionView!
    private let bottomDivider = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        contentView.backgroundColor = .ytBackground

        topDivider.translatesAutoresizingMaskIntoConstraints = false
        topDivider.backgroundColor = .ytDivider
        contentView.addSubview(topDivider)

        badgeView.translatesAutoresizingMaskIntoConstraints = false
        badgeView.backgroundColor = .ytRed
        badgeView.layer.cornerRadius = 6
        badgeView.layer.masksToBounds = true
        contentView.addSubview(badgeView)

        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeLabel.text = "▶"
        badgeLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        badgeLabel.textColor = .white
        badgeView.addSubview(badgeLabel)

        headerTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        headerTitleLabel.text = "Shorts"
        headerTitleLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        headerTitleLabel.textColor = .ytPrimaryText
        contentView.addSubview(headerTitleLabel)

        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(ShortCardCell.self, forCellWithReuseIdentifier: ShortCardCell.reuseId)
        contentView.addSubview(collectionView)

        bottomDivider.translatesAutoresizingMaskIntoConstraints = false
        bottomDivider.backgroundColor = .ytDivider
        contentView.addSubview(bottomDivider)

        NSLayoutConstraint.activate([
            topDivider.topAnchor.constraint(equalTo: contentView.topAnchor),
            topDivider.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            topDivider.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            topDivider.heightAnchor.constraint(equalToConstant: 1),

            badgeView.topAnchor.constraint(equalTo: topDivider.bottomAnchor, constant: 12),
            badgeView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            badgeView.widthAnchor.constraint(equalToConstant: 24),
            badgeView.heightAnchor.constraint(equalToConstant: 24),

            badgeLabel.centerXAnchor.constraint(equalTo: badgeView.centerXAnchor, constant: 1),
            badgeLabel.centerYAnchor.constraint(equalTo: badgeView.centerYAnchor),

            headerTitleLabel.centerYAnchor.constraint(equalTo: badgeView.centerYAnchor),
            headerTitleLabel.leadingAnchor.constraint(equalTo: badgeView.trailingAnchor, constant: 8),

            collectionView.topAnchor.constraint(equalTo: badgeView.bottomAnchor, constant: 12),
            collectionView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomDivider.topAnchor, constant: -14),

            bottomDivider.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            bottomDivider.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            bottomDivider.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            bottomDivider.heightAnchor.constraint(equalToConstant: 1)
        ])
    }

    func configure(with items: [VideoItem]) {
        self.shorts = items
        collectionView.reloadData()
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return shorts.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ShortCardCell.reuseId, for: indexPath) as! ShortCardCell
        cell.configure(with: shorts[indexPath.item])
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 155, height: 265)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        delegate?.shortsShelfCell(self, didSelectShort: shorts[indexPath.item])
    }
}

private final class ShortCardCell: UICollectionViewCell {
    static let reuseId = "ShortCardCell"

    private let imageView = UIImageView()
    private let bottomBanner = UIView()
    private let titleLabel = UILabel()
    private let viewsLabel = UILabel()
    private var token: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 10
        contentView.layer.masksToBounds = true
        contentView.backgroundColor = UIColor(hex: 0x202020)

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        contentView.addSubview(imageView)

        bottomBanner.translatesAutoresizingMaskIntoConstraints = false
        bottomBanner.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        contentView.addSubview(bottomBanner)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        bottomBanner.addSubview(titleLabel)

        viewsLabel.translatesAutoresizingMaskIntoConstraints = false
        viewsLabel.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        viewsLabel.textColor = UIColor(white: 0.9, alpha: 1.0)
        bottomBanner.addSubview(viewsLabel)

        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            bottomBanner.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            bottomBanner.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            bottomBanner.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: bottomBanner.topAnchor, constant: 6),
            titleLabel.leadingAnchor.constraint(equalTo: bottomBanner.leadingAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(equalTo: bottomBanner.trailingAnchor, constant: -8),

            viewsLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),
            viewsLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            viewsLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            viewsLabel.bottomAnchor.constraint(equalTo: bottomBanner.bottomAnchor, constant: -8)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        ImageLoader.shared.cancelLoad(token: token)
        token = nil
        imageView.image = nil
    }

    func configure(with item: VideoItem) {
        titleLabel.text = item.title
        viewsLabel.text = VietnameseFormatter.formatViews(item.viewCount)
        token = ImageLoader.shared.loadImage(from: item.bestThumbnailURL, targetSize: CGSize(width: 160, height: 270)) { [weak self] img in
            self?.imageView.image = img
        }
    }
}
