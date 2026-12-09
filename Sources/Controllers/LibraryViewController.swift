import UIKit

final class LibraryViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let headerView = UIView()
    private let headerTitle = UILabel()
    private let tableView = UITableView(frame: .zero, style: .grouped)

    private var historyList: [VideoItem] = []
    private var savedList: [VideoItem] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ytBackground
        setupUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadLocalData()
    }

    private func reloadLocalData() {
        historyList = InvidiousService.shared.getHistory()
        savedList = InvidiousService.shared.getSavedVideos()
        tableView.reloadData()
    }

    private func setupUI() {
        headerView.translatesAutoresizingMaskIntoConstraints = false
        headerView.backgroundColor = .ytBackground
        view.addSubview(headerView)

        headerTitle.translatesAutoresizingMaskIntoConstraints = false
        headerTitle.text = "Bạn"
        headerTitle.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        headerTitle.textColor = .ytPrimaryText
        headerView.addSubview(headerTitle)

        let divider = UIView()
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.backgroundColor = .ytDivider
        headerView.addSubview(divider)

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .ytBackground
        tableView.separatorColor = .ytDivider
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(RelatedVideoCell.self, forCellReuseIdentifier: RelatedVideoCell.reuseId)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 52),

            headerTitle.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            headerTitle.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            divider.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5),

            tableView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: bottomLayoutGuide.topAnchor)
        ])
    }

    // MARK: - TableView DataSource

    func numberOfSections(in tableView: UITableView) -> Int {
        return 3
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return "Cài đặt Invidious API & Chất lượng phát (Tối ưu iPad Air 1)"
        case 1: return "Danh sách đã lưu (\(savedList.count))"
        case 2: return "Lịch sử xem gần đây (\(historyList.count))"
        default: return nil
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return 4
        case 1: return max(1, savedList.count)
        case 2: return max(1, historyList.count)
        default: return 0
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 {
            let cell = UITableViewCell(style: .value1, reuseIdentifier: "SettingCell")
            cell.accessoryType = .disclosureIndicator
            cell.textLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
            cell.textLabel?.textColor = .ytPrimaryText
            cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 14)
            cell.detailTextLabel?.textColor = .ytSecondaryText

            switch indexPath.row {
            case 0:
                cell.textLabel?.text = "Máy chủ Invidious hiện tại"
                cell.detailTextLabel?.text = InvidiousService.shared.currentBaseURL
            case 1:
                cell.textLabel?.text = "Độ phân giải mặc định"
                cell.detailTextLabel?.text = InvidiousService.shared.preferredQuality
            case 2:
                cell.textLabel?.text = "Giải phóng bộ nhớ đệm ảnh (RAM)"
                cell.detailTextLabel?.text = "Dọn dẹp ngay"
            case 3:
                cell.textLabel?.text = "Xóa lịch sử xem"
                cell.textLabel?.textColor = .ytRed
                cell.detailTextLabel?.text = ""
            default:
                break
            }
            return cell
        }

        let items = (indexPath.section == 1) ? savedList : historyList
        if items.isEmpty {
            let emptyCell = UITableViewCell(style: .default, reuseIdentifier: "EmptyCell")
            emptyCell.textLabel?.text = (indexPath.section == 1) ? "Chưa có video nào được lưu." : "Chưa có lịch sử xem."
            emptyCell.textLabel?.textColor = .ytSecondaryText
            emptyCell.textLabel?.font = UIFont.systemFont(ofSize: 14)
            emptyCell.selectionStyle = .none
            return emptyCell
        }

        let cell = tableView.dequeueReusableCell(withIdentifier: RelatedVideoCell.reuseId, for: indexPath) as! RelatedVideoCell
        cell.configure(with: items[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if indexPath.section == 0 {
            handleSettingTap(row: indexPath.row)
            return
        }

        let items = (indexPath.section == 1) ? savedList : historyList
        guard !items.isEmpty else { return }
        let video = items[indexPath.row]
        InvidiousService.shared.addToHistory(video)
        let player = PlayerViewController(video: video)
        player.modalPresentationStyle = .fullScreen
        present(player, animated: true, completion: nil)
    }

    private func handleSettingTap(row: Int) {
        switch row {
        case 0:
            let alert = UIAlertController(
                title: "Cấu hình URL Invidious",
                message: "Nhập URL instance (ví dụ: [https://inv.nadeko.net](https://inv.nadeko.net)). Để trống để dùng chế độ tự động chuyển máy chủ dự phòng.",
                preferredStyle: .alert
            )
            alert.addTextField { tf in
                tf.placeholder = "[https://inv.nadeko.net](https://inv.nadeko.net)"
                tf.text = InvidiousService.shared.customBaseURL
                tf.keyboardType = .URL
                tf.autocapitalizationType = .none
                tf.autocorrectionType = .no
            }
            alert.addAction(UIAlertAction(title: "Lưu", style: .default, handler: { [weak self] _ in
                InvidiousService.shared.customBaseURL = alert.textFields?.first?.text
                self?.tableView.reloadData()
            }))
            alert.addAction(UIAlertAction(title: "Dùng mặc định", style: .destructive, handler: { [weak self] _ in
                InvidiousService.shared.customBaseURL = nil
                self?.tableView.reloadData()
            }))
            alert.addAction(UIAlertAction(title: "Hủy", style: .cancel, handler: nil))
            present(alert, animated: true, completion: nil)

        case 1:
            let sheet = UIAlertController(title: "Chọn chất lượng mặc định", message: "720p được khuyến nghị cho chip A7 trên iPad Air 1", preferredStyle: .actionSheet)
            for q in ["360p", "720p", "1080p"] {
                sheet.addAction(UIAlertAction(title: q, style: .default, handler: { [weak self] _ in
                    InvidiousService.shared.preferredQuality = q
                    self?.tableView.reloadData()
                }))
            }
            sheet.addAction(UIAlertAction(title: "Hủy", style: .cancel, handler: nil))
            if let popover = sheet.popoverPresentationController {
                popover.sourceView = tableView
                popover.sourceRect = CGRect(x: view.bounds.midX, y: 120, width: 1, height: 1)
            }
            present(sheet, animated: true, completion: nil)

        case 2:
            ImageLoader.shared.clearMemoryCache()
            let done = UIAlertController(title: "Đã giải phóng RAM", message: "Toàn bộ bộ nhớ đệm ảnh thumbnail đã được xóa.", preferredStyle: .alert)
            done.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            present(done, animated: true, completion: nil)

        case 3:
            InvidiousService.shared.clearHistory()
            reloadLocalData()

        default:
            break
        }
    }
}
