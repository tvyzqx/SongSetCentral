import AVFoundation
import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var audioFileMaker: AudioFileMaker?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    audioFileMaker = AudioFileMaker(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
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
