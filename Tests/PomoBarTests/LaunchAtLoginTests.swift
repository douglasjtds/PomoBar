import ServiceManagement
import Testing
@testable import PomoBar

@Suite("Abrir ao iniciar o Mac")
struct LaunchAtLoginTests {
    @Test func withoutBundleIsUnavailable() {
        #expect(LaunchAtLogin.state(for: .enabled, hasBundle: false) == .unavailable)
    }

    @Test func enabledStatusIsEnabled() {
        #expect(LaunchAtLogin.state(for: .enabled, hasBundle: true) == .enabled)
    }

    @Test func notRegisteredOrNotFoundIsDisabled() {
        #expect(LaunchAtLogin.state(for: .notRegistered, hasBundle: true) == .disabled)
        #expect(LaunchAtLogin.state(for: .notFound, hasBundle: true) == .disabled)
    }

    @Test func requiresApprovalIsKept() {
        #expect(LaunchAtLogin.state(for: .requiresApproval, hasBundle: true) == .requiresApproval)
    }
}
