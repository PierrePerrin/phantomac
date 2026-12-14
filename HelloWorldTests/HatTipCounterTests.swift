@testable import HelloWorld
import Testing

struct HatTipCounterTests {
    @Test("A new counter starts at zero")
    func startsAtZero() {
        #expect(HatTipCounter().tips == 0)
    }

    @Test("Tipping adds one")
    func tipAddsOne() {
        var counter = HatTipCounter()
        counter.tip()
        counter.tip()
        #expect(counter.tips == 2)
    }

    @Test("Tipping past the limit starts over")
    func wrapsAtLimit() {
        var counter = HatTipCounter()
        for _ in 0..<HatTipCounter.limit {
            counter.tip()
        }
        #expect(counter.tips == HatTipCounter.limit)
        counter.tip()
        #expect(counter.tips == 0)
    }

    @Test("Reset goes back to zero")
    func resetClears() {
        var counter = HatTipCounter()
        counter.tip()
        counter.reset()
        #expect(counter == HatTipCounter())
    }
}
