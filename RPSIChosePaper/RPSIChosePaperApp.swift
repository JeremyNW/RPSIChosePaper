//
//  RPSIChosePaperApp.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/24/26.
//

import SwiftUI

@main
struct RPSIChosePaperApp: App {
    @StateObject private var cameraManager = CameraManager()
    @State private var showGame = false

    var body: some Scene {
        WindowGroup {
            if showGame {
                GameView(cameraManager: cameraManager)
            } else {
                ContentView(cameraManager: cameraManager, showGame: $showGame)
            }
        }
    }
}
