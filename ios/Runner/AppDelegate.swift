import AVFoundation
import Flutter
import UIKit
import VisionKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voiceMonitor: VoiceMonitor?
  private var sheetScanner: SheetScanner?
  private var audioFileMaker: AudioFileMaker?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VoiceMonitor") {
      voiceMonitor = VoiceMonitor(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SheetScanner") {
      sheetScanner = SheetScanner(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AudioFileMaker") {
      audioFileMaker = AudioFileMaker(messenger: registrar.messenger())
    }
  }
}

/// Lets singers hear themselves in wired headphones, see
/// lib/core/audio/voice_monitor.dart. It has its own engine, straight from the
/// microphone to the output: through Dart it would be far too late. The audio
/// session belongs to the recorder, which is running already. Everything
/// happens on the main thread.
final class VoiceMonitor {
  private let channel: FlutterMethodChannel
  private var engine: AVAudioEngine?
  private var amplifier: AVAudioUnitEQ?
  private var gain: Float = 0
  private var usualBuffer: TimeInterval?
  private var observers: [NSObjectProtocol] = []

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "app.tvelope.songsetcentral/voice_monitor", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "headphones":
        result(self.headphones)
      case "start":
        self.gain = (call.arguments as? NSNumber)?.floatValue ?? 0
        result(self.start())
      case "gain":
        self.gain = (call.arguments as? NSNumber)?.floatValue ?? 0
        self.amplifier?.globalGain = self.gain
        result(nil)
      case "stop":
        self.stop()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    let center = NotificationCenter.default
    observers.append(center.addObserver(
      forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main
    ) { [weak self] _ in
      guard let self = self else { return }
      // Without the cable it would come out of the loudspeaker and howl.
      if self.headphones != "wired" { self.stop() }
      self.channel.invokeMethod("headphones", arguments: self.headphones)
    })
    observers.append(center.addObserver(
      forName: .AVAudioEngineConfigurationChange, object: nil, queue: .main
    ) { [weak self] note in
      guard let self = self, let engine = self.engine,
        note.object as? AVAudioEngine === engine
      else { return }
      // The system has stopped it, for instance for another sample rate.
      _ = self.start()
    })
  }

  deinit {
    observers.forEach { NotificationCenter.default.removeObserver($0) }
  }

  private var headphones: String {
    let outputs = AVAudioSession.sharedInstance().currentRoute.outputs.map { $0.portType }
    if outputs.contains(where: { [.bluetoothA2DP, .bluetoothHFP, .bluetoothLE].contains($0) }) {
      return "wireless"
    }
    return outputs.contains(where: { [.headphones, .usbAudio].contains($0) }) ? "wired" : "none"
  }

  private func start() -> Bool {
    stop()
    guard headphones == "wired" else { return false }
    let session = AVAudioSession.sharedInstance()
    usualBuffer = session.preferredIOBufferDuration
    // As short as the device can: this is what the singer hears as delay.
    try? session.setPreferredIOBufferDuration(0.005)

    let engine = AVAudioEngine()
    let format = engine.inputNode.outputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0 else {
      stop()
      return false
    }
    let amplifier = AVAudioUnitEQ(numberOfBands: 1)
    amplifier.bands[0].bypass = true
    amplifier.globalGain = gain
    // However loud it is made, it must not clip or hurt.
    let limiter = AVAudioUnitEffect(audioComponentDescription: AudioComponentDescription(
      componentType: kAudioUnitType_Effect,
      componentSubType: kAudioUnitSubType_PeakLimiter,
      componentManufacturer: kAudioUnitManufacturer_Apple,
      componentFlags: 0, componentFlagsMask: 0))
    engine.attach(amplifier)
    engine.attach(limiter)
    engine.connect(engine.inputNode, to: amplifier, format: format)
    engine.connect(amplifier, to: limiter, format: format)
    engine.connect(limiter, to: engine.mainMixerNode, format: format)
    engine.prepare()
    do {
      try engine.start()
    } catch {
      stop()
      return false
    }
    self.engine = engine
    self.amplifier = amplifier
    return true
  }

  private func stop() {
    engine?.stop()
    engine = nil
    amplifier = nil
    if let usual = usualBuffer {
      try? AVAudioSession.sharedInstance().setPreferredIOBufferDuration(usual)
      usualBuffer = nil
    }
  }
}

