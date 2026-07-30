//
//  CameraManager.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/24/26.
//

import Foundation
import AVFoundation
import Combine

final class CameraManager: NSObject, ObservableObject {
    @Published var session = AVCaptureSession()
    @Published var isPermissionGranted = false
    private let videoOutput = AVCaptureVideoDataOutput()
    private let frameQueue = DispatchQueue(label: "rps.camera.frames")
    nonisolated(unsafe) var frameHandler: ((CVPixelBuffer) -> Void)?
    
    func checkPermissions() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            self.isPermissionGranted = true
            self.setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.isPermissionGranted = granted
                    if granted {
                        self?.setupSession()
                    }
                }
            }
            
        default:
            self.isPermissionGranted = false
        }
    }
    
    private func setupSession() {
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            self.session.beginConfiguration()
            
            guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
                self.session.commitConfiguration()
                return
            }
            
            guard let videoDeviceInput = try? AVCaptureDeviceInput(device: videoDevice),
                self.session.canAddInput(videoDeviceInput) else {
                self.session.commitConfiguration()
                return
            }
            
            self.session.addInput(videoDeviceInput)
            
            if self.session.canAddOutput(videoOutput) {
                self.session.addOutput(videoOutput)
                self.videoOutput.alwaysDiscardsLateVideoFrames = true
                self.videoOutput.setSampleBufferDelegate(self, queue: self.frameQueue)
            }
                    
            self.session.commitConfiguration()
            
            self.session.startRunning()
            
        }
    }
}

extension CameraManager: nonisolated AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        frameHandler?(pixelBuffer)
    }
}
