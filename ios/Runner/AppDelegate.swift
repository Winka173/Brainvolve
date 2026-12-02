import AVFoundation
import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let backupPicker = BackupDocumentPicker()
  private let feedbackSounds = FeedbackSounds()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let backupChannel = FlutterMethodChannel(
      name: "cognivia/backup", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    backupChannel.setMethodCallHandler(backupPicker.handle)
    let audioChannel = FlutterMethodChannel(
      name: "cognivia/audio", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    audioChannel.setMethodCallHandler(feedbackSounds.handle)
    let channel = FlutterMethodChannel(
      name: "cognivia/storage",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "supportDirectory" else {
        result(FlutterMethodNotImplemented)
        return
      }
      do {
        var directory = try FileManager.default.url(
          for: .applicationSupportDirectory, in: .userDomainMask,
          appropriateFor: nil, create: true)
          .appendingPathComponent("CogniviaProgress", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        result(directory.path)
      } catch {
        result(FlutterError(code: "storage_unavailable", message: nil, details: nil))
      }
    }
  }
}

private final class FeedbackSounds {
  private let names: Set<String> = ["correct", "review", "complete"]
  private var player: AVAudioPlayer?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "play":
      guard let name = call.arguments as? String, names.contains(name),
        let url = Bundle.main.url(
          forResource: FlutterDartProject.lookupKey(forAsset: "assets/audio/\(name).wav"),
          withExtension: nil
        ) else {
        result(false)
        return
      }
      do {
        player?.stop()
        try AVAudioSession.sharedInstance().setCategory(.ambient)
        let next = try AVAudioPlayer(contentsOf: url)
        next.volume = 0.8
        player = next
        result(next.play())
      } catch {
        result(false)
      }
    case "stop":
      player?.stop()
      player = nil
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

private final class BackupDocumentPicker: NSObject, UIDocumentPickerDelegate {
  private static let maxBytes = 4 * 1024 * 1024
  private static let exportNames: Set<String> = [
    "cognivia-progress.json", "cognivia-history.json", "cognivia-history.csv"
  ]
  private var reply: FlutterResult?
  private var exportDirectory: URL?
  private var readLimit = 0

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "pick" || call.method == "save" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard reply == nil, let presenter = UIApplication.shared.connectedScenes
      .compactMap({ $0 as? UIWindowScene })
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)?.rootViewController else {
      result(FlutterError(code: "file_unavailable", message: nil, details: nil))
      return
    }

    let args = call.arguments as? [String: Any]
    let picker: UIDocumentPickerViewController
    if call.method == "save" {
      guard let bytes = (args?["bytes"] as? FlutterStandardTypedData)?.data,
        bytes.count <= Self.maxBytes else {
        result(FlutterError(code: "too_large", message: nil, details: nil))
        return
      }
      guard let filename = args?["filename"] as? String,
        Self.exportNames.contains(filename) else {
        result(FlutterError(code: "file_unavailable", message: nil, details: nil))
        return
      }
      let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
        UUID().uuidString, isDirectory: true)
      let file = directory.appendingPathComponent(filename)
      do {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try bytes.write(to: file, options: .atomic)
        exportDirectory = directory
      } catch {
        try? FileManager.default.removeItem(at: directory)
        result(FlutterError(code: "file_unavailable", message: nil, details: nil))
        return
      }
      if #available(iOS 14.0, *) {
        picker = UIDocumentPickerViewController(forExporting: [file], asCopy: true)
      } else {
        picker = UIDocumentPickerViewController(url: file, in: .exportToService)
      }
    } else {
      guard let limit = args?["limit"] as? Int, (1...Self.maxBytes).contains(limit) else {
        result(FlutterError(code: "file_unavailable", message: nil, details: nil))
        return
      }
      readLimit = limit
      if #available(iOS 14.0, *) {
        picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json], asCopy: false)
      } else {
        picker = UIDocumentPickerViewController(documentTypes: ["public.json"], in: .open)
      }
    }
    reply = result
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(exportDirectory == nil ? nil : false)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    if exportDirectory != nil {
      finish(true)
      return
    }
    guard let file = urls.first else {
      finish(nil)
      return
    }
    let limit = readLimit
    DispatchQueue.global(qos: .userInitiated).async {
      let access = file.startAccessingSecurityScopedResource()
      defer { if access { file.stopAccessingSecurityScopedResource() } }
      var coordinationError: NSError?
      var outcome: Any = FlutterError(code: "file_unavailable", message: nil, details: nil)
      NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: &coordinationError) { url in
        do {
          let handle = try FileHandle(forReadingFrom: url)
          defer { try? handle.close() }
          var data = Data()
          while let chunk = try handle.read(upToCount: min(limit - data.count + 1, 8192)),
            !chunk.isEmpty {
            data.append(chunk)
            if data.count > limit {
              outcome = FlutterError(code: "too_large", message: nil, details: nil)
              return
            }
          }
          outcome = FlutterStandardTypedData(bytes: data)
        } catch {
          outcome = FlutterError(code: "file_unavailable", message: nil, details: nil)
        }
      }
      let answer = coordinationError == nil ? outcome :
        FlutterError(code: "file_unavailable", message: nil, details: nil)
      DispatchQueue.main.async { self.finish(answer) }
    }
  }

  private func finish(_ value: Any?) {
    if let directory = exportDirectory {
      try? FileManager.default.removeItem(at: directory)
      exportDirectory = nil
    }
    let result = reply
    reply = nil
    result?(value)
  }
}
