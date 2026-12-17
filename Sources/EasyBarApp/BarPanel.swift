import AppKit
import EasyBarKit

/// Borderless non-activating panel used for the customizable EasyBar window.
final class BarPanel: NSPanel {
  /// Produces the context menu for a right-click, optionally including developer actions.
  var contextMenuProvider: ((Bool) -> NSMenu)?

  /// Configures the panel and installs the SwiftUI root for this surface.
  init(frame: NSRect, presentationModel: EasyBarPresentationModel) {
    super.init(
      contentRect: frame,
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )

    level = .statusBar
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    hidesOnDeactivate = false
    isFloatingPanel = true
    becomesKeyOnlyIfNeeded = false
    isMovable = false
    isMovableByWindowBackground = false
    collectionBehavior = [
      .canJoinAllSpaces,
      .stationary,
      .fullScreenAuxiliary,
      .ignoresCycle,
    ]

    let hostingView = BarHostingView(
      rootView: BarContentView(presentationModel: presentationModel)
    )
    hostingView.frame = NSRect(origin: .zero, size: frame.size)
    hostingView.autoresizingMask = [.width, .height]
    contentView = hostingView

    apply(frame: frame)
  }

  /// The panel is always assembled programmatically.
  @available(*, unavailable)
  required init?(coder: NSCoder) {
    nil
  }

  /// Updates the fixed size and position together after display or style changes.
  func apply(frame: NSRect) {
    minSize = frame.size
    maxSize = frame.size
    setFrame(frame, display: isVisible)
  }

  /// Keeps the bar from becoming the active key window.
  override var canBecomeKey: Bool {
    false
  }

  /// Prevents the bar from becoming the application's main window.
  override var canBecomeMain: Bool {
    false
  }

  /// Preserves the explicitly calculated full-width frame instead of applying AppKit constraints.
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }

  /// Opens the shared bar context menu and exposes developer items while Shift is held.
  override func rightMouseUp(with event: NSEvent) {
    let showDeveloperSection = event.modifierFlags.contains(.shift)

    guard let menu = contextMenuProvider?(showDeveloperSection), let targetView = contentView else {
      super.rightMouseUp(with: event)
      return
    }

    NSMenu.popUpContextMenu(menu, with: event, for: targetView)
  }
}
