import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voiceMonitor: VoiceMonitor?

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
