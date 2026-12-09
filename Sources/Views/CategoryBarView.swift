import UIKit

protocol CategoryBarViewDelegate: AnyObject {
    func categoryBar(_ bar: CategoryBarView, didSelectCategory title: String, at index: Int)
    func categoryBarDidTapExplore(_ bar: CategoryBarView)
}

final class CategoryBarView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    weak var delegate: CategoryBarViewDelegate?

    let categories: [String] = [
        "Tất cả",
        "Âm nhạc",
        "Trò chơi",
        "Tin tức",
        "Podcast",
        "Trực tiếp",
        "Sách nói",
        "Hoạt hình",
        "Bóng đá",
        "Mới tải lên gần đây"
    ]

    private var selectedIndex: Int = 0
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
        backgroundColor = .ytBackground

        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 8
        layout.sectionInset = UIEdgeInsets(top: 6, left: 16, bottom: 6, right: 16)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(CategoryChipCell.self, forCellWithReuseIdentifier: CategoryChipCell.reuseId)
        collectionView.register(ExploreChipCell.self, forCellWithReuseIdentifier: ExploreChipCell.reuseId)
        addSubview(collectionView)

        bottomDivider.translatesAutoresizingMaskIntoConstraints = false
        bottomDivider.backgroundColor = .ytDivider
        addSubview(bottomDivider)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomDivider.topAnchor),

            bottomDivider.leadingAnchor.constraint(equalTo: leadingAnchor),
            bottomDivider.trailingAnchor.constraint(equalTo: trailingAnchor),
            bottomDivider.bottomAnchor.constraint(equalTo: bottomAnchor),
            bottomDivider.heightAnchor.constraint(equalToConstant: 0.5)
        ])
    }

    func selectCategory(at index: Int) {
        guard index >= 0 && index < categories.count else { return }
        selectedIndex = index
        collectionView.reloadData()
        collectionView.scrollToItem(at: IndexPath(item: index + 1, section: 0), at: .centeredHorizontally, animated: true)
    }

    // MARK: - UICollectionViewDataSource

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Bool {
        return false
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return categories.count + 1
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if indexPath.item == 0 {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ExploreChipCell.reuseId, for: indexPath) as! ExploreChipCell
            return cell
        }
        let catIndex = indexPath.item - 1
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: CategoryChipCell.reuseId, for: indexPath) as! CategoryChipCell
        cell.configure(title: categories[catIndex], isSelected: catIndex == selectedIndex)
        return cell
    }

    // MARK: - UICollectionViewDelegateFlowLayout

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        if indexPath.item == 0 {
            return CGSize(width: 40, height: 32)
        }
        let title = categories[indexPath.item - 1]
        let font = UIFont.systemFont(ofSize: 14, weight: .medium)
        let width = (title as NSString).size(withAttributes: [.font: font]).width + 24
        return CGSize(width: ceil(width), height: 32)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if indexPath.item == 0 {
            delegate?.categoryBarDidTapExplore(self)
            return
        }
        let catIndex = indexPath.item - 1
        selectedIndex = catIndex
        collectionView.reloadData()
        delegate?.categoryBar(self, didSelectCategory: categories[catIndex], at: catIndex)
    }
}

private final class ExploreChipCell: UICollectionViewCell {
    static let reuseId = "ExploreChipCell"

    private let iconLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .ytChipBg
        contentView.layer.cornerRadius = 8
        contentView.layer.masksToBounds = true

        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconLabel.text = "🧭"
        iconLabel.font = UIFont.systemFont(ofSize: 16)
        iconLabel.textAlignment = .center
        contentView.addSubview(iconLabel)

        NSLayoutConstraint.activate([
            iconLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class CategoryChipCell: UICollectionViewCell {
    static let reuseId = "CategoryChipCell"

    private let titleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 16
        contentView.layer.masksToBounds = true

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        titleLabel.textAlignment = .center
        contentView.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String, isSelected: Bool) {
        titleLabel.text = title
        if isSelected {
            contentView.backgroundColor = .ytPrimaryText
            titleLabel.textColor = .ytBackground
        } else {
            contentView.backgroundColor = .ytChipBg
            titleLabel.textColor = .ytPrimaryText
        }
    }
}
