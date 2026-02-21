import Foundation

/// Minimal W3C trace context helper for HTTP requests.
enum HTTPTraceContext {
  static func makeTraceparent(sampled: Bool = true) -> String {
    let traceId = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    let spanId = String(
      UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased().prefix(16)
    )
    let flags = sampled ? "01" : "00"
    return "00-\(traceId)-\(spanId)-\(flags)"
  }
}
