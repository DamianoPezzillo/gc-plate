//
//  YOLO.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 11/12/24.
//

import SwiftUI
import CoreML
import Vision
import ImageIO
import CoreImage 

class YOLO {
    
    static var shared = YOLO()
    
    var classificationRequest: VNCoreMLRequest?
    
    public init() {}
    
    func runAsync(image: CGImage) async throws -> (Double, CGRect) {
            try await withCheckedThrowingContinuation { continuation in
                var hasResumed = false // Prevent multiple `resume` calls
                self.run(image: image) { confidence, rect, error in
                    guard !hasResumed else { return } // Ensure single resume
                    hasResumed = true
                    
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: (confidence, rect))
                    }
                }
            }
        }
    
    func run(image: CGImage, completion: @escaping (Double, CGRect, Error?) -> Void) {
        do {
            let model = try VNCoreMLModel(for: ALPR().model)
            let request = VNCoreMLRequest(model: model, completionHandler: { [self] request, error in
                self.process(for: request, error: error) { confidence, rect, error in
                    completion(confidence, rect, error)
                }
            })
            request.imageCropAndScaleOption = .centerCrop
            self.classificationRequest = request
            
            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(ciImage: CIImage(cgImage: image))
              do {
                  try handler.perform([self.classificationRequest!])
              } catch {
                  completion(0, CGRect(), error)
              }
            }
        } catch {
            completion(0, CGRect(), error)
        }
    }
    
    private func process(for request: VNRequest, error: Error?, completion: @escaping (Double, CGRect, Error?) -> Void) {
        guard let results = request.results else {
            completion(0, CGRect(), error)
            return
        }
        
        guard let classifications = results as? [VNRecognizedObjectObservation], !classifications.isEmpty else {
            completion(0, CGRect(), NSError(domain: "", code: 401, userInfo: [NSLocalizedDescriptionKey: "Nothing recognized"]))
            return
        }

        if classifications.isEmpty {
          completion(0, CGRect(), NSError(domain: "", code: 401, userInfo: [ NSLocalizedDescriptionKey: "Nothing recognized"]))
          return
        }
        
        let confidence = Double(classifications[0].confidence)

        let rect = classifications[0].boundingBox
        
        completion(confidence, rect, nil)
    }
    
    func cropImage(sourceImage: CGImage) -> CGImage {
        return sourceImage.cropping(
            to: CGRect(dictionaryRepresentation: ["x": 0, "y": 0, "width": 640, "height": 640] as CFDictionary)!
        )!
    }

}
