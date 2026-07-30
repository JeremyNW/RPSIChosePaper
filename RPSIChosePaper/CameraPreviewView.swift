//
//  CameraPreviewView.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/24/26.
//
import SwiftUI
import AVFoundation

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    var videoRotationAngle: CGFloat? = nil

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

        var desiredRotationAngle: CGFloat?

        override func layoutSubviews() {
            super.layoutSubviews()
            applyRotation()
        }

        func applyRotation() {
            guard let angle = desiredRotationAngle,
                  let connection = previewLayer.connection,
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.desiredRotationAngle = videoRotationAngle
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.desiredRotationAngle = videoRotationAngle
        uiView.setNeedsLayout()
    }
}
