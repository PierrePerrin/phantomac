import Foundation

/// The app's only piece of logic: counts hat tips. Kept apart from the view so unit tests
/// can check it without a simulator screen (HelloWorldTests/HatTipCounterTests.swift).
struct HatTipCounter: Equatable {
    private(set) var tips = 0

    /// The most tips the counter keeps; tipping again starts over.
    static let limit = 99

    mutating func tip() {
        tips = tips >= Self.limit ? 0 : tips + 1
    }

    mutating func reset() {
        tips = 0
    }
}
