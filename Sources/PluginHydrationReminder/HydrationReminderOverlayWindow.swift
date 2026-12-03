import KitReminder
import SwiftUI
#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

/// 喝水提醒的全屏遮罩。
///
/// 遮罩覆盖所有显示器（用外接大屏工作的用户正是最需要提醒的人），
/// 具体实现见 `ReminderOverlayController`。
///
/// ## 为什么要做成单例
///
/// 早期实现每次提醒都 `HydrationReminderOverlayWindow()` 新建一个临时对象，
/// 表达式求值完对象即被释放，其内部的控制器随之释放；
/// 控制器负责淡出关闭的延迟回调因此永远不会执行，
/// 全屏遮罩**永久滞留屏幕**，且因忽略鼠标事件而无法关闭。
///
/// 改为单例后，遮罩与它的控制器在整个 App 生命周期内都存活，
/// 淡出回调必定执行；同时 `dismissAll()` 能真正关掉当前这一块遮罩。
@MainActor
final class HydrationReminderOverlayWindow {
    /// 全局唯一的遮罩实例。
    static let shared = HydrationReminderOverlayWindow()

    private let controller = ReminderOverlayController {
        AnyView(HydrationGradientView())
    }

    private init() {}

    /// 在所有屏幕上显示遮罩，动画淡入后自动淡出。
    func showAndFadeOut() {
        controller.showAndFadeOut()
    }

    /// 立即关闭当前遮罩（停止提醒、卸载插件时调用）。
    func dismissAll() {
        controller.dismissAll()
    }
}

private struct HydrationGradientView: View {
    @State private var isAnimating = false
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.3), Color.blue.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            VStack(spacing: 20) {
                HostAppLogoView()

                Image(systemName: "drop.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                    .scaleEffect(isAnimating ? 1.1 : 1.0)
                    .animation(Animation.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isAnimating)
                Text(String(localized: "Hydration", table: "HydrationReminder", bundle: .module))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.primary)
                Text(String(localized: "Don't forget to drink some water!", table: "HydrationReminder", bundle: .module))
                    .font(.system(size: 18))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .padding(40)
        }
        .onAppear { isAnimating = true }
    }
}

/// 宿主 App 图标（App logo）。
///
/// 共享包不内置品牌素材，直接读取当前宿主的 App 图标，
/// 因此 Wakey、Lumi 等宿主无需额外配置就能显示各自的 logo。
private struct HostAppLogoView: View {
    private let size: CGFloat = 76

    var body: some View {
        #if os(macOS)
        Image(nsImage: NSApplication.shared.applicationIconImage)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            .accessibilityHidden(true)
        #elseif os(iOS)
        if let icon = Self.bundleAppIcon {
            Image(uiImage: icon)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
                .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                .accessibilityHidden(true)
        }
        #endif
    }

    #if os(iOS)
    /// 与设置页头部一致：从主 App 的图标配置读取当前图标，
    /// 而不是把 AppIcon.appiconset 当普通图片资源读取。
    @MainActor
    private static var bundleAppIcon: UIImage? {
        let info = Bundle.main.infoDictionary ?? [:]
        let iconsKey = UIDevice.current.userInterfaceIdiom == .pad
            ? "CFBundleIcons~ipad"
            : "CFBundleIcons"
        let icons = (info[iconsKey] as? [String: Any]) ?? (info["CFBundleIcons"] as? [String: Any])

        if let alternateName = UIApplication.shared.alternateIconName,
           let alternateIcons = icons?["CFBundleAlternateIcons"] as? [String: [String: Any]],
           let alternateIcon = alternateIcons[alternateName],
           let image = loadImage(from: alternateIcon) {
            return image
        }

        guard let primaryIcon = icons?["CFBundlePrimaryIcon"] as? [String: Any] else {
            return nil
        }
        return loadImage(from: primaryIcon)
    }

    private static func loadImage(from icon: [String: Any]) -> UIImage? {
        guard let iconFiles = icon["CFBundleIconFiles"] as? [String] else {
            return nil
        }
        return iconFiles.lazy.compactMap { UIImage(named: $0) }.first
    }
    #endif
}