/// The document camera of the system: finds the sheet, straightens it and takes
/// one page after the other, see lib/core/media/sheet_scanner.dart. It gives
/// the pages as files, so that many of them do not fill the memory.
final class SheetScanner: NSObject, VNDocumentCameraViewControllerDelegate {
  private let channel: FlutterMethodChannel
  private var answer: FlutterResult?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "app.tvelope.songsetcentral/scanner", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "available":
        result(VNDocumentCameraViewController.isSupported)
      case "scan":
        self.scan(result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func scan(_ result: @escaping FlutterResult) {
    guard answer == nil, VNDocumentCameraViewController.isSupported,
      var top = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .flatMap({ $0.windows })
        .first(where: { $0.isKeyWindow })?.rootViewController
    else {
      return result(
        FlutterError(code: "unavailable", message: nil, details: nil))
    }
    while let next = top.presentedViewController { top = next }
    answer = result
    let camera = VNDocumentCameraViewController()
    camera.delegate = self
    top.present(camera, animated: true)
  }

  private func finish(_ camera: UIViewController, _ value: Any?) {
    camera.dismiss(animated: true)
    answer?(value)
    answer = nil
  }

  func documentCameraViewController(
    _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
  ) {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(
      "scans", isDirectory: true)
    // What an earlier scan left was read long ago.
    try? FileManager.default.removeItem(at: folder)
    controller.dismiss(animated: true)
    DispatchQueue.global(qos: .userInitiated).async {
      var paths: [String] = []
      do {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for i in 0..<scan.pageCount {
          try autoreleasepool {
            guard let data = scan.imageOfPage(at: i).jpegData(compressionQuality: 0.9) else {
              throw CocoaError(.fileWriteUnknown)
            }
            let file = folder.appendingPathComponent("\(UUID().uuidString).jpg")
            try data.write(to: file)
            paths.append(file.path)
          }
        }
        DispatchQueue.main.async {
          self.answer?(paths)
          self.answer = nil
        }
      } catch {
        DispatchQueue.main.async {
          self.answer?(FlutterError(code: "write", message: nil, details: nil))
          self.answer = nil
        }
      }
    }
  }

  func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
    finish(controller, [String]())
  }

  func documentCameraViewController(
    _ controller: VNDocumentCameraViewController, didFailWithError error: Error
  ) {
    finish(controller, FlutterError(code: "camera", message: nil, details: nil))
  }
}

/// Makes a small M4A of a WAV, see lib/core/audio/audio_file.dart. The encoder
/// is the one of the system and works with files, on a thread of its own.
final class AudioFileMaker {
  private let channel: FlutterMethodChannel

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "app.tvelope.songsetcentral/audio_file", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "m4a", let wav = call.arguments as? FlutterStandardTypedData else {
        return result(FlutterMethodNotImplemented)
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let answer: Any
        do {
          answer = FlutterStandardTypedData(bytes: try AudioFileMaker.m4a(wav.data))
        } catch {
          answer = FlutterError(
            code: "encode", message: "\((error as NSError).code)", details: nil)
        }
        DispatchQueue.main.async { result(answer) }
      }
    }
  }

  private static func m4a(_ wav: Data) throws -> Data {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let source = folder.appendingPathComponent("in.wav")
    try wav.write(to: source)
    do {
      return try encode(source, to: folder.appendingPathComponent("a.m4a"), bitRate: 48000)
    } catch {
      // Not every encoder takes every rate: then the one it prefers.
      return try encode(source, to: folder.appendingPathComponent("b.m4a"), bitRate: nil)
    }
  }

  private static func encode(_ source: URL, to target: URL, bitRate: Int?) throws -> Data {
    // The file is complete only when it is closed, at the end of the pool.
    try autoreleasepool {
      let input = try AVAudioFile(forReading: source)
      var settings: [String: Any] = [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: input.fileFormat.sampleRate,
        AVNumberOfChannelsKey: input.fileFormat.channelCount,
      ]
      if let rate = bitRate { settings[AVEncoderBitRateKey] = rate }
      let output = try AVAudioFile(forWriting: target, settings: settings)
      guard
        let buffer = AVAudioPCMBuffer(
          pcmFormat: input.processingFormat, frameCapacity: 32768)
      else { throw CocoaError(.fileWriteUnknown) }
      while input.framePosition < input.length {
        try input.read(into: buffer)
        if buffer.frameLength == 0 { break }
        try output.write(from: buffer)
      }
    }
    return try Data(contentsOf: target)
  }
}
