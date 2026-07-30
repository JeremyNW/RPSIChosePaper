//
//  GameView.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/29/26.
//

import SwiftUI

struct GameView: View {
    @ObservedObject var cameraManager: CameraManager
    @StateObject private var gameVM: GameViewModel
    @State private var isLandscape = false
    @State private var dangerPulse = false

    init(cameraManager: CameraManager) {
        self._cameraManager = ObservedObject(wrappedValue: cameraManager)
        self._gameVM = StateObject(wrappedValue: GameViewModel(camera: cameraManager))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if isLandscape {
                HStack(spacing: 0) {
                    CameraPreviewView(session: cameraManager.session,
                                      videoRotationAngle: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    fallingEmojiPanel
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "iphone.landscape")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)
                    Text("Rotate to landscape to play")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            UIDevice.current.beginGeneratingDeviceOrientationNotifications()
            updateOrientation()
            gameVM.startGame()
        }
        .onDisappear {
            gameVM.stopGame()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            updateOrientation()
        }
    }

    private static let laneEmojis = ["🪨", "📄", "✂️"]

    private func laneX(for lane: Int, in width: Double) -> Double {
        let columnWidth = width / 3.0
        return columnWidth * Double(lane) + columnWidth / 2.0
    }

    private var fallingEmojiPanel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)

            TimelineView(.animation) { timeline in
                let now = timeline.date
                GeometryReader { geo in
                    let height = geo.size.height
                    let width = geo.size.width
                    let hitY = gameVM.hitZonePosition * height

                    ZStack {
                        // Lane divider lines
                        let col1 = width / 3.0
                        let col2 = 2.0 * width / 3.0
                        Path { path in
                            path.move(to: CGPoint(x: col1, y: 0))
                            path.addLine(to: CGPoint(x: col1, y: height))
                        }
                        .stroke(.white.opacity(0.1), lineWidth: 1)

                        Path { path in
                            path.move(to: CGPoint(x: col2, y: 0))
                            path.addLine(to: CGPoint(x: col2, y: height))
                        }
                        .stroke(.white.opacity(0.1), lineWidth: 1)

                        // Hit zone line
                        Path { path in
                            path.move(to: CGPoint(x: 0, y: hitY))
                            path.addLine(to: CGPoint(x: width, y: hitY))
                        }
                        .stroke(
                            hitZoneColor,
                            style: StrokeStyle(lineWidth: 2, dash: [8, 6])
                        )

                        // Ghost emojis on the hit zone
                        ForEach(0..<3, id: \.self) { lane in
                            Text(Self.laneEmojis[lane])
                                .font(.system(size: 40))
                                .opacity(0.25)
                                .position(
                                    x: laneX(for: lane, in: width),
                                    y: hitY
                                )
                        }

                        // Falling emojis
                        ForEach(gameVM.items) { item in
                            let y = gameVM.yPosition(for: item, at: now)
                            Text(item.emoji)
                                .font(.system(size: 50))
                                .position(
                                    x: laneX(for: item.lane, in: width),
                                    y: y * height
                                )
                        }
                    }
                }
                .onChange(of: timeline.date) {
                    gameVM.tick(at: now)
                }
            }

            // HUD overlays
            VStack {
                HStack {
                    Text("Score: \(gameVM.score)")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Text(formattedTime)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.white)
                    Spacer()
                    Text("Misses: \(gameVM.missCount)/5")
                        .font(.headline)
                        .foregroundStyle(gameVM.missCount >= 3 ? .red : .white)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                Spacer()

                Text(gameVM.detectedGesture)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.bottom, 8)
            }

            // Game over overlay
            if gameVM.isGameOver {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.black.opacity(0.75))

                    VStack(spacing: 16) {
                        Text("Game Over")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                        Text("Score: \(gameVM.score)")
                            .font(.title)
                            .foregroundStyle(.white.opacity(0.9))
                        Text("Time: \(formattedTime)")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.7))
                        Button("Play Again") {
                            gameVM.startGame()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .overlay {
            if gameVM.missCount >= 3 && !gameVM.isGameOver {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.red, lineWidth: dangerPulse ? 4 : 1)
                    .opacity(dangerPulse ? 1.0 : 0.3)
                    .animation(
                        .easeInOut(duration: dangerPulse ? 0.4 : 0.6)
                            .repeatForever(autoreverses: true),
                        value: dangerPulse
                    )
                    .onAppear { dangerPulse = true }
                    .onDisappear { dangerPulse = false }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var formattedTime: String {
        let total = Int(gameVM.elapsedTime)
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    private var hitZoneColor: Color {
        switch gameVM.lastHitResult {
        case .hit: return .green
        case .miss: return .red
        case nil: return .white.opacity(0.5)
        }
    }

    private func updateOrientation() {
        let orientation = UIDevice.current.orientation
        isLandscape = orientation == .landscapeLeft
    }
}
