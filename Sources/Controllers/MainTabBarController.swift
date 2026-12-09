import UIKit

final class MainTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        tabBar.isTranslucent = false
        tabBar.barTintColor = .ytBackground
        tabBar.tintColor = .ytPrimaryText
        if #available(iOS 10.0, *) {
            tabBar.unselectedItemTintColor = .ytSecondaryText
        }

        let homeVC = HomeViewController()
        let homeNav = UINavigationController(rootViewController: homeVC)
        homeNav.setNavigationBarHidden(true, animated: false)
        homeNav.tabBarItem = UITabBarItem(
            title: "Trang chủ",
            image: drawIcon(type: .home, selected: false),
            selectedImage: drawIcon(type: .home, selected: true)
        )

        let shortsVC = ShortsViewController()
        let shortsNav = UINavigationController(rootViewController: shortsVC)
        shortsNav.setNavigationBarHidden(true, animated: false)
        shortsNav.tabBarItem = UITabBarItem(
            title: "Shorts",
            image: drawIcon(type: .shorts, selected: false),
            selectedImage: drawIcon(type: .shorts, selected: true)
        )

        let libraryVC = LibraryViewController()
        let libraryNav = UINavigationController(rootViewController: libraryVC)
        libraryNav.setNavigationBarHidden(true, animated: false)
        libraryNav.tabBarItem = UITabBarItem(
            title: "Bạn",
            image: drawIcon(type: .profile, selected: false),
            selectedImage: drawIcon(type: .profile, selected: true)
        )

        viewControllers = [homeNav, shortsNav, libraryNav]
    }

    private enum TabIconType {
        case home, shorts, profile
    }

    private func drawIcon(type: TabIconType, selected: Bool) -> UIImage? {
        let size = CGSize(width: 24, height: 24)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        guard let ctx = UIGraphicsGetCurrentContext() else { return nil }

        let color: UIColor = selected ? .ytPrimaryText : .ytSecondaryText
        ctx.setStrokeColor(color.cgColor)
        ctx.setFillColor(color.cgColor)
        ctx.setLineWidth(1.8)

        switch type {
        case .home:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 3, y: 11))
            path.addLine(to: CGPoint(x: 12, y: 3))
            path.addLine(to: CGPoint(x: 21, y: 11))
            path.addLine(to: CGPoint(x: 19, y: 11))
            path.addLine(to: CGPoint(x: 19, y: 21))
            path.addLine(to: CGPoint(x: 14, y: 21))
            path.addLine(to: CGPoint(x: 14, y: 14))
            path.addLine(to: CGPoint(x: 10, y: 14))
            path.addLine(to: CGPoint(x: 10, y: 21))
            path.addLine(to: CGPoint(x: 5, y: 21))
            path.addLine(to: CGPoint(x: 5, y: 11))
            path.close()
            selected ? path.fill() : path.stroke()

        case .shorts:
            let rect = UIBezierPath(roundedRect: CGRect(x: 5, y: 3, width: 14, height: 18), cornerRadius: 4)
            selected ? rect.fill() : rect.stroke()
            let play = UIBezierPath()
            play.move(to: CGPoint(x: 10, y: 9))
            play.addLine(to: CGPoint(x: 16, y: 12))
            play.addLine(to: CGPoint(x: 10, y: 15))
            play.close()
            if selected {
                ctx.setFillColor(UIColor.white.cgColor)
            }
            play.fill()

        case .profile:
            let head = UIBezierPath(ovalIn: CGRect(x: 8, y: 4, width: 8, height: 8))
            let body = UIBezierPath(roundedRect: CGRect(x: 4, y: 14, width: 16, height: 7), cornerRadius: 3.5)
            if selected {
                head.fill()
                body.fill()
            } else {
                head.stroke()
                body.stroke()
            }
        }

        let img = UIGraphicsGetImageFromCurrentImageContext()?.withRenderingMode(.alwaysOriginal)
        UIGraphicsEndImageContext()
        return img
    }
}
