import SwiftUI

@main
struct CenteredKeyboardApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var text = ""

    var body: some View {
        Form {
            Section("Turn it on") {
                Text("1. Open Settings › General › Keyboard › Keyboards › Add New Keyboard.")
                Text("2. Choose Centered.")
                Text("3. Tap the box below, then hold the globe key and pick Centered.")
            }
            Section("Try it here") {
                TextField("Type something", text: $text, axis: .vertical)
                    .lineLimit(4...8)
            }
            Section("Change the width") {
                Text("Hold the 123 key, then tap − or +.")
            }
        }
    }
}
