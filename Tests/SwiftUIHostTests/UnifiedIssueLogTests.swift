import Foundation
import OSLog
import SwiftTUIRuntime
import SwiftUIHost
import Testing

@Suite("Unified issue log")
struct UnifiedIssueLogTests {
  @Test("the host's default sink writes each issue under the subsystem of SwiftTUI")
  @MainActor
  func issuesReachTheUnifiedLog() throws {
    let start = Date()
    let marker = UUID().uuidString
    for severity in [RuntimeIssueSeverity.warning, .error] {
      RuntimeIssueSink.unifiedLog.report(
        RuntimeIssue(
          severity: severity, code: "test.unifiedLog", origin: .app, message: marker))
    }
    let store = try OSLogStore(scope: .currentProcessIdentifier)
    let entries = try store.getEntries(
      at: store.position(date: start),
      matching: NSPredicate(format: "subsystem == %@", "sh.swifttui")
    )
    .compactMap { $0 as? OSLogEntryLog }
    .filter { $0.composedMessage.contains(marker) }
    #expect(entries.map(\.category) == ["Runtime Issues", "Runtime Issues"])
    #expect(entries.allSatisfy { $0.composedMessage.contains("[test.unifiedLog] from app") })
  }
}
