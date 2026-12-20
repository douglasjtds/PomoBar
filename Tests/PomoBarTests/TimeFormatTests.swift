import Testing
@testable import PomoBar

@Suite("TimerViewModel.format")
struct TimeFormatTests {
    @Test func formatsFullFocus() {
        #expect(TimerViewModel.format(25 * 60) == "25:00")
    }

    @Test func roundsUpPartialSeconds() {
        #expect(TimerViewModel.format(1499.4) == "25:00")
        #expect(TimerViewModel.format(1498.9) == "24:59")
        #expect(TimerViewModel.format(0.2) == "00:01")
    }

    @Test func clampsNegativeToZero() {
        #expect(TimerViewModel.format(0) == "00:00")
        #expect(TimerViewModel.format(-3) == "00:00")
    }
}
