import AVFoundation
import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var keychainChannel: FlutterMethodChannel?
  private let keychainQueue = DispatchQueue(label: "com.crispstrobe.crisperplayer.keychain")
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(name: "com.crispstrobe.crisperplayer/local-keychain",
                                       binaryMessenger: flutterViewController.engine.binaryMessenger)
    keychainChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard ["read", "write", "delete"].contains(call.method) else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
            let path = arguments["keychain"] as? String,
            let key = arguments["key"] as? String,
            call.method != "write" || arguments["value"] is String else {
        result(FlutterError(code: "invalid_keychain_request", message: "Invalid keychain request", details: nil))
        return
      }
      self?.keychainQueue.async {
        do {
          let store = try NamedKeychainStore(path: path)
          var value: String?
          switch call.method {
          case "read": value = try store.read(key)
          case "write": try store.write(key, value: arguments["value"] as! String)
          default: try store.delete(key)
          }
          DispatchQueue.main.async { result(value) }
        } catch {
          let failure = error as NSError
          DispatchQueue.main.async {
            result(FlutterError(code: "named_keychain_\(failure.code)",
                                message: "Selected keychain: \(failure.localizedDescription)", details: nil))
          }
        }
      }
    }

    SpeechBridge.shared.install(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

/// Read-aloud through the system's AVSpeechSynthesizer (CP-10). `speak`
/// answers true when the utterance finished and false when it was stopped
/// or replaced, so the app can step sentence by sentence.
final class SpeechBridge: NSObject, AVSpeechSynthesizerDelegate {
  static let shared = SpeechBridge()
  private let synthesizer = AVSpeechSynthesizer()
  private var pending: FlutterResult?
  private var channel: FlutterMethodChannel?

  func install(messenger: FlutterBinaryMessenger) {
    synthesizer.delegate = self
    let channel = FlutterMethodChannel(name: "com.crispstrobe.crisperplayer/speech",
                                       binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(nil); return }
      switch call.method {
      case "voices":
        result(AVSpeechSynthesisVoice.speechVoices().map {
          ["id": $0.identifier, "name": $0.name, "language": $0.language]
        })
      case "speak":
        guard let arguments = call.arguments as? [String: Any],
              let text = arguments["text"] as? String, !text.isEmpty else {
          result(FlutterError(code: "invalid_speech", message: "Nothing to read", details: nil))
          return
        }
        self.finish(false)
        if self.synthesizer.isSpeaking { self.synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: text)
        if let id = arguments["voice"] as? String,
           let voice = AVSpeechSynthesisVoice(identifier: id) {
          utterance.voice = voice
        }
        let rate = Float((arguments["rate"] as? Double) ?? 1.0)
        utterance.rate = min(max(AVSpeechUtteranceDefaultSpeechRate * rate,
                                 AVSpeechUtteranceMinimumSpeechRate),
                             AVSpeechUtteranceMaximumSpeechRate)
        self.pending = result
        self.synthesizer.speak(utterance)
      case "stop":
        self.synthesizer.stopSpeaking(at: .immediate)
        self.finish(false)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func finish(_ completed: Bool) {
    let result = pending
    pending = nil
    result?(completed)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    DispatchQueue.main.async { self.finish(true) }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    DispatchQueue.main.async { self.finish(false) }
  }
}
