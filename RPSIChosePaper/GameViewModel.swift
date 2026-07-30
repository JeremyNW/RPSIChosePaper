//
//  GameViewModel.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/29/26.
//

import Foundation
import SwiftUI
import Combine

struct FallingItem: Identifiable {
    let id = UUID()
    let gesture: String   // "Rock", "Paper", "Scissors"
    let emoji: String     // "🪨", "📄", "✂️"
    let lane: Int         // 0, 1, or 2 (maps to Rock, Paper, Scissors columns)
    let spawnTime: Date
    let fallDuration: TimeInterval
}

enum HitResult {
    case hit, miss
}

@MainActor
final class GameViewModel: ObservableObject {
    @Published var items: [FallingItem] = []
    @Published var missCount: Int = 0
    @Published var score: Int = 0
    @Published var isGameOver: Bool = false
    @Published var detectedGesture: String = "Nothing"
    @Published var lastHitResult: HitResult?
    @Published var elapsedTime: TimeInterval = 0

    private let camera: CameraManager
    private let recognizer: RecognitionService
    private var hitResultClearTask: Task<Void, Never>?
    private var gameStartTime: Date = Date()
    private var lastSpawnTime: Date = .distantPast
    private var recentLanes: [Int] = []

    private let maxMisses = 5
    let hitZonePosition: Double = 0.85
    private let hitWindow: Double = 0.08

    // Difficulty ramp — comfortable start, absurd finish
    private let startFallDuration: TimeInterval = 3.0
    private let minFallDuration: TimeInterval = 0.8
    private let startSpawnInterval: TimeInterval = 1.8
    private let minSpawnInterval: TimeInterval = 0.4

    private static let gestures: [(gesture: String, emoji: String, lane: Int)] = [
        ("Rock", "🪨", 0),
        ("Paper", "📄", 1),
        ("Scissors", "✂️", 2)
    ]

    init(camera: CameraManager) {
        self.camera = camera
        self.recognizer = try! RecognitionService()
    }

    // MARK: - Difficulty scaling

    private func currentFallDuration() -> TimeInterval {
        // Asymptotic curve: always gets faster, never fully bottoms out
        minFallDuration + (startFallDuration - minFallDuration) / (1.0 + Double(score) * 0.3)
    }

    private func currentSpawnInterval() -> TimeInterval {
        minSpawnInterval + (startSpawnInterval - minSpawnInterval) / (1.0 + Double(score) * 0.3)
    }

    // MARK: - Game lifecycle

    func startGame() {
        items = []
        missCount = 0
        score = 0
        isGameOver = false
        lastHitResult = nil
        gameStartTime = Date()
        lastSpawnTime = .distantPast
        recentLanes = []
        elapsedTime = 0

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
            }
        }
    }

    func stopGame() {
        camera.frameHandler = nil
    }

    func yPosition(for item: FallingItem, at date: Date) -> Double {
        let elapsed = date.timeIntervalSince(item.spawnTime)
        return elapsed / item.fallDuration
    }

    func tick(at date: Date) {
        guard !isGameOver else { return }
        elapsedTime = date.timeIntervalSince(gameStartTime)
        trySpawn(at: date)
        pruneItems(at: date)
    }

    // MARK: - Spawning

    private func trySpawn(at date: Date) {
        let interval = currentSpawnInterval()
        guard date.timeIntervalSince(lastSpawnTime) >= interval else { return }
        spawnItem(at: date)
        lastSpawnTime = date
    }

    private func spawnItem(at date: Date) {
        guard !isGameOver else { return }
        var pool = Self.gestures
        // If last 2 spawns were the same lane, exclude it
        if recentLanes.count >= 2 && recentLanes[recentLanes.count - 1] == recentLanes[recentLanes.count - 2] {
            let blocked = recentLanes.last!
            pool = pool.filter { $0.lane != blocked }
        }
        let choice = pool.randomElement()!
        recentLanes.append(choice.lane)
        if recentLanes.count > 2 { recentLanes.removeFirst() }
        let item = FallingItem(
            gesture: choice.gesture,
            emoji: choice.emoji,
            lane: choice.lane,
            spawnTime: date,
            fallDuration: currentFallDuration()
        )
        items.append(item)
    }

    // MARK: - Hit detection

    private func pruneItems(at date: Date) {
        let gesture = detectedGesture
        var pruned: [FallingItem] = []

        for item in items {
            let y = yPosition(for: item, at: date)

            // Off screen — missed
            if y > 1.0 {
                missCount += 1
                showHitResult(.miss)
                if missCount >= maxMisses {
                    isGameOver = true
                    stopGame()
                    return
                }
                continue
            }

            // In the hit zone — check for matching gesture
            if abs(y - hitZonePosition) <= hitWindow && item.gesture == gesture {
                score += 1
                showHitResult(.hit)
                continue // remove item by not appending
            }

            pruned.append(item)
        }
        items = pruned
    }

    private func showHitResult(_ result: HitResult) {
        lastHitResult = result
        hitResultClearTask?.cancel()
        hitResultClearTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            lastHitResult = nil
        }
    }
}
