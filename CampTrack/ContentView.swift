import SwiftUI

struct ContentView: View {
    var body: some View {
        RootView()
    }
}

#Preview {
    ContentView()
        .environmentObject(PreviewData.authService())
        .environmentObject(PreviewData.campService())
        .environmentObject(PreviewData.notificationService())
}
