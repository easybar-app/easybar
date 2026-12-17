import AppKit
import EasyBarKit

/// Hosts the customizable top-edge EasyBar panel.
@MainActor
final class BarWindowController: NSObject, EasyBarSurfaceController {
  /// Shared services used to create menus and report frontend lifecycle events.
  private let context: EasyBarSurfaceContext

  /// Panel created on the first presentation with an available display.
  private var panel: BarPanel?

  /// Requested visibility survives display disconnection until the runtime hides or stops the bar.
  private enum State {
    case hidden, presented, stopped
  }

  /// Current lifecycle state requested by EasyBarKit.
  private var state = State.hidden

  /// Listens for display changes even when no screen is connected at launch.
  init(context: EasyBarSurfaceContext) {
    self.context = context
    super.init()

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(screenParametersChanged(_:)),
      name: NSApplication.didChangeScreenParametersNotification,
      object: nil
    )
  }

  /// Repositions the bar when displays are added, removed, or resized.
  @objc private func screenParametersChanged(_ notification: Notification) {
    reloadLayout()
  }

  /// Presents the bar without activating it, deferring creation until a display is available.
  func present() {
    guard state != .stopped else { return }

    state = .presented
    reloadLayout()
  }

  /// Applies the latest configuration only while the runtime wants a visible bar.
  func reloadLayout() {
    guard state == .presented else { return }
    guard let screen = panel?.screen ?? NSScreen.main ?? NSScreen.screens.first else {
      panel?.orderOut(nil)
      context.logger.warn("bar presentation deferred until a display is available")
      return
    }

    let style = context.presentationModel.barStyle
    let frame = BarFrameLayout.frame(
      in: screen.frame,
      visibleFrame: screen.visibleFrame,
      extendBehindNotch: style.extendBehindNotch,
      height: style.height
    )

    if let panel {
      panel.apply(frame: frame)
    } else {
      panel = makePanel(frame: frame)
    }

    if panel?.isVisible == false {
      panel?.orderFrontRegardless()
    }
  }

  /// Connects the panel to the shared menu and presentation model.
  private func makePanel(frame: NSRect) -> BarPanel {
    context.logger.debug("bar window initial", .field("target_frame", NSStringFromRect(frame)))

    let panel = BarPanel(frame: frame, presentationModel: context.presentationModel)
    panel.contextMenuProvider = { [context] showDeveloperSection in
      context.makeBarContextMenu(showDeveloperSection: showDeveloperSection)
    }
    return panel
  }

  /// Hides the panel without discarding its widget views.
  func hide() {
    guard state != .stopped else { return }

    state = .hidden
    panel?.orderOut(nil)
  }

  /// Prevents pending runtime callbacks from reopening the panel during shutdown.
  func stop() {
    state = .stopped
    NotificationCenter.default.removeObserver(self)
    panel?.close()
    panel = nil
  }
}
