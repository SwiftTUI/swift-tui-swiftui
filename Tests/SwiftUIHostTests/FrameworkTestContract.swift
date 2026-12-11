@_spi(Host) @_spi(Testing) import SwiftTUIRuntime

extension NativeRasterHost {
  func contractWaitForSurface(
    matching predicate: @escaping @Sendable (RasterSurface) -> Bool
  ) async -> RasterSurface {
    await waitForSurface(matching: predicate)
  }

  func contractWaitForFrame(
    matching predicate: @escaping @Sendable (SemanticFrame) -> Bool
  ) async -> SemanticFrame {
    await waitForFrame(matching: predicate)
  }

  func contractWaitForFrames(
    matching predicate: @escaping @Sendable ([SemanticFrame]) -> Bool
  ) async -> [SemanticFrame] {
    await waitForFrames(matching: predicate)
  }

  @discardableResult
  func contractPresent(_ frame: SemanticFrame) throws -> HostOutputMetrics {
    try present(frame)
  }
}
