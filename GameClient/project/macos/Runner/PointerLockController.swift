import Cocoa
import QuartzCore
import WebKit

/// One controller per game window. AppKit events and WebKit replies run on the main thread.
@MainActor
final class PointerLockController: NSObject, WKScriptMessageHandlerWithReply {
  private static let handler = "sakuraPointerLock"
  private let gameURL: URL
  private weak var view: WKWebView?
  private var gestureTime: TimeInterval?
  private var nextID = 0
  private var captureID: Int?
  private var previousMouseMoved = false
  private var stopFrames: (() -> Void)?
  private var pending = CGVector.zero
  private var sending = false

  init(gameURL: URL) {
    self.gameURL = gameURL.lastPathComponent == "index.html"
      ? gameURL.deletingLastPathComponent() : gameURL
    super.init()
  }

  func install(in content: WKUserContentController, script: String) {
    content.addScriptMessageHandler(self, contentWorld: .page, name: Self.handler)
    content.addUserScript(
      WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    )
    for name in [NSApplication.willResignActiveNotification, NSApplication.willTerminateNotification] {
      NotificationCenter.default.addObserver(
        self, selector: #selector(deactivate(_:)), name: name, object: NSApp
      )
    }
  }

  func uninstall(from content: WKUserContentController) {
    releaseCapture(notifyPage: false)
    NotificationCenter.default.removeObserver(self)
    content.removeScriptMessageHandler(forName: Self.handler, contentWorld: .page)
  }

  @objc private func deactivate(_ notification: Notification) {
    releaseCapture()
  }

  private func isGamePage(_ url: URL?) -> Bool {
    guard let url = url, url.scheme == gameURL.scheme, url.host == gameURL.host,
          url.port == gameURL.port else { return false }
    let path = url.standardized.path
    return path == gameURL.path || path.hasPrefix(gameURL.path + "/")
  }

  func userContentController(_ userContentController: WKUserContentController,
                             didReceive message: WKScriptMessage,
                             replyHandler: @escaping (Any?, String?) -> Void) {
    guard message.frameInfo.isMainFrame, let webView = message.webView else {
      replyHandler(false, nil)
      return
    }
    // An old page or a late reply must never release a newer capture.
    if let id = message.body as? Int {
      if captureID == id { releaseCapture(notifyPage: false) }
      replyHandler(true, nil)
      return
    }
    guard message.body as? String == "lock", captureID == nil,
          isGamePage(webView.url), isGamePage(message.frameInfo.request.url),
          let window = webView.window, window.isKeyWindow, window.isVisible, NSApp.isActive,
          let time = gestureTime, ProcessInfo.processInfo.systemUptime - time < 2,
          CGAssociateMouseAndMouseCursorPosition(0) == .success else {
      replyHandler(false, nil)
      return
    }
    gestureTime = nil
    nextID += 1
    captureID = nextID
    view = webView
    previousMouseMoved = window.acceptsMouseMovedEvents
    window.acceptsMouseMovedEvents = true
    NSCursor.hide()
    startFrames(for: window)
    replyHandler(nextID, nil)
  }

  /// Consume motion only. WebKit still handles real button presses, wheel and keyboard events.
  func handle(_ event: NSEvent) -> Bool {
    switch event.type {
    case .leftMouseDown, .rightMouseDown, .otherMouseDown:
      gestureTime = event.timestamp
    case .keyDown:
      if !event.isARepeat && event.keyCode != 53 &&
          event.modifierFlags.intersection([.command, .control, .option]).isEmpty {
        gestureTime = event.timestamp
      }
    case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
      guard captureID != nil else { return false }
      pending.dx += event.deltaX
      pending.dy += event.deltaY
      return true
    default:
      break
    }
    return false
  }

  private func startFrames(for window: NSWindow) {
    let fps = max(1, window.screen?.maximumFramesPerSecond ?? 60)
    if #available(macOS 14.0, *) {
      let link = window.displayLink(target: self, selector: #selector(flush(_:)))
      let rate = Float(fps)
      link.preferredFrameRateRange = CAFrameRateRange(
        minimum: min(60, rate), maximum: rate, preferred: rate
      )
      link.add(to: .main, forMode: .common)
      stopFrames = { link.invalidate() }
    } else {
      let timer = Timer(timeInterval: 1 / Double(fps), target: self,
                        selector: #selector(flush(_:)), userInfo: nil, repeats: true)
      RunLoop.main.add(timer, forMode: .common)
      stopFrames = { timer.invalidate() }
    }
  }

  @objc private func flush(_ sender: Any) {
    guard let id = captureID, !sending else { return }
    // Keep subpixel motion and any new input while a previous delivery is in flight.
    let dx = Int(pending.dx), dy = Int(pending.dy)
    guard dx != 0 || dy != 0 else { return }
    guard let view = view, view.window?.isKeyWindow == true, isGamePage(view.url) else {
      releaseCapture()
      return
    }
    pending.dx -= CGFloat(dx)
    pending.dy -= CGFloat(dy)
    sending = true
    let buttons = NSEvent.pressedMouseButtons
    let script = "window.__sakuraPointerLock.move(\(id),\(dx),\(dy),\(buttons))"
    view.evaluateJavaScript(script) { [weak self] result, error in
      guard let self = self, self.captureID == id else { return }
      self.sending = false
      if error != nil || result as? Bool != true { self.releaseCapture() }
    }
  }

  func releaseCapture(notifyPage: Bool = true) {
    gestureTime = nil
    guard let id = captureID else { return }
    captureID = nil
    stopFrames?()
    stopFrames = nil
    pending = .zero
    sending = false
    CGAssociateMouseAndMouseCursorPosition(1)
    NSCursor.unhide()
    view?.window?.acceptsMouseMovedEvents = previousMouseMoved
    if notifyPage {
      view?.evaluateJavaScript("window.__sakuraPointerLock?.release(\(id))", completionHandler: nil)
    }
    view = nil
  }
}
