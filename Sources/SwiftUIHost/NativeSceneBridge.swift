import SwiftTUIRuntime

@MainActor
final class NativeSceneBridge {
  enum BridgeError: Error, Equatable {
    case missingSession
  }

  let descriptor: SwiftUIHostSceneDescriptor

  private var style: SwiftUIHostTerminalStyle
  private var session: (any HostedSceneSessionHandling)?
  private var rasterHost: NativeRasterHost?
  private var focusPresentation: FocusPresentation = .none
  private var manualKeyboardPresentationRequested = false
  private(set) var lastViewportSize: CellSize?
  private(set) var lastCellPixelSize: PixelSize?
  private(set) var lastPointerInputCapabilities: PointerInputCapabilities = .cellOnly

  init(
    descriptor: SwiftUIHostSceneDescriptor,
    style: SwiftUIHostTerminalStyle
  ) {
    self.descriptor = descriptor
    self.style = style
  }

  func attach(
    session: any HostedSceneSessionHandling,
    rasterHost: NativeRasterHost
  ) {
    self.session = session
    self.rasterHost = rasterHost
    // Publish the pointer paradigm before the first layout: the host is
    // constructed as `.cellOnly` (the desktop default), so without this a
    // touch platform would render its first frame unable to pan.
    lastPointerInputCapabilities = Self.pointerInputCapabilities(for: lastCellPixelSize)
    rasterHost.updateSurfaceCapabilities(
      cellPixelSize: lastCellPixelSize,
      pointerInputCapabilities: lastPointerInputCapabilities
    )
    syncSessionStyle()
  }

  func startSession() async throws -> RunLoopExitReason {
    guard let session else {
      throw BridgeError.missingSession
    }
    return try await session.start()
  }

  func stopSession() {
    session?.stop()
  }

  func apply(style: SwiftUIHostTerminalStyle) {
    self.style = style
    syncSessionStyle()
  }

  func resize(
    to size: CellSize,
    cellPixelSize: PixelSize?
  ) {
    guard size.width > 0, size.height > 0 else {
      return
    }

    let pointerInputCapabilities = Self.pointerInputCapabilities(
      for: cellPixelSize
    )
    guard
      size != lastViewportSize || cellPixelSize != lastCellPixelSize
        || pointerInputCapabilities != lastPointerInputCapabilities
    else {
      return
    }

    lastViewportSize = size
    lastCellPixelSize = cellPixelSize
    lastPointerInputCapabilities = pointerInputCapabilities
    rasterHost?.updateSurfaceSize(size)
    rasterHost?.updateSurfaceCapabilities(
      cellPixelSize: cellPixelSize,
      pointerInputCapabilities: pointerInputCapabilities
    )
    session?.requestSurfaceRefresh()
  }

  func send(
    _ event: InputEvent
  ) {
    session?.send(event)
  }

  func updateKeyboardPresentation(
    focusPresentation: FocusPresentation,
    manualKeyboardPresentationRequested: Bool
  ) {
    self.focusPresentation = focusPresentation
    self.manualKeyboardPresentationRequested = manualKeyboardPresentationRequested
  }

  private func syncSessionStyle() {
    rasterHost?.updateStyle(style.renderStyle)
    session?.requestSurfaceRefresh()
  }

  /// Whether this platform scrolls by dragging content directly.
  ///
  /// Touch platforms do; the desktop does not, and there a press-drag over a
  /// scroll view is an ordinary click-drag. The split follows the same
  /// UIKit/AppKit line every other platform-divergent behavior in this host
  /// uses, and Catalyst counts as desktop because it is driven by a pointer.
  /// A host that wants the other answer — a Mac app that is really a touch
  /// surface, say — can override it for a subtree with
  /// `.environment(\.pointerInputCapabilities, …)`.
  /// `nonisolated` because it is a compile-time platform fact, not bridge
  /// state: callers that are not on the main actor (the platform-parity test)
  /// have to be able to read it.
  nonisolated static let supportsScrollPanning: Bool = {
    #if canImport(UIKit) && !targetEnvironment(macCatalyst)
      return true
    #else
      return false
    #endif
  }()

  private static func pointerInputCapabilities(
    for cellPixelSize: PixelSize?
  ) -> PointerInputCapabilities {
    guard let cellPixelSize else {
      return PointerInputCapabilities(supportsScrollPanning: supportsScrollPanning)
    }
    return PointerInputCapabilities(
      precision: .subCell(
        source: .nativePixels,
        metrics: CellPixelMetrics(
          width: cellPixelSize.width,
          height: cellPixelSize.height,
          source: .reported
        )
      ),
      supportsHover: true,
      supportsScrollPanning: supportsScrollPanning
    )
  }

  private var allowsExpandedKeyboardPresentation: Bool {
    focusPresentation.prefersTextInput || manualKeyboardPresentationRequested
  }

  var focusPresentationForTesting: FocusPresentation {
    focusPresentation
  }

  var allowsExpandedKeyboardPresentationForTesting: Bool {
    allowsExpandedKeyboardPresentation
  }
}

@MainActor
protocol HostedSceneSessionHandling: AnyObject {
  func start() async throws -> RunLoopExitReason
  func send(_ event: InputEvent)
  func requestSurfaceRefresh()
  func stop()
}

extension HostedSceneSession: HostedSceneSessionHandling {}
