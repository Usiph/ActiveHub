import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        // RootView shows Welcome, the set-up screens or the tab bar of the signed-in role
        RootView()
    }
}

#Preview {
    ContentView()
        .environment(AuthViewModel())
}


#Playground {
    _ = 1 + 2
}
