import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate, FlutterStreamHandler {

  private var eventSink: FlutterEventSink?
  private var captureObserver: NSKeyValueObservation?

  // Overlay black view (للـ App Switcher + أثناء التسجيل)
  private var privacyView: UIView?

  // Track capture state
  private var isCapturedNow: Bool = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    // لازم نجيب FlutterViewController بشكل آمن
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    // Events channel
    let events = FlutterEventChannel(
      name: "screen_guard/events",
      binaryMessenger: controller.binaryMessenger
    )
    events.setStreamHandler(self)

    // Methods channel (اختياري)
    let methods = FlutterMethodChannel(
      name: "screen_guard/methods",
      binaryMessenger: controller.binaryMessenger
    )
    methods.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "enableSecure":
        // iOS مفيش منع Screenshot رسمي، لكن نقدر نغطي عند اللزوم
        result(true)
      case "disableSecure":
        // تقدر تفك الغطاء لو حابب
        self?.hidePrivacyView()
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // مراقبة Screen Recording / Mirroring
    captureObserver = UIScreen.main.observe(\.isCaptured, options: [.initial, .new]) { [weak self] screen, _ in
      self?.handleCaptureChanged(isCaptured: screen.isCaptured)
    }

    // رصد Screenshot (ملاحظة: بيحصل بعد أخذ الصورة، iOS لا يمنعها رسميًا)
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(userDidTakeScreenshot),
      name: UIApplication.userDidTakeScreenshotNotification,
      object: nil
    )

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // ✅ حماية Snapshot بتاع App Switcher
  override func applicationWillResignActive(_ application: UIApplication) {
    super.applicationWillResignActive(application)
    showPrivacyView()
  }

  // ✅ لما يرجع للتطبيق
  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)

    // لو لسه في تسجيل شاشة، خلي الغطاء موجود
    if UIScreen.main.isCaptured || isCapturedNow {
      showPrivacyView()
    } else {
      hidePrivacyView()
    }
  }

  // MARK: - Capture Handling

  private func handleCaptureChanged(isCaptured: Bool) {
    isCapturedNow = isCaptured

    // أثناء التسجيل/الميرور: غطي Native فوق الـ window (ده أهم تعديل)
    if isCaptured {
      showPrivacyView()
    } else {
      // لو التطبيق Active شيل الغطاء، لو مش Active سيبه يحمي الـ App Switcher
      if UIApplication.shared.applicationState == .active {
        hidePrivacyView()
      }
    }

    // ابعت Event لـ Flutter
    eventSink?(["type": "capture", "captured": isCaptured])
  }

  @objc private func userDidTakeScreenshot() {
    eventSink?(["type": "screenshot"])
  }

  // MARK: - Privacy View (Native Overlay)

  private func keyWindow() -> UIWindow? {
    if #available(iOS 13.0, *) {
      return UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first { $0.isKeyWindow }
    } else {
      return UIApplication.shared.windows.first { $0.isKeyWindow }
    }
  }

  private func showPrivacyView() {
    guard privacyView == nil, let win = keyWindow() ?? window else { return }

    let v = UIView(frame: win.bounds)
    v.backgroundColor = .black
    v.isOpaque = true
    v.autoresizingMask = [.flexibleWidth, .flexibleHeight] // مهم مع الدوران/تغيير المقاس

    // خليها فوق كل شيء
    win.addSubview(v)
    privacyView = v
  }

  private func hidePrivacyView() {
    privacyView?.removeFromSuperview()
    privacyView = nil
  }

  deinit {
    captureObserver?.invalidate()
    NotificationCenter.default.removeObserver(self)
  }

  // MARK: - FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    // ابعت الحالة فورًا
    let captured = UIScreen.main.isCaptured
    isCapturedNow = captured
    events(["type": "capture", "captured": captured])

    // لو في تسجيل وقت ما Flutter بدأ يسمع → غطي فورًا
    if captured {
      showPrivacyView()
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    return nil
  }
}