import UIKit
import AVKit
import AVFoundation
import WebKit

final class PlayerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let initialVideo: VideoItem
    private var detail: VideoDetailResponse?
    private var relatedVideos: [VideoItem] = []

    // Player
    private let playerContainer = UIView()
    private let playerViewController = AVPlayerViewController()
    private var player: AVPlayer?
    private var webView: WKWebView!
    private var isUsingEmbedFallback: Bool = false
    private let closeButton = UIButton(type: .system)
    private let loadingIndicator = UIActivityIndicatorView(style: .whiteLarge)

    // Metadata & Controls
    private let infoScrollView = UIScrollView()
    private let infoStack = UIStackView()
    private let videoTitleLabel = UILabel()
    private let videoStatsLabel = UILabel()
    private let channelRow = UIView()
    private let channelAvatar = UIImageView()
    private let channelNameLabel = UILabel()
    private let subCountLabel = UILabel()

    private let controlsScrollView = UIScrollView()
    private let controlsStack = UIStackView()
    private let btn360p = UIButton(type: .system)
    private let btn720p = UIButton(type: .system)
    private let btn1080p = UIButton(type: .system)
    private let bgAudioButton = UIButton(type: .system)
    private let saveButton = UIButton(type: .system)

    // Related Table
    private let relatedTableView = UITableView(frame: .zero, style: .plain)

    private var selectedQuality: String = InvidiousService.shared.preferredQuality
    private var isBackgroundAudioEnabled: Bool = true
    private var streamMap: [String: URL] = [:]

    // Dynamic Constraints cho Landscape (2 cột) vs Portrait (xếp tầng dọc)
    private var activeLayoutConstraints: [NSLayoutConstraint] = []

    init(video: VideoItem) {
        self.initialVideo = video
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        player?.pause()
        player = nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ytBackground
        setupSubviews()
        applyResponsiveConstraints(for: view.bounds.size)
        populateInitialMetadata()
        observeBackgroundLifecycle()
        loadVideoDetail()
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.applyResponsiveConstraints(for: size)
            self.view.layoutIfNeeded()
        }, completion: nil)
    }

    private func setupSubviews() {
        // 1. Player Container (16:9)
        playerContainer.translatesAutoresizingMaskIntoConstraints = false
        playerContainer.backgroundColor = .black
        view.addSubview(playerContainer)

        addChild(playerViewController)
        playerViewController.view.translatesAutoresizingMaskIntoConstraints = false
        playerViewController.showsPlaybackControls = true
        playerViewController.videoGravity = .resizeAspect
        playerContainer.addSubview(playerViewController.view)
        playerViewController.didMove(toParent: self)

        NSLayoutConstraint.activate([
            playerViewController.view.topAnchor.constraint(equalTo: playerContainer.topAnchor),
            playerViewController.view.leadingAnchor.constraint(equalTo: playerContainer.leadingAnchor),
            playerViewController.view.trailingAnchor.constraint(equalTo: playerContainer.trailingAnchor),
            playerViewController.view.bottomAnchor.constraint(equalTo: playerContainer.bottomAnchor)
        ])

        // WKWebView du phong khi Invidious loi/chan
        let webConfig = WKWebViewConfiguration()
        webConfig.allowsInlineMediaPlayback = true
        if #available(iOS 10.0, *) {
            webConfig.mediaTypesRequiringUserActionForPlayback = []
        } else {
            webConfig.requiresUserActionForMediaPlayback = false
        }

        webView = WKWebView(frame: .zero, configuration: webConfig)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.scrollView.isScrollEnabled = false
        webView.isHidden = true
        playerContainer.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: playerContainer.topAnchor),
            webView.leadingAnchor.constraint(equalTo: playerContainer.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: playerContainer.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: playerContainer.bottomAnchor)
        ])

        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        loadingIndicator.hidesWhenStopped = true
        playerContainer.addSubview(loadingIndicator)
        NSLayoutConstraint.activate([
            loadingIndicator.centerXAnchor.constraint(equalTo: playerContainer.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: playerContainer.centerYAnchor)
        ])

        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setTitle("✕ Đóng", for: .normal)
        closeButton.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        closeButton.setTitleColor(.white, for: .normal)
        closeButton.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        closeButton.layer.cornerRadius = 14
        closeButton.contentEdgeInsets = UIEdgeInsets(top: 5, left: 12, bottom: 5, right: 12)
        closeButton.addTarget(self, action: #selector(didTapClose), for: .touchUpInside)
        playerContainer.addSubview(closeButton)

        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: playerContainer.topAnchor, constant: 12),
            closeButton.leadingAnchor.constraint(equalTo: playerContainer.leadingAnchor, constant: 12)
        ])

        // 2. Metadata & Pill Buttons
        infoScrollView.translatesAutoresizingMaskIntoConstraints = false
        infoScrollView.showsVerticalScrollIndicator = false
        view.addSubview(infoScrollView)

        infoStack.translatesAutoresizingMaskIntoConstraints = false
        infoStack.axis = .vertical
        infoStack.spacing = 10
        infoScrollView.addSubview(infoStack)

        NSLayoutConstraint.activate([
            infoStack.topAnchor.constraint(equalTo: infoScrollView.topAnchor, constant: 12),
            infoStack.leadingAnchor.constraint(equalTo: infoScrollView.leadingAnchor, constant: 16),
            infoStack.trailingAnchor.constraint(equalTo: infoScrollView.trailingAnchor, constant: -16),
            infoStack.bottomAnchor.constraint(equalTo: infoScrollView.bottomAnchor, constant: -12),
            infoStack.widthAnchor.constraint(equalTo: infoScrollView.widthAnchor, constant: -32)
        ])

        videoTitleLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        videoTitleLabel.textColor = .ytPrimaryText
        videoTitleLabel.numberOfLines = 3
        infoStack.addArrangedSubview(videoTitleLabel)

        videoStatsLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        videoStatsLabel.textColor = .ytSecondaryText
        infoStack.addArrangedSubview(videoStatsLabel)

        // Channel info
        channelRow.translatesAutoresizingMaskIntoConstraints = false
        channelAvatar.translatesAutoresizingMaskIntoConstraints = false
        channelAvatar.backgroundColor = UIColor(hex: 0xDDDDDD)
        channelAvatar.layer.cornerRadius = 18
        channelAvatar.layer.masksToBounds = true
        channelAvatar.contentMode = .scaleAspectFill
        channelRow.addSubview(channelAvatar)

        channelNameLabel.translatesAutoresizingMaskIntoConstraints = false
        channelNameLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        channelNameLabel.textColor = .ytPrimaryText
        channelRow.addSubview(channelNameLabel)

        subCountLabel.translatesAutoresizingMaskIntoConstraints = false
        subCountLabel.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        subCountLabel.textColor = .ytSecondaryText
        channelRow.addSubview(subCountLabel)

        NSLayoutConstraint.activate([
            channelRow.heightAnchor.constraint(equalToConstant: 40),
            channelAvatar.leadingAnchor.constraint(equalTo: channelRow.leadingAnchor),
            channelAvatar.centerYAnchor.constraint(equalTo: channelRow.centerYAnchor),
            channelAvatar.widthAnchor.constraint(equalToConstant: 36),
            channelAvatar.heightAnchor.constraint(equalToConstant: 36),

            channelNameLabel.topAnchor.constraint(equalTo: channelAvatar.topAnchor),
            channelNameLabel.leadingAnchor.constraint(equalTo: channelAvatar.trailingAnchor, constant: 10),
            channelNameLabel.trailingAnchor.constraint(equalTo: channelRow.trailingAnchor),

            subCountLabel.bottomAnchor.constraint(equalTo: channelAvatar.bottomAnchor),
            subCountLabel.leadingAnchor.constraint(equalTo: channelNameLabel.leadingAnchor),
            subCountLabel.trailingAnchor.constraint(equalTo: channelRow.trailingAnchor)
        ])
        infoStack.addArrangedSubview(channelRow)

        // Pill Action Bar
        controlsScrollView.translatesAutoresizingMaskIntoConstraints = false
        controlsScrollView.showsHorizontalScrollIndicator = false
        controlsScrollView.heightAnchor.constraint(equalToConstant: 38).isActive = true

        controlsStack.translatesAutoresizingMaskIntoConstraints = false
        controlsStack.axis = .horizontal
        controlsStack.spacing = 8
        controlsScrollView.addSubview(controlsStack)

        NSLayoutConstraint.activate([
            controlsStack.topAnchor.constraint(equalTo: controlsScrollView.topAnchor),
            controlsStack.leadingAnchor.constraint(equalTo: controlsScrollView.leadingAnchor),
            controlsStack.trailingAnchor.constraint(equalTo: controlsScrollView.trailingAnchor),
            controlsStack.bottomAnchor.constraint(equalTo: controlsScrollView.bottomAnchor),
            controlsStack.heightAnchor.constraint(equalTo: controlsScrollView.heightAnchor)
        ])

        configurePillButton(btn360p, title: "360p", tag: 360)
        configurePillButton(btn720p, title: "720p", tag: 720)
        configurePillButton(btn1080p, title: "1080p", tag: 1080)
        btn360p.addTarget(self, action: #selector(didSelectQualityButton(_:)), for: .touchUpInside)
        btn720p.addTarget(self, action: #selector(didSelectQualityButton(_:)), for: .touchUpInside)
        btn1080p.addTarget(self, action: #selector(didSelectQualityButton(_:)), for: .touchUpInside)

        configurePillButton(bgAudioButton, title: "🎧 Nghe nền: BẬT", tag: 1)
        bgAudioButton.addTarget(self, action: #selector(didToggleBackgroundAudio), for: .touchUpInside)

        configurePillButton(saveButton, title: "🔖 Lưu", tag: 2)
        saveButton.addTarget(self, action: #selector(didTapSave), for: .touchUpInside)

        [btn360p, btn720p, btn1080p, bgAudioButton, saveButton].forEach {
            controlsStack.addArrangedSubview($0)
        }
        infoStack.addArrangedSubview(controlsScrollView)
        updateControlButtonStyles()

        // 3. Related Videos Table
        relatedTableView.translatesAutoresizingMaskIntoConstraints = false
        relatedTableView.backgroundColor = .ytBackground
        relatedTableView.separatorStyle = .none
        relatedTableView.dataSource = self
        relatedTableView.delegate = self
        relatedTableView.register(RelatedVideoCell.self, forCellReuseIdentifier: RelatedVideoCell.reuseId)
        view.addSubview(relatedTableView)
    }

    private func configurePillButton(_ button: UIButton, title: String, tag: Int) {
        button.setTitle(title, for: .normal)
        button.tag = tag
        button.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        button.layer.cornerRadius = 17
        button.layer.masksToBounds = true
        button.contentEdgeInsets = UIEdgeInsets(top: 6, left: 14, bottom: 6, right: 14)
    }

    private func updateControlButtonStyles() {
        let qualityButtons = [(btn360p, "360p"), (btn720p, "720p"), (btn1080p, "1080p")]
        for (btn, label) in qualityButtons {
            let active = (selectedQuality == label)
            btn.backgroundColor = active ? .ytPrimaryText : .ytChipBg
            btn.setTitleColor(active ? .white : .ytPrimaryText, for: .normal)
        }

        bgAudioButton.backgroundColor = isBackgroundAudioEnabled ? .ytPrimaryText : .ytChipBg
        bgAudioButton.setTitleColor(isBackgroundAudioEnabled ? .white : .ytPrimaryText, for: .normal)
        bgAudioButton.setTitle(isBackgroundAudioEnabled ? "🎧 Nghe nền: BẬT" : "🎧 Nghe nền: TẮT", for: .normal)

        let saved = InvidiousService.shared.isVideoSaved(videoId: initialVideo.videoId)
        saveButton.backgroundColor = saved ? .ytPrimaryText : .ytChipBg
        saveButton.setTitleColor(saved ? .white : .ytPrimaryText, for: .normal)
        saveButton.setTitle(saved ? "✓ Đã lưu" : "🔖 Lưu", for: .normal)
    }

    // MARK: - Responsive Layout (Landscape 2 Columns vs Portrait Stacked)

    private func applyResponsiveConstraints(for size: CGSize) {
        NSLayoutConstraint.deactivate(activeLayoutConstraints)
        activeLayoutConstraints.removeAll()

        let isLandscape = size.width > size.height

        if isLandscape {
            activeLayoutConstraints = [
                playerContainer.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
                playerContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                playerContainer.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.62),
                playerContainer.heightAnchor.constraint(equalTo: playerContainer.widthAnchor, multiplier: 9.0 / 16.0),

                infoScrollView.topAnchor.constraint(equalTo: playerContainer.bottomAnchor),
                infoScrollView.leadingAnchor.constraint(equalTo: playerContainer.leadingAnchor),
                infoScrollView.trailingAnchor.constraint(equalTo: playerContainer.trailingAnchor),
                infoScrollView.bottomAnchor.constraint(equalTo: bottomLayoutGuide.topAnchor),

                relatedTableView.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
                relatedTableView.leadingAnchor.constraint(equalTo: playerContainer.trailingAnchor),
                relatedTableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                relatedTableView.bottomAnchor.constraint(equalTo: bottomLayoutGuide.topAnchor)
            ]
        } else {
            activeLayoutConstraints = [
                playerContainer.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
                playerContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                playerContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                playerContainer.heightAnchor.constraint(equalTo: playerContainer.widthAnchor, multiplier: 9.0 / 16.0),

                infoScrollView.topAnchor.constraint(equalTo: playerContainer.bottomAnchor),
                infoScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                infoScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                infoScrollView.heightAnchor.constraint(equalToConstant: 185),

                relatedTableView.topAnchor.constraint(equalTo: infoScrollView.bottomAnchor),
                relatedTableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                relatedTableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                relatedTableView.bottomAnchor.constraint(equalTo: bottomLayoutGuide.topAnchor)
            ]
        }

        NSLayoutConstraint.activate(activeLayoutConstraints)
    }

    // MARK: - Playback & Background Audio

    private func observeBackgroundLifecycle() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    @objc private func appDidEnterBackground() {
        if isUsingEmbedFallback { return }
        if isBackgroundAudioEnabled {
            playerViewController.player = nil
            player?.play()
        } else {
            player?.pause()
        }
    }

    @objc private func appWillEnterForeground() {
        if isUsingEmbedFallback { return }
        if playerViewController.player == nil {
            playerViewController.player = player
        }
    }

    private func populateInitialMetadata() {
        videoTitleLabel.text = initialVideo.title
        videoStatsLabel.text = VietnameseFormatter.formatMetadata(
            views: initialVideo.viewCount,
            published: initialVideo.published,
            fallbackText: initialVideo.publishedText
        )
        channelNameLabel.text = initialVideo.author
        _ = ImageLoader.shared.loadImage(from: initialVideo.avatarURL, targetSize: CGSize(width: 48, height: 48)) { [weak self] img in
            self?.channelAvatar.image = img
        }
    }

    private func loadVideoDetail() {
        loadingIndicator.startAnimating()
        InvidiousService.shared.fetchVideoDetail(videoId: initialVideo.videoId) { [weak self] result in
            guard let self = self else { return }
            self.loadingIndicator.stopAnimating()

            switch result {
            case .success(let detail):
                self.detail = detail
                self.videoTitleLabel.text = detail.title
                self.videoStatsLabel.text = VietnameseFormatter.formatMetadata(
                    views: detail.viewCount,
                    published: detail.published,
                    fallbackText: detail.publishedText
                )
                self.channelNameLabel.text = detail.author
                if let subs = detail.subCountText, !subs.isEmpty {
                    self.subCountLabel.text = "\(subs) người đăng ký"
                }
                if let avatarUrl = detail.authorThumbnails?.last?.url {
                    _ = ImageLoader.shared.loadImage(from: avatarUrl, targetSize: CGSize(width: 48, height: 48)) { [weak self] img in
                        self?.channelAvatar.image = img
                    }
                }

                self.relatedVideos = detail.recommendedVideos ?? []
                self.relatedTableView.reloadData()

                self.parseStreamsAndPlay(detail: detail)

            case .failure:
                self.loadEmbedFallback(videoId: self.initialVideo.videoId)
            }
        }
    }

    private func loadEmbedFallback(videoId: String) {
        guard !videoId.isEmpty else { return }
        isUsingEmbedFallback = true
        player?.pause()
        playerViewController.view.isHidden = true
        webView.isHidden = false

        let embedURL = "https://www.youtube.com/embed/" + videoId + "?playsinline=1&autoplay=1&rel=0&modestbranding=1"
        let html = "<!DOCTYPE html><html><head><meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no\"><style>html,body{margin:0;padding:0;width:100%;height:100%;background:#000;overflow:hidden}iframe{position:absolute;top:0;left:0;
