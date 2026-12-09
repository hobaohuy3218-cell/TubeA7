import UIKit

final class HomeViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, CategoryBarViewDelegate, VideoGridCellDelegate, ShortsShelfCellDelegate, UISearchBarDelegate {

    private let headerView = UIView()
    private let logoBadge = UIView()
    private let logoPlayLabel = UILabel()
    private let logoTitleLabel = UILabel()
    private let searchButton = UIButton(type: .system)

    private let searchContainer = UIView()
    private let backFromSearchButton = UIButton(type: .system)
    private let searchBar = UISearchBar()

    private let categoryBar = CategoryBarView()
    private var collectionView: UICollectionView!
    private let refreshControl = UIRefreshControl()
    private let statusLabel = UILabel()
    private let retryButton = UIButton(type: .system)

    private var feedRows: [FeedRowItem] = []
    private var isSearchActive: Bool = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ytBackground
        setupHeader()
        setupCollectionView()
        setupEmptyState()
        loadCategory(title: "Tất cả", index: 0)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.collectionView.collectionViewLayout.invalidateLayout()
        }, completion: nil)
    }

    private func setupHeader() {
        headerView.translatesAutoresizingMaskIntoConstraints = false
        headerView.backgroundColor = .ytBackground
        view.addSubview(headerView)

        logoBadge.translatesAutoresizingMaskIntoConstraints = false
        logoBadge.backgroundColor = .ytRed
        logoBadge.layer.cornerRadius = 6
        logoBadge.layer.masksToBounds = true
        headerView.addSubview(logoBadge)

        logoPlayLabel.translatesAutoresizingMaskIntoConstraints = false
        logoPlayLabel.text = "▶"
        logoPlayLabel.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        logoPlayLabel.textColor = .white
        logoBadge.addSubview(logoPlayLabel)

        logoTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        logoTitleLabel.text = "YouTube"
        logoTitleLabel.font = UIFont.systemFont(ofSize: 21, weight: .bold)
        logoTitleLabel.textColor = .ytPrimaryText
        headerView.addSubview(logoTitleLabel)

        searchButton.translatesAutoresizingMaskIntoConstraints = false
        searchButton.setTitle("🔍", for: .normal)
        searchButton.titleLabel?.font = UIFont.systemFont(ofSize: 20)
        searchButton.addTarget(self, action: #selector(openSearch), for: .touchUpInside)
        headerView.addSubview(searchButton)

        // Search overlay bar
        searchContainer.translatesAutoresizingMaskIntoConstraints = false
        searchContainer.backgroundColor = .ytBackground
        searchContainer.isHidden = true
        searchContainer.alpha = 0
        headerView.addSubview(searchContainer)

        backFromSearchButton.translatesAutoresizingMaskIntoConstraints = false
        backFromSearchButton.setTitle("←", for: .normal)
        backFromSearchButton.titleLabel?.font = UIFont.systemFont(ofSize: 24, weight: .medium)
        backFromSearchButton.setTitleColor(.ytPrimaryText, for: .normal)
        backFromSearchButton.addTarget(self, action: #selector(closeSearch), for: .touchUpInside)
        searchContainer.addSubview(backFromSearchButton)

        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.placeholder = "Tìm kiếm trên YouTube..."
        searchBar.searchBarStyle = .minimal
        searchBar.delegate = self
        searchContainer.addSubview(searchBar)

        categoryBar.translatesAutoresizingMaskIntoConstraints = false
        categoryBar.delegate = self
        view.addSubview(categoryBar)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 52),

            logoBadge.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            logoBadge.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            logoBadge.widthAnchor.constraint(equalToConstant: 32),
            logoBadge.heightAnchor.constraint(equalToConstant: 22),

            logoPlayLabel.centerXAnchor.constraint(equalTo: logoBadge.centerXAnchor, constant: 1),
            logoPlayLabel.centerYAnchor.constraint(equalTo: logoBadge.centerYAnchor),

            logoTitleLabel.leadingAnchor.constraint(equalTo: logoBadge.trailingAnchor, constant: 6),
            logoTitleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            searchButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -14),
            searchButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            searchButton.widthAnchor.constraint(equalToConstant: 40),
            searchButton.heightAnchor.constraint(equalToConstant: 40),

            searchContainer.topAnchor.constraint(equalTo: headerView.topAnchor),
            searchContainer.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            searchContainer.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            searchContainer.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),

            backFromSearchButton.leadingAnchor.constraint(equalTo: searchContainer.leadingAnchor, constant: 10),
            backFromSearchButton.centerYAnchor.constraint(equalTo: searchContainer.centerYAnchor),
            backFromSearchButton.widthAnchor.constraint(equalToConstant: 38),
            backFromSearchButton.heightAnchor.constraint(equalToConstant: 38),

            searchBar.leadingAnchor.constraint(equalTo: backFromSearchButton.trailingAnchor, constant: 4),
            searchBar.trailingAnchor.constraint(equalTo: searchContainer.trailingAnchor, constant: -12),
            searchBar.centerYAnchor.constraint(equalTo: searchContainer.centerYAnchor),

            categoryBar.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            categoryBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            categoryBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            categoryBar.heightAnchor.constraint(equalToConstant: 46)
        ])
    }

    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 16
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 16, left: 16, bottom: 20, right: 16)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .ytBackground
        collectionView.alwaysBounceVertical = true
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(VideoGridCell.self, forCellWithReuseIdentifier: VideoGridCell.reuseId)
        collectionView.register(ShortsShelfCell.self, forCellWithReuseIdentifier: ShortsShelfCell.reuseId)

        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        collectionView.addSubview(refreshControl)

        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: categoryBar.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomLayoutGuide.topAnchor)
        ])
    }

    private func setupEmptyState() {
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        statusLabel.textColor = .ytSecondaryText
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.isHidden = true
        view.addSubview(statusLabel)

        retryButton.translatesAutoresizingMaskIntoConstraints = false
        retryButton.setTitle("Thử lại", for: .normal)
        retryButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        retryButton.backgroundColor = .ytPrimaryText
        retryButton.setTitleColor(.white, for: .normal)
        retryButton.layer.cornerRadius = 18
        retryButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 20, bottom: 8, right: 20)
        retryButton.isHidden = true
        retryButton.addTarget(self, action: #selector(handleRefresh), for: .touchUpInside)
        view.addSubview(retryButton)

        NSLayoutConstraint.activate([
            statusLabel.centerXAnchor.constraint(equalTo: collectionView.centerXAnchor),
            statusLabel.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor, constant: -20),
            statusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -32),

            retryButton.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 14),
            retryButton.centerXAnchor.constraint(equalTo: collectionView.centerXAnchor)
        ])
    }

    // MARK: - Search Actions

    @objc private func openSearch() {
        isSearchActive = true
        searchContainer.isHidden = false
        UIView.animate(withDuration: 0.2) {
            self.searchContainer.alpha = 1.0
        }
        searchBar.becomeFirstResponder()
    }

    @objc private func closeSearch() {
        isSearchActive = false
        searchBar.resignFirstResponder()
        searchBar.text = ""
        UIView.animate(withDuration: 0.2, animations: {
            self.searchContainer.alpha = 0.0
        }) { _ in
            self.searchContainer.isHidden = true
        }
        loadCategory(title: "Tất cả", index: 0)
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
        guard let keyword = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines), !keyword.isEmpty else { return }
        performSearch(query: keyword)
    }

    // MARK: - Data Loading

    @objc private func handleRefresh() {
        if isSearchActive, let q = searchBar.text, !q.isEmpty {
            performSearch(query: q)
        } else {
            loadCategory(title: "Tất cả", index: 0)
        }
    }

    private func loadCategory(title: String, index: Int) {
        statusLabel.isHidden = true
        retryButton.isHidden = true
        if !refreshControl.isRefreshing {
            refreshControl.beginRefreshing()
        }

        let handleResult: (Result<[VideoItem], Error>) -> Void = { [weak self] result in
            guard let self = self else { return }
            self.refreshControl.endRefreshing()
            switch result {
            case .success(let items):
                self.buildFeedRows(from: items)
                self.collectionView.reloadData()
                if self.feedRows.isEmpty {
                    self.showMessage("Không có video nào hiển thị.")
                }
            case .failure(let error):
                self.feedRows = []
                self.collectionView.reloadData()
                self.showMessage(error.localizedDescription)
            }
        }

        switch title {
        case "Tất cả":
            InvidiousService.shared.fetchTrending(type: nil, completion: handleResult)
        case "Âm nhạc":
            InvidiousService.shared.fetchTrending(type: "Music", completion: handleResult)
        case "Trò chơi":
            InvidiousService.shared.fetchTrending(type: "Gaming", completion: handleResult)
        case "Tin tức":
            InvidiousService.shared.fetchTrending(type: "News", completion: handleResult)
        case "Hoạt hình":
            InvidiousService.shared.fetchTrending(type: "Movies", completion: handleResult)
        case "Mới tải lên gần đây":
            InvidiousService.shared.searchVideos(query: "Việt Nam mới nhất", sortBy: "upload_date", completion: handleResult)
        default:
            InvidiousService.shared.searchVideos(query: title, sortBy: "relevance", completion: handleResult)
        }
    }

    private func performSearch(query: String) {
        statusLabel.isHidden = true
        retryButton.isHidden = true
        refreshControl.beginRefreshing()

        InvidiousService.shared.searchVideos(query: query) { [weak self] result in
            guard let self = self else { return }
            self.refreshControl.endRefreshing()
            switch result {
            case .success(let items):
                self.buildFeedRows(from: items)
                self.collectionView.reloadData()
                if self.feedRows.isEmpty {
                    self.showMessage("Không tìm thấy kết quả cho \"\(query)\".")
                }
            case .failure(let error):
                self.feedRows = []
                self.collectionView.reloadData()
                self.showMessage(error.localizedDescription)
            }
        }
    }

    private func buildFeedRows(from items: [VideoItem]) {
        var regularVideos: [VideoItem] = []
        var shortVideos: [VideoItem] = []

        for item in items {
            if item.isShort {
                shortVideos.append(item)
            } else {
                regularVideos.append(item)
            }
        }

        // Nếu API không trả về video dưới 60s, trích 5 video đầu làm gợi ý Shorts ngang nếu đang ở tab Tất cả
        if shortVideos.isEmpty && items.count >= 8 {
            shortVideos = Array(items.suffix(6))
        }

        var rows: [FeedRowItem] = []
        let columns = currentColumnCount()
        let firstBatchCount = columns * 2

        for (idx, video) in regularVideos.enumerated() {
            rows.append(.video(video))
            if idx == firstBatchCount - 1 && !shortVideos.isEmpty {
                rows.append(.shortsShelf(shortVideos))
            }
        }

        if regularVideos.count < firstBatchCount && !shortVideos.isEmpty {
            rows.append(.shortsShelf(shortVideos))
        }

        self.feedRows = rows
    }

    private func showMessage(_ text: String) {
        statusLabel.text = text
        statusLabel.isHidden = false
        retryButton.isHidden = false
    }

    private func currentColumnCount() -> Int {
        return view.bounds.width > view.bounds.height ? 3 : 2
    }

    // MARK: - UICollectionViewDataSource & FlowLayout

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return feedRows.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let row = feedRows[indexPath.item]
        switch row {
        case .video(let video):
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: VideoGridCell.reuseId, for: indexPath) as! VideoGridCell
            cell.delegate = self
            let colWidth = gridItemWidth(for: collectionView.bounds.width)
            cell.configure(with: video, targetThumbWidth: colWidth)
            return cell

        case .shortsShelf(let shorts):
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ShortsShelfCell.reuseId, for: indexPath) as! ShortsShelfCell
            cell.delegate = self
            cell.configure(with: shorts)
            return cell
        }
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let containerWidth = collectionView.bounds.width
        switch feedRows[indexPath.item] {
        case .video:
            let itemWidth = gridItemWidth(for: containerWidth)
            let height = VideoGridCell.estimatedHeight(forCellWidth: itemWidth)
            return CGSize(width: itemWidth, height: height)

        case .shortsShelf:
            let fullWidth = max(200, containerWidth - 32)
            return CGSize(width: fullWidth, height: 332)
        }
    }

    private func gridItemWidth(for totalWidth: CGFloat) -> CGFloat {
        let cols = CGFloat(totalWidth > view.bounds.height ? 3 : 2)
        let horizontalInsets: CGFloat = 32
        let spacing: CGFloat = 16 * (cols - 1)
        return floor((totalWidth - horizontalInsets - spacing) / cols)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if case .video(let video) = feedRows[indexPath.item] {
            openPlayer(with: video)
        }
    }

    // MARK: - Delegates

    func categoryBar(_ bar: CategoryBarView, didSelectCategory title: String, at index: Int) {
        loadCategory(title: title, index: index)
    }

    func categoryBarDidTapExplore(_ bar: CategoryBarView) {
        let sheet = UIAlertController(title: "Khám phá danh mục", message: nil, preferredStyle: .actionSheet)
        let topics = ["Thịnh hành", "Âm nhạc", "Trò chơi", "Tin tức", "Thể thao", "Công nghệ", "Khoa học"]
        for t in topics {
            sheet.addAction(UIAlertAction(title: t, style: .default, handler: { [weak self] _ in
                if t == "Thịnh hành" {
                    self?.loadCategory(title: "Tất cả", index: 0)
                } else {
                    self?.performSearch(query: t)
                }
            }))
        }
        sheet.addAction(UIAlertAction(title: "Đóng", style: .cancel, handler: nil))
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = categoryBar
            popover.sourceRect = CGRect(x: 24, y: 20, width: 40, height: 32)
        }
        present(sheet, animated: true, completion: nil)
    }

    func videoGridCellDidTapMore(_ cell: VideoGridCell, video: VideoItem, sourceView: UIView) {
        let isSaved = InvidiousService.shared.isVideoSaved(videoId: video.videoId)
        let sheet = UIAlertController(title: video.title, message: video.author, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: isSaved ? "Xóa khỏi Danh sách đã lưu" : "Lưu vào Danh sách xem sau", style: .default, handler: { _ in
            _ = InvidiousService.shared.toggleSaveVideo(video)
        }))
        sheet.addAction(UIAlertAction(title: "Sao chép liên kết YouTube", style: .default, handler: { _ in
            UIPasteboard.general.string = "[https://youtu.be/](https://youtu.be/)\(video.videoId)"
        }))
        sheet.addAction(UIAlertAction(title: "Hủy", style: .cancel, handler: nil))

        if let popover = sheet.popoverPresentationController {
            popover.sourceView = sourceView
            popover.sourceRect = sourceView.bounds
        }
        present(sheet, animated: true, completion: nil)
    }

    func shortsShelfCell(_ cell: ShortsShelfCell, didSelectShort video: VideoItem) {
        openPlayer(with: video)
    }

    private func openPlayer(with video: VideoItem) {
        InvidiousService.shared.addToHistory(video)
        let playerVC = PlayerViewController(video: video)
        playerVC.modalPresentationStyle = .fullScreen
        present(playerVC, animated: true, completion: nil)
    }
}
