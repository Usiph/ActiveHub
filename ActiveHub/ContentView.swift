import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        // for now the app opens the member tabs
        // later this will check login and show the right tabs for the role
        MemberTabView()
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
