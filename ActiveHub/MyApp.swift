import SwiftUI
import FirebaseCore


class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()

    return true
  }
}

@main
struct YourApp: App {
  // register app delegate for Firebase setup
  @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

  // one sign-in state shared by the whole app
  @State private var auth = AuthViewModel()

  var body: some Scene {
    WindowGroup {
      // no NavigationView here, each tab has its own NavigationStack
      ContentView()
        .environment(auth)
    }
  }
}
