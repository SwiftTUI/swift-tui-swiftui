import OSLog
public import SwiftTUIRuntime

extension RuntimeIssueSink {
  /// Reports to the unified log, the default destination of the SwiftUI host.
  ///
  /// The subsystem is `sh.swifttui`, which every log of SwiftTUI uses, and the
  /// category is `Runtime Issues`. Filter the console of Xcode by the subsystem,
  /// or read it in a terminal:
  ///
  /// ```sh
  /// log stream --predicate 'subsystem == "sh.swifttui"'
  /// ```
  public static var unifiedLog: RuntimeIssueSink {
    RuntimeIssueSink { issue in
      let message = issue.description
      switch issue.severity {
      case .warning:
        runtimeIssueLogger.warning("\(message, privacy: .public)")
      case .error:
        runtimeIssueLogger.error("\(message, privacy: .public)")
      }
    }
  }
}

private let runtimeIssueLogger = Logger(subsystem: "sh.swifttui", category: "Runtime Issues")
