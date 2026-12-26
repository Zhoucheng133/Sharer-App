import Cocoa
import FlutterMacOS
import window_manager

class MainFlutterWindow: NSWindow {
  @IBAction func showSharerAbout(_ sender: Any?) {
    guard let controller = contentViewController as? FlutterViewController else { return }
    if isMiniaturized { deminiaturize(sender) }
    makeKeyAndOrderFront(sender)
    FlutterMethodChannel(name: "sharer/menu", binaryMessenger: controller.engine.binaryMessenger)
      .invokeMethod("showAbout", arguments: nil)
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.backgroundColor = NSColor.clear
    flutterViewController.backgroundColor = NSColor.clear
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    hiddenWindowAtLaunch()
  }
}
