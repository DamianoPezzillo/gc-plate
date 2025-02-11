//
//  ViewModel.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import Foundation
import CoreImage
import CoreGraphics
import UIKit

struct Car: Identifiable {
    let id = UUID()
    let plate: String
    var status: CarStatus
    var parkStatus: ParkStatus
    var blockedBy: [String] = []// array of plates of cars that block the user current one
    // owner??
}

enum CarStatus: String {
    case traveling = "Traveling"
    case parked = "Parked"
}

enum ParkStatus: String {
    case free = "Free"
    case blocked = "Blocked"
}


@Observable
class ViewModel {
    
    var currentFrame: CGImage?
    var boundingBox: CGRect?
    
    var recognizedText: String = ""
    var isCameraViewPresented = false
    
    let licensePlatePattern = "^[A-Z]{2}[0-9]{3}[A-Z]{2}$"
    
    var myCars: [Car]? = [
        Car(plate: "GC333ZZ", status: .parked, parkStatus: .free),
        Car(plate: "TC3100ZZ", status: .parked, parkStatus: .free),
        Car(plate: "AC3101ZZ", status: .traveling, parkStatus: .free),
        Car(plate: "DD113ZZ", status: .parked, parkStatus: .blocked)]
    var currentCar: Car?
    var isCurrentCarViewPresented = false
    
    
    private let cameraManager = CameraManager()
   /*
    init() {
        Task {
             await handleCameraPreviews()
        }
    }
    */
    
    func handleCameraPreviews() async {
        print("entering handleCameraFunction")
        var lastOCRRunTime: Date = .distantPast
        
        for await image in cameraManager.previewStream {
            await MainActor.run {
                if let boundingBox = self.boundingBox {
                    if let boxedImage = self.drawBoundingBoxOnCGImage(image: image, boundingBox: boundingBox) {
                        self.currentFrame = boxedImage
                        return
                    }
                }
               currentFrame = image
           }
            
            if let image = currentFrame {
                Task {
                    do {
                        let (confidence, rect) = try await YOLO.shared.runAsync(image: image)
                        await MainActor.run {
                            self.boundingBox = rect
                        }
                    } catch {
                        print("Error running YOLO: \(error)")
                    }
                }
            }
            
            let currentTime = Date()
            guard currentTime.timeIntervalSince(lastOCRRunTime) >= 5 else {
                continue
            }
            lastOCRRunTime = currentTime
            
            
            guard let image = currentFrame else {
                continue
            }
            
            
            await withCheckedContinuation { continuation in
                
                guard let boundingBox = boundingBox else {
                    continuation.resume()
                    return
                }
                
                guard let croppedImage = cropImage(image, to: boundingBox) else {
                    continuation.resume()
                    return
                }
                
                OCRManager.shared.run(image: croppedImage) { [weak self] text, error in
                    guard let self = self else { return }
                    if let error = error {
                        print("Error: \(error.localizedDescription)")
                        continuation.resume()
                        return
                    }
                    
                    let cleanedText = text.replacingOccurrences(of: "-", with: "")
                        .replacingOccurrences(of: " ", with: "")
                    
                    print(cleanedText)
                    
                    for text in cleanedText.split(separator: "\n") {
                        let licensePlate = matchingPattern(from: String(text), with: licensePlatePattern)
                        if let licensePlate = licensePlate {
                            Task { @MainActor in
                                self.recognizedText = licensePlate
                                self.isCameraViewPresented = false
                            }
                            break
                        }
                    }
                    
                    continuation.resume()
                }
                
            }
        }
    }
    
    /*
    func handleCameraPreviews() async {
        print("entered handleCameraPreviews()")
        await MainActor.run {
            isCameraViewPresented = true  // ✅ Show camera view
        }
        
        var lastOCRRunTime: Date = .distantPast
        for await image in cameraManager.previewStream {
            await MainActor.run {
                if let boundingBox = self.boundingBox {
                    if let boxedImage = self.drawBoundingBoxOnCGImage(image: image, boundingBox: boundingBox) {
                        self.currentFrame = boxedImage
                        return
                    }
                }
                currentFrame = image
            }
            
            // OCR Processing every 5 seconds
            let currentTime = Date()
            guard currentTime.timeIntervalSince(lastOCRRunTime) >= 5 else { continue }
            lastOCRRunTime = currentTime
            
            guard let image = currentFrame else { continue }
            
            await withCheckedContinuation { continuation in
                guard let boundingBox = boundingBox else {
                    continuation.resume()
                    return
                }
                
                guard let croppedImage = cropImage(image, to: boundingBox) else {
                    continuation.resume()
                    return
                }
                
                OCRManager.shared.run(image: croppedImage) { [weak self] text, error in
                    guard let self = self else { return }
                    if let error = error {
                        print("Error: \(error.localizedDescription)")
                        continuation.resume()
                        return
                    }
                    
                    let cleanedText = text.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: " ", with: "")
                    
                    for text in cleanedText.split(separator: "\n") {
                        if let licensePlate = self.matchingPattern(from: String(text), with: self.licensePlatePattern) {
                            Task { @MainActor in
                                self.recognizedText = licensePlate
                                self.isCameraViewPresented = false  // ✅ Hide camera after recognizing plate
                            }
                            break
                        }
                    }
                    
                    continuation.resume()
                }
            }
        }
    }
    */
    
    private func cropImage(_ image: CGImage, to boundingBox: CGRect) -> CGImage? {
        let croppingRect = CGRect(
            x: boundingBox.origin.x,
            y: CGFloat(image.height) - boundingBox.origin.y - boundingBox.height, // Flip y-axis for Core Graphics
            width: boundingBox.width,
            height: boundingBox.height
        )
        return image.cropping(to: croppingRect)
    }
    
    private func matchingPattern(from text: String, with pattern: String) -> String? {
        let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive)
        let range = NSRange(location: 0, length: text.utf16.count)
        
        if let match = regex?.firstMatch(in: text, options: [], range: range) {
            if let range = Range(match.range, in: text) {
                return String(text[range])
            }
        }
        return nil
    }
    
    
    private func drawBoundingBoxOnCGImage(
        image: CGImage,
        boundingBox: CGRect,
        color: CGColor = UIColor.red.cgColor,
        lineWidth: CGFloat = 2.0
    ) -> CGImage? {
        let imageWidth = CGFloat(image.width)
        let imageHeight = CGFloat(image.height)
        
        // Convert normalized bounding box to image coordinates
        let scaledBoundingBox = CGRect(
            x: boundingBox.origin.x * imageWidth,
            y: (1 - boundingBox.origin.y - boundingBox.height) * imageHeight, // Flip Y-axis
            width: boundingBox.width * imageWidth,
            height: boundingBox.height * imageHeight
        )
        
        // Create a graphics context
        guard let colorSpace = image.colorSpace,
              let context = CGContext(
                  data: nil,
                  width: image.width,
                  height: image.height,
                  bitsPerComponent: image.bitsPerComponent,
                  bytesPerRow: image.bytesPerRow,
                  space: colorSpace,
                  bitmapInfo: image.bitmapInfo.rawValue
              ) else {
            return nil
        }
        
        // Draw the original image
        context.draw(image, in: CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight))
        
        // Draw the bounding box
        context.setStrokeColor(color)
        context.setLineWidth(lineWidth)
        context.addRect(scaledBoundingBox)
        context.strokePath()
        
        // Extract the new image
        return context.makeImage()
    }

}
