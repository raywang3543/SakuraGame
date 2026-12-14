import Cocoa
import WebKit
import FlutterMacOS
import webview_flutter_wkwebview

class MainFlutterWindow: NSWindow {
  private var gameWindow: GameWindow?

  override func awakeFromNib() {
    appearance = NSAppearance(named: .darkAqua)
    titlebarAppearsTransparent = true
    backgroundColor = NSColor(srgbRed: 7.0 / 255, green: 16.0 / 255, blue: 36.0 / 255, alpha: 1)

    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let focusChannel = FlutterMethodChannel(
      name: "sakura_game/webview_focus",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    focusChannel.setMethodCallHandler { [weak flutterViewController] call, result in
      guard call.method == "requestFocus" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let registry = flutterViewController,
        let identifier = call.arguments as? Int64,
        let view = FWFWebViewFlutterWKWebViewExternalAPI.webView(
          forIdentifier: identifier, withPluginRegistry: registry
        ),
        let window = view.window
      else {
        result(false)
        return
      }
      result(window.makeFirstResponder(view) && window.firstResponder === view)
    }

    let gameChannel = FlutterMethodChannel(
      name: "sakura_game/native_game",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    gameChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "open" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self = self, let screen = self.screen ?? NSScreen.main,
        let args = call.arguments as? [String: String],
        let url = args["url"].flatMap({ URL(string: $0) }),
        let home = args["home"].flatMap({ URL(string: $0) }),
        let shortcut = args["shortcut"], let pointerLock = args["pointerLock"]
      else {
        result(FlutterError(code: "open_failed", message: "无法打开游戏", details: nil))
        return
      }
      if self.gameWindow == nil {
        self.gameWindow = GameWindow(
          screen: screen, url: url, home: home, shortcut: shortcut, pointerLockScript: pointerLock
        ) { [weak self] in
          self?.gameWindow = nil
          self?.makeKeyAndOrderFront(nil)
        }
      }
      self.gameWindow?.makeKeyAndOrderFront(nil)
      result(nil)
    }

    super.awakeFromNib()
  }
}

private final class GameWindow: NSWindow, WKNavigationDelegate {
  private let game: WKWebView
  private let pointerLock: PointerLockController
  private let home: URL
  private let launchURL: URL
  private var onClose: (() -> Void)?
  private var previousOptions: NSApplication.PresentationOptions?

  init(screen: NSScreen, url: URL, home: URL, shortcut: String, pointerLockScript: String,
       onClose: @escaping () -> Void) {
    self.home = home
    self.launchURL = url
    self.onClose = onClose
    let configuration = WKWebViewConfiguration()
    pointerLock = PointerLockController(gameURL: url)
    pointerLock.install(in: configuration.userContentController, script: pointerLockScript)
    configuration.userContentController.addUserScript(
      WKUserScript(source: shortcut, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
    )
    game = WKWebView(frame: .zero, configuration: configuration)
    super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
    isReleasedWhenClosed = false
    backgroundColor = .black
    collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    setFrame(screen.frame, display: false)
    contentView = game
    game.navigationDelegate = self
    makeFirstResponder(game)
    game.load(URLRequest(url: url))
  }

  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }

  override func becomeKey() {
    super.becomeKey()
    if previousOptions == nil {
      previousOptions = NSApp.presentationOptions
      NSApp.presentationOptions = [.autoHideDock, .autoHideMenuBar]
    }
  }

  override func resignKey() {
    pointerLock.releaseCapture()
    if let options = previousOptions {
      NSApp.presentationOptions = options
      previousOptions = nil
    }
    super.resignKey()
  }

  override func sendEvent(_ event: NSEvent) {
    if pointerLock.handle(event) { return }
    // Let the game and the long-press return shortcut see the original Escape first.
    super.sendEvent(event)
    if event.type == .keyDown && event.keyCode == 53 {
      pointerLock.releaseCapture()
    }
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command {
      switch event.charactersIgnoringModifiers {
      case "w":
        close()
        return true
      case "r":
        pointerLock.releaseCapture()
        game.reload()
        return true
      default: break
      }
    }
    return super.performKeyEquivalent(with: event)
  }

  override func close() {
    pointerLock.uninstall(from: game.configuration.userContentController)
    game.navigationDelegate = nil
    game.stopLoading()
    super.close()
    let callback = onClose
    onClose = nil
    callback?()
  }

  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    pointerLock.releaseCapture()
  }

  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    pointerLock.releaseCapture(notifyPage: false)
  }

  private func portalPath(_ url: URL) -> String {
    url.lastPathComponent == "index.html" ? url.deletingLastPathComponent().path : url.path
  }

  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
               decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    guard action.targetFrame?.isMainFrame == true, let url = action.request.url else {
      decisionHandler(.allow)
      return
    }
    guard url.scheme == home.scheme, url.host == home.host, url.port == home.port else {
      decisionHandler(.cancel)
      return
    }
    if portalPath(url) == portalPath(home) {
      decisionHandler(.cancel)
      close()
    } else {
      decisionHandler(.allow)
    }
  }

  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
               withError error: Error) {
    showLoadError(error)
  }

  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    showLoadError(error)
  }

  private func showLoadError(_ error: Error) {
    guard (error as NSError).code != NSURLErrorCancelled, isVisible, attachedSheet == nil else {
      return
    }
    let alert = NSAlert()
    alert.messageText = "游戏加载失败"
    alert.informativeText = error.localizedDescription
    alert.addButton(withTitle: "重试")
    alert.addButton(withTitle: "返回游戏库")
    alert.beginSheetModal(for: self) { [weak self] response in
      guard let self = self else { return }
      if response == .alertFirstButtonReturn {
        self.game.load(URLRequest(url: self.launchURL))
      } else {
        self.close()
      }
    }
  }
}
