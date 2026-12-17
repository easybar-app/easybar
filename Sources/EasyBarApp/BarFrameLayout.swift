import AppKit

/// Computes the custom bar frame independently from AppKit window creation.
enum BarFrameLayout {
  /// Returns a full-screen-width rectangle anchored to the configured top edge.
  static func frame(
    in screenFrame: NSRect,
    visibleFrame: NSRect,
    extendBehindNotch: Bool,
    height: CGFloat
  ) -> NSRect {
    let topEdge = extendBehindNotch ? screenFrame.maxY : visibleFrame.maxY

    return NSRect(
      x: screenFrame.minX,
      y: topEdge - height,
      width: screenFrame.width,
      height: height
    )
  }
}
