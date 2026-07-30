//
//  ScanViewModel.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/27/26.
//

import Foundation
import Combine

@MainActor
final class ScanViewModel: ObservableObject {
    @Published var detectedGesture: String = "Nothing"
    @Published var seenGestures: Set<String> = []
    @Published var holdProgress: Double = 0 // 0.0 – 1.0
    @Published var holdingGesture: String? = nil

    var allGesturesSeen: Bool {
        seenGestures.isSuperset(of: ["Rock", "Paper", "Scissors"])
    }

    private static let holdDuration: TimeInterval = 1.2
    private let camera: CameraManager
    private let recognizer: RecognitionService
    private var holdStart: Date?

    init(camera: CameraManager, recognizer: RecognitionService) {
        self.camera = camera
        self.recognizer = recognizer
        wireUp()
    }

    private func wireUp() {
        camera.frameHandler = { [weak self] pixelBuffer in
            guard let self else { return }
            let result = self.recognizer.classify(pixelBuffer)
            Task { @MainActor in
                let newGesture: String
                if let result, result.confidence > 0.5 {
                    newGesture = result.label.capitalized
                } else {
                    newGesture = "Nothing"
                }
                if self.detectedGesture != newGesture {
                    self.detectedGesture = newGesture
                }
                self.updateHold(for: newGesture)
            }
        }
    }

    private func updateHold(for gesture: String) {
        let validGestures: Set<String> = ["Rock", "Paper", "Scissors"]

        guard validGestures.contains(gesture), !seenGestures.contains(gesture) else {
            holdStart = nil
            holdingGesture = nil
            holdProgress = 0
            return
        }

        if holdingGesture != gesture {
            holdStart = Date()
            holdingGesture = gesture
            holdProgress = 0
            return
        }

        guard let start = holdStart else { return }
        let elapsed = Date().timeIntervalSince(start)
        holdProgress = min(elapsed / Self.holdDuration, 1.0)

        if elapsed >= Self.holdDuration {
            seenGestures.insert(gesture)
            holdStart = nil
            holdingGesture = nil
            holdProgress = 0
        }
    }
}
