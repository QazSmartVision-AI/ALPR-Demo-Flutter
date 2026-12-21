import ALPRSDK
import Flutter
import UIKit

/// Flutter bridge for the ALPR SDK. Calls: `create` (returns a handle), `recognize` (an encoded photo),
/// `recognizeFrame` (a raw camera frame) and `close`. Recognition runs on one serial queue; results go
/// back to the main thread.
public class QsvalprPlugin: NSObject, FlutterPlugin {
  private var engines: [Int: ALPR] = [:]
  private var nextHandle = 1
  private let queue = DispatchQueue(label: "qsvalpr.engine", qos: .userInitiated)

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "qsvalpr", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(QsvalprPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "create":
      background(result) {
        let license = args["license"] as? String ?? ""
        let threads = Self.int(args["threads"]) ?? 4
        let alpr = try ALPR(threads: threads, license: license)
        let handle = self.nextHandle
        self.nextHandle += 1
        self.engines[handle] = alpr
        return handle
      }
    case "recognize":
      background(result) { try self.recognizePhoto(args) }
    case "recognizeFrame":
      background(result) { try self.recognizeFrame(args) }
    case "close":
      background(result) {
        if let handle = Self.int(args["handle"]) {
          self.engines[handle] = nil
        }
        return nil
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func engine(_ args: [String: Any]) throws -> ALPR {
    guard let handle = Self.int(args["handle"]), let alpr = engines[handle] else {
      throw ALPRError.recognitionFailed("The engine was closed.")
    }
    return alpr
  }

  private func recognizePhoto(_ args: [String: Any]) throws -> [String: Any] {
    let alpr = try engine(args)
    guard let data = (args["image"] as? FlutterStandardTypedData)?.data, let photo = UIImage(data: data) else {
      throw ALPRError.invalidImage
    }
    let found = try alpr.recognize(photo, options: Self.options(args), thresholds: Self.thresholds(args),
                                   region: Self.region(args))
    return Self.resultMap(found)
  }

  /// A camera frame. iOS delivers BGRA frames, already upright for the locked capture orientation.
  private func recognizeFrame(_ args: [String: Any]) throws -> [String: Any] {
    let alpr = try engine(args)
    guard (args["format"] as? String) == "bgra8888",
          let width = Self.int(args["width"]), let height = Self.int(args["height"]),
          let planes = args["planes"] as? [[String: Any]], let plane = planes.first,
          let bytes = (plane["bytes"] as? FlutterStandardTypedData)?.data,
          let bytesPerRow = Self.int(plane["bytesPerRow"]),
          width > 0, height > 0, bytesPerRow >= width * 4, bytes.count >= bytesPerRow * height else {
      throw ALPRError.invalidImage
    }
    guard let provider = CGDataProvider(data: bytes as CFData),
          let frame = CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else {
      throw ALPRError.invalidImage
    }
    let found = try alpr.recognize(frame, options: Self.options(args), thresholds: Self.thresholds(args),
                                   region: Self.region(args))
    return Self.resultMap(found)
  }

  private static func options(_ args: [String: Any]) -> AlprOptions {
    AlprOptions(
      color: args["color"] as? Bool ?? false,
      makeModel: args["makeModel"] as? Bool ?? false,
      bodyStyle: args["bodyStyle"] as? Bool ?? false,
      country: args["country"] as? Bool ?? false,
      plateScope: (args["plateScope"] as? String) == "inVehicle" ? .inVehicle : .any)
  }

  private static func thresholds(_ args: [String: Any]) -> AlprThresholds {
    AlprThresholds(
      score: Float(double(args["score"]) ?? 0.5),
      iou: Float(double(args["iou"]) ?? 0.5),
      minRecognitionScore: double(args["minRecognitionScore"]) ?? 0.1)
  }

  private static func region(_ args: [String: Any]) -> AlprRegion? {
    guard let r = args["region"] as? [String: Any] else { return nil }
    return AlprRegion(
      left: Float(double(r["left"]) ?? 0), top: Float(double(r["top"]) ?? 0),
      right: Float(double(r["right"]) ?? 1), bottom: Float(double(r["bottom"]) ?? 1))
  }

  private static func resultMap(_ found: AlprResult) -> [String: Any] {
    [
      "width": found.width,
      "height": found.height,
      "processingMs": found.processingMs,
      "vehicles": found.vehicles.map { v -> [String: Any] in
        [
          "bounds": box(v.bbox),
          "score": Double(v.score),
          "color": label(v.color),
          "makeModel": label(v.makeModel),
          "bodyStyle": label(v.bodyStyle),
        ]
      },
      "plates": found.plates.map { p -> [String: Any] in
        [
          "bounds": box(p.bbox),
          "score": Double(p.score),
          "text": p.text,
          "recognitionScore": p.recognitionScore,
          "needsReview": p.needsReview,
          "country": p.country ?? NSNull(),
          "region": p.region ?? NSNull(),
          "meanCharScore": optionalDouble(p.meanCharScore),
          "minCharScore": optionalDouble(p.minCharScore),
          "originScore": optionalDouble(p.origin?.score),
        ]
      },
    ]
  }

  /// Runs `work` on the serial queue and returns its value, or the error, on the main thread.
  private func background(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Any?) {
    queue.async {
      do {
        let value = try work()
        DispatchQueue.main.async { result(value ?? NSNull()) }
      } catch let error as ALPRError {
        let (code, message) = Self.describe(error)
        DispatchQueue.main.async { result(FlutterError(code: code, message: message, details: nil)) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "engine", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private static func describe(_ error: ALPRError) -> (String, String) {
    switch error {
    case .license(let message): return ("license", message)
    case .invalidThreshold(let message), .invalidRegion(let message): return ("invalid_argument", message)
    case .invalidImage: return ("invalid_argument", "The image could not be read.")
    case .engineUnavailable(let message), .recognitionFailed(let message): return ("engine", message)
    }
  }

  private static func box(_ b: Box) -> [String: Any] {
    ["left": b.left, "top": b.top, "right": b.right, "bottom": b.bottom]
  }

  private static func label(_ c: Classification?) -> Any {
    guard let c else { return NSNull() }
    return [
      "label": c.label,
      "score": Double(c.score),
      "make": c.make ?? NSNull(),
      "model": c.model ?? NSNull(),
    ] as [String: Any]
  }

  private static func optionalDouble(_ value: Float?) -> Any {
    guard let value else { return NSNull() }
    return Double(value)
  }

  private static func int(_ value: Any?) -> Int? {
    (value as? NSNumber)?.intValue
  }

  private static func double(_ value: Any?) -> Double? {
    (value as? NSNumber)?.doubleValue
  }
}
