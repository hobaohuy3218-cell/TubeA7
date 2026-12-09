import UIKit

final class ShortsViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, VideoGridCellDelegate {

    private let headerView = UIView()
    private let badgeView = UIView()
    private let badgeIcon = UILabel()
    private let titleLabel = UILabel()
    private var collectionView: UICollectionView!
    private let refreshControl = UIRefreshControl()

    private var shortItems: [VideoItem] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ytBackground
        setupUI()
        fetchShorts()
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.collectionView.collectionViewLayout.invalidateLayout()
        }, completion: nil)
    }

    private func setupUI() {
        headerView.translatesAutoresizingMaskIntoConstraints = false
        headerView.backgroundColor = .ytBackground
        view.addSubview(headerView)

        badgeView.translatesAutoresizingMaskIntoConstraints = false
        badgeView.backgroundColor = .ytRed
        badgeView.layer.cornerRadius = 6
        headerView.addSubview(badgeView)

        badgeIcon.translatesAutoresizingMaskIntoConstraints = false
        badgeIcon.text = "▶"
        badgeIcon.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        badgeIcon.textColor = .white
        badgeView.addSubview(badgeIcon)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "Shorts"
        titleLabel.font = UIFont.systemFont(ofSize: 21, weight: .bold)
        titleLabel.textColor = .ytPrimaryText
        headerView.addSubview(titleLabel)

        let divider = UIView()
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.backgroundColor = .ytDivider
        headerView.addSubview(divider)

        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 16
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 16, left: 16, bottom: 20, right: 16)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .ytBackground
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(VideoGridCell.self, forCellWithReuseIdentifier: VideoGridCell.reuseId)

        refreshControl.addTarget(self, action: #selector(fetchShorts), for: .valueChanged)
        collectionView.addSubview(refreshControl)
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 52),

            badgeView.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            badgeView.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            badgeView.widthAnchor.constraint(equalToConstant: 26),
            badgeView.heightAnchor.constraint(equalToConstant: 26),

            badgeIcon.centerXAnchor.constraint(equalTo: badgeView.centerXAnchor, constant: 1),
            badgeIcon.centerYAnchor.constraint(equalTo: badgeView.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: badgeView.trailingAnchor, constant: 8),
            titleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            divider.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5),

            collectionView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomLayoutGuide.topAnchor)
        ])
    }

    @objc private func fetchShorts() {
        refreshControl.beginRefreshing()
        InvidiousService.shared.searchVideos(query: "#shorts Việt Nam", sortBy: "relevance") { [weak self] result in
            guard let self = self else { return }
            self.refreshControl.endRefreshing()
            if case .success(let items) = result {
                self.shortItems = items
                self.collectionView.reloadData()
            }
        }
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return shortItems.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: VideoGridCell.reuseId, for: indexPath) as! VideoGridCell
        let w = itemWidth(for: collectionView.bounds.width)
        cell.delegate = self
        cell.configure(with: shortItems[indexPath.item], targetThumbWidth: w)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let w = itemWidth(for: collectionView.bounds.width)
        return CGSize(width: w, height: VideoGridCell.estimatedHeight(forCellWidth: w))
    }

    private func itemWidth(for totalWidth: CGFloat) -> CGFloat {
        let cols: CGFloat = totalWidth > view.bounds.height ? 3 : 2
        return floor((totalWidth - 32 - 16 * (cols - 1)) / cols)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let video = shortItems[indexPath.item]
        InvidiousService.shared.addToHistory(video)
        let player = PlayerViewController(video: video)
        player.modalPresentationStyle = .fullScreen
        present(player, animated: true, completion: nil)
    }

    func videoGridCellDidTapMore(_ cell: VideoGridCell, video: VideoItem, sourceView: UIView) {
        _ = InvidiousService.shared.toggleSaveVideo(video)
    }
}
