import Flutter
import PassKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var walletResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SkyPassWallet") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "com.yildizskylab.app/skypass_wallet",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "availableWallets":
        let wallets: [String] = PKAddPassesViewController.canAddPasses() ? ["apple"] : []
        result(wallets)
      case "addApplePass":
        guard let self else {
          result(FlutterError(code: "wallet_unavailable", message: nil, details: nil))
          return
        }
        self.addWalletPass(call.arguments, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func addWalletPass(_ arguments: Any?, result: @escaping FlutterResult) {
    guard walletResult == nil,
          PKAddPassesViewController.canAddPasses(),
          let bytes = arguments as? FlutterStandardTypedData,
          let pass = try? PKPass(data: bytes.data),
          let controller = PKAddPassesViewController(pass: pass),
          var presenter = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .filter({ $0.activationState == .foregroundActive })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?.rootViewController else {
      result(FlutterError(code: "wallet_unavailable", message: nil, details: nil))
      return
    }
    while let presented = presenter.presentedViewController {
      presenter = presented
    }
    guard !presenter.isBeingDismissed, presenter.viewIfLoaded?.window != nil else {
      result(FlutterError(code: "wallet_unavailable", message: nil, details: nil))
      return
    }
    walletResult = result
    controller.isModalInPresentation = true
    controller.delegate = self
    presenter.present(controller, animated: true)
  }
}

extension AppDelegate: PKAddPassesViewControllerDelegate {
  func addPassesViewControllerDidFinish(_ controller: PKAddPassesViewController) {
    controller.dismiss(animated: true) { [weak self] in
      let result = self?.walletResult
      self?.walletResult = nil
      result?(nil)
    }
  }
}
