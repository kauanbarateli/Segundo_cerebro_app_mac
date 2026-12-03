/// Degraus de ampliação da página, parecidos com os do Safari.
public enum PageZoom {
    public static let actualSize = 1.0
    public static let steps: [Double] = [0.5, 0.67, 0.75, 0.85, 1.0, 1.15, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
    private static let tolerance = 0.001

    public static func larger(than current: Double) -> Double {
        steps.first { $0 > current + tolerance } ?? steps[steps.count - 1]
    }

    public static func smaller(than current: Double) -> Double {
        steps.last { $0 < current - tolerance } ?? steps[0]
    }

    public static func clamped(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else { return actualSize }
        return min(max(value, steps[0]), steps[steps.count - 1])
    }
}
