import SwiftUI

/// Eight-petal monochrome rendering of Anthropic's Claude mark.
/// Each "petal" is a thin capsule radiating from the centre at 45° intervals.
/// Used as the brand-indicator inside the notch pill across all states.
struct ClaudeLogo: View {
    var color: Color = .white

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let petalLength = size * 0.46
            let petalWidth = size * 0.14

            ZStack {
                ForEach(0..<8, id: \.self) { i in
                    Capsule(style: .continuous)
                        .fill(color)
                        .frame(width: petalWidth, height: petalLength)
                        .offset(y: -petalLength / 2)
                        .rotationEffect(.degrees(Double(i) * 45))
                }
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }
}

/// Slowly rotating logo — used while Claude is working.
struct SpinningClaudeLogo: View {
    var color: Color = .white
    @State private var angle: Double = 0

    var body: some View {
        ClaudeLogo(color: color)
            .rotationEffect(.degrees(angle))
            .onAppear {
                withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                    angle = 360
                }
            }
    }
}

/// Gentle scale pulse — used for needs-attention. Tint usually `.orange`.
struct PulsingClaudeLogo: View {
    var color: Color = .orange
    @State private var pulse = false

    var body: some View {
        ClaudeLogo(color: color)
            .scaleEffect(pulse ? 1.0 : 0.82)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}
