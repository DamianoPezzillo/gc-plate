//
//  OCR.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import SwiftUI
import Vision

class OCRManager {
    
    static var shared = OCRManager()
    
    func run(image: CGImage, completion: @escaping (String, Error?) -> Void) {
        let handler = VNImageRequestHandler(cgImage: image)
        
        let recognizeRequest = VNRecognizeTextRequest { (request, error) in
            guard let result = request.results as? [VNRecognizedTextObservation] else {
                return
            }
            let stringArray = result.compactMap { result in
                result.topCandidates(1).first?.string
            }
            
            let recognizedText = stringArray.joined(separator: "\n")
            
            completion(recognizedText, nil)
        }
        
        recognizeRequest.recognitionLevel = VNRequestTextRecognitionLevel.accurate
        do {
            try handler.perform([recognizeRequest])
        } catch {
            completion("", error)
        }
    }
}
