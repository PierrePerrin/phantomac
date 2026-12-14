import SwiftUI

struct ContentView: View {
    @State private var counter = HatTipCounter()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                Text(verbatim: "🎩")
                    .font(.system(size: 96))
                    .accessibilityHidden(true)
                Text("Hello, world!")
                    .font(.largeTitle.bold())
                    .accessibilityIdentifier("greeting")
                Text("Built and shipped without a Mac.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
                Text("Hats tipped: \(counter.tips)")
                    .font(.headline)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .accessibilityIdentifier("tipCount")
                Button {
                    withAnimation { counter.tip() }
                } label: {
                    Label("Tip the hat", systemImage: "hand.wave")
                        .frame(maxWidth: 320)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("tipButton")
            }
            .padding(32)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset", systemImage: "arrow.counterclockwise") {
                        withAnimation { counter.reset() }
                    }
                    .disabled(counter.tips == 0)
                    .accessibilityIdentifier("resetButton")
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
