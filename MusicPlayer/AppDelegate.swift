import UIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplicationLaunchOptionsKey: Any]?) -> Bool {
        // Create the player early so the playback audio session and the Lock Screen
        // remote commands are ready before the first song is played.
        AudioPlayerManager.shared.configureAudioSession()

        let navigationController = UINavigationController(rootViewController: LibraryViewController())
        navigationController.navigationBar.barStyle = .black
        navigationController.navigationBar.barTintColor = Theme.barBackground
        navigationController.navigationBar.tintColor = Theme.accent
        navigationController.navigationBar.isTranslucent = false
        navigationController.navigationBar.shadowImage = UIImage()
        navigationController.navigationBar.titleTextAttributes = [
            NSAttributedStringKey.foregroundColor: UIColor.white,
            NSAttributedStringKey.font: UIFont.systemFont(ofSize: 17, weight: .semibold)
        ]
        navigationController.view.backgroundColor = Theme.background

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.backgroundColor = Theme.background
        window.rootViewController = navigationController
        self.window = window
        window.makeKeyAndVisible()

        return true
    }

    func applicationWillResignActive(_ application: UIApplication) {
        // Playback is not paused here: it must continue in the background and on the Lock Screen.
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        // v1 keeps no persisted state. Playback continues because the audio session
        // uses the playback category and Info.plist declares the "audio" background mode.
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
        AudioPlayerManager.shared.updateNowPlayingInfo()
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        // Re-sync the Lock Screen / Control Center state after interruptions.
        AudioPlayerManager.shared.updateNowPlayingInfo()
    }

    func applicationWillTerminate(_ application: UIApplication) {
        // Nothing to save in v1.
    }
}
