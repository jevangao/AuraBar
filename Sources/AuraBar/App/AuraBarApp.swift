import AppKit

/// AuraBar 菜单栏/悬浮灵动音乐胶囊应用入口
@MainActor
final class AuraBarAppDelegate: NSObject, NSApplicationDelegate {
    private var appState: AppState?
    private var coordinator: CapsuleHostCoordinator?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 以无 Dock 图标的纯净菜单栏常驻应用运行
        NSApp.setActivationPolicy(.accessory)

        let state = AppState()
        let hostCoordinator = CapsuleHostCoordinator(state: state)

        self.appState = state
        self.coordinator = hostCoordinator

        hostCoordinator.start()
        state.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        coordinator?.stop()
        appState?.stop()
    }
}

@main
enum AuraBarMain {
    static func main() {
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            let delegate = AuraBarAppDelegate()
            app.delegate = delegate
            withExtendedLifetime(delegate) {
                app.run()
            }
        }
    }
}
