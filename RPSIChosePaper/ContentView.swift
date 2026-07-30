//
//  ContentView.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/24/26.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var cameraManager: CameraManager
    @Binding var showGame: Bool
    @StateObject private var viewModel: ScanViewModel

    init(cameraManager: CameraManager, showGame: Binding<Bool>) {
        self.cameraManager = cameraManager
        _showGame = showGame
        let recognizer = try! RecognitionService()
        _viewModel = StateObject(wrappedValue: ScanViewModel(camera: cameraManager, recognizer: recognizer))
    }

    private var gestureColor: Color {
        switch viewModel.detectedGesture {
        case "Rock": return .orange
        case "Paper": return .cyan
        case "Scissors": return .pink
        default: return .gray
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Detection label
                VStack(spacing: 6) {
                    Text("DETECTED")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .tracking(2)

                    Text(cameraManager.isPermissionGranted ? viewModel.detectedGesture : "Nothing")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(cameraManager.isPermissionGranted ? gestureColor : .gray)
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.3), value: viewModel.detectedGesture)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 100)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .strokeBorder(
                                    (cameraManager.isPermissionGranted ? gestureColor : .gray).opacity(0.4),
                                    lineWidth: 1.5
                                )
                        )
                )
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Gesture checklist
                HStack(spacing: 20) {
                    ForEach(["Rock", "Paper", "Scissors"], id: \.self) { gesture in
                        let seen = viewModel.seenGestures.contains(gesture)
                        let isHolding = viewModel.holdingGesture == gesture
                        HStack(spacing: 6) {
                            ZStack {
                                if isHolding {
                                    Circle()
                                        .trim(from: 0, to: viewModel.holdProgress)
                                        .stroke(.green, lineWidth: 2.5)
                                        .rotationEffect(.degrees(-90))
                                        .frame(width: 24, height: 24)
                                }
                                Image(systemName: seen ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(seen ? .green : isHolding ? .green.opacity(0.5) : .secondary)
                                    .font(.title3)
                                    .contentTransition(.symbolEffect(.replace))
                            }
                            Text(gesture)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(seen ? .white : isHolding ? .green : .secondary)
                        }
                        .animation(.snappy(duration: 0.3), value: seen)
                        .animation(.linear(duration: 0.1), value: viewModel.holdProgress)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(.ultraThinMaterial)
                )
                .padding(.horizontal, 20)
                .padding(.top, 10)

                // Camera feed
                CameraView(cameraManager: cameraManager)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                    )
                    .shadow(color: gestureColor.opacity(0.3), radius: 20)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                Spacer()

                // Buttons
                HStack(spacing: 12) {
                    // Start / Stop button
                    Button {
                        if cameraManager.isPermissionGranted {
                            cameraManager.isPermissionGranted.toggle()
                        } else {
                            cameraManager.checkPermissions()
                        }
                    } label: {
                        Label(
                            cameraManager.isPermissionGranted ? "Stop Stream" : "Start Stream",
                            systemImage: cameraManager.isPermissionGranted ? "stop.fill" : "play.fill"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            Capsule()
                                .fill(
                                    cameraManager.isPermissionGranted
                                        ? Color.red.gradient
                                        : Color.green.gradient
                                )
                        )
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }

                    if viewModel.allGesturesSeen {
                        Button {
                            showGame = true
                        } label: {
                            Label("Play RRR", systemImage: "gamecontroller.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(
                                    Capsule()
                                        .fill(Color.purple.gradient)
                                )
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .animation(.snappy(duration: 0.4), value: viewModel.allGesturesSeen)
                .padding(.horizontal, 40)
                .padding(.bottom, 30)
            }
            .padding(.top, 16)
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView(cameraManager: CameraManager(), showGame: .constant(false))
}

struct CameraView: View {
    @ObservedObject var cameraManager: CameraManager

    var body: some View {
        ZStack {
            if cameraManager.isPermissionGranted {
                CameraPreviewView(session: cameraManager.session)
            } else {
                ContentUnavailableView("Camera Access Needed",
                                       systemImage: "camera.badge.ellipsis",
                                       description: Text("Please enable camera access in your device settings to use this feature"))
            }
        }
    }
}
