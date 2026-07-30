//
//  RecognitionService.swift
//  RPSIChosePaper
//
//  Created by Jeremy Warren on 7/27/26.
//
import Vision
import CoreML

final class RecognitionService {
    private let handPoseRequest = VNDetectHumanHandPoseRequest()
    private let model: RPSHandPoseFinal
    
    init() throws {
        handPoseRequest.maximumHandCount = 1
        model = try RPSHandPoseFinal(configuration: MLModelConfiguration())
    }
    
    func classify(_ pixelBuffer: CVPixelBuffer) -> (label: String, confidence: Float)? {
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right)
        try? handler.perform([handPoseRequest])
        
        guard let observation = handPoseRequest.results?.first else { return nil }
        
        guard let keypoints = try? observation.keypointsMultiArray() else { return nil }
        guard let prediction = try? model.prediction(poses: keypoints) else { return nil }
        
        let label = prediction.label
        
        let confidence = prediction.labelProbabilities[label] ?? 0
        return (label, Float(confidence))
    }
    
}
