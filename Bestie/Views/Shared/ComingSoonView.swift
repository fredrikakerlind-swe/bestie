import SwiftUI

/// Tillfällig vy för flikar som inte är byggda ännu.
struct ComingSoonView: View {
    let title: String
    let icon: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.accent)
                Text("Kommer snart")
                    .font(.title2.bold())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle(title)
        }
    }
}
