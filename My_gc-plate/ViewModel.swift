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

struct User: Identifiable, Decodable {
    var id: UUID
    var cars: [Car]?
    var currentCar: Car?
}

struct Car: Identifiable, Decodable {
    var id: String { plate } // Usa plate come identificatore univoco
    let plate: String
    var status: CarStatus = .free
    var blocking: String?
    var askedRelease: Bool = false
    var releaseTime: Date?
}

enum CarStatus: String, Decodable {
    case parked_blocker = "Blocking a car"
    case parked_blocked = "Blocked by a car"
    case free = "Free"
}

@Observable
class ViewModel {
    
    var api: API = API.shared
    
    var currentFrame: CGImage?
    var boundingBox: CGRect?
    
    var recognizedText: String = ""
    var isCameraViewPresented = false
    var isSelectionViewPresented = true
    var isCurrentCarViewPresented = false
    var isTimePickerPresented = false
    
    let licensePlatePattern = "^[A-Z]{2}[0-9]{3}[A-Z]{2}$"
    
    var user: User = User(id: UUID(), cars: [
        Car(plate: "GC333ZZ", status: .free),
        Car(plate: "TC3100ZZ", status: .parked_blocker, blocking: "BLOCKED1"),
        Car(plate: "AC3101ZZ", status: .free),
        Car(plate: "DD113ZZ", status: . parked_blocked)])
    
    
    
    private let cameraManager = CameraManager()
    
    func handleCameraPreviews() async {
        print("Entering handleCameraPreviews")
        
        var lastOCRRunTime: Date = .distantPast
        var frameCounter = 0 // Frame skipping for efficiency
        
        for await image in cameraManager.previewStream {
            frameCounter += 1
            
            await MainActor.run {
                if let boundingBox = self.boundingBox {
                    if let boxedImage = self.drawBoundingBoxOnCGImage(image: image, boundingBox: boundingBox) {
                        self.currentFrame = boxedImage
                        return
                    }
                }
                currentFrame = image
            }
            
            // 🛑 Process YOLO only every x frames
            if frameCounter % 20 == 0, let image = currentFrame {
                Task {
                    do {
                        let (confidence, rect) = try await YOLO.shared.runAsync(image: image)
                        print(confidence)
                        print("YOLO rect: \(rect)")
                        await MainActor.run {
                            self.boundingBox = rect
                        }
                    } catch {
                        print("Error running YOLO: \(error)")
                    }
                }
            }
            
            
            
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
                
                print("OCR bounding box: \(boundingBox)")
                print("OCR cropped image width: \(croppedImage.width)")
                print("OCR cropped image height: \(croppedImage.height)")
                
                OCRManager.shared.run(image: croppedImage) { [weak self] text, error in
                    guard let self = self else { return }
                    
                    if let error = error {
                        print("OCR Error: \(error.localizedDescription)")
                        continuation.resume()
                        return
                    }
                    
                    let cleanedText = text.replacingOccurrences(of: "-", with: "")
                        .replacingOccurrences(of: " ", with: "")
                        .replacingOccurrences(of: "•", with: "")
                    
                    print("Recognized Text: \(cleanedText)")
                    
                    for text in cleanedText.split(separator: "\n") {
                        if let licensePlate = matchingPattern(from: String(text), with: licensePlatePattern) {
                            Task { @MainActor in
                                self.recognizedText = licensePlate
                                self.isCameraViewPresented = false
                                self.isSelectionViewPresented = true
                            }
                            break
                        }
                    }
                    
                    continuation.resume()
                }
            }
            
            // ✅ Free memory after processing
            await MainActor.run {
                self.currentFrame = nil
            }
        }
    }
    
    private func cropImage(_ image: CGImage, to boundingBox: CGRect) -> CGImage? {
        // Ensure the image's width and height are captured correctly
        let imageWidth = CGFloat(image.width)
        let imageHeight = CGFloat(image.height)
        
        // Convert normalized coordinates to pixel values
        let x = boundingBox.origin.x * imageWidth
        let y = (1 - boundingBox.origin.y - boundingBox.height) * imageHeight  // Flip y-axis for Core Graphics
        let width = boundingBox.width * imageWidth
        let height = boundingBox.height * imageHeight
        
        // Debugging: Print the scaling and cropping rect values
        print("Image Size: \(imageWidth) x \(imageHeight)")
        print("Normalized Bounding Box: \(boundingBox)")
        print("Calculated Crop Rect: x: \(x), y: \(y), width: \(width), height: \(height)")
        
        // Ensure the calculated crop rect is within image bounds
        let croppedRect = CGRect(x: max(0, x), y: max(0, y), width: min(width, imageWidth - x), height: min(height, imageHeight - y))
        
        // Debugging: Print the final cropping rect
        print("Final Cropping Rect: \(croppedRect)")
        
        // Perform the cropping operation
        return image.cropping(to: croppedRect)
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
    
    func unparkCar() {
            // Verifica che la macchina abbia una relazione di blocco attiva
        guard let currentCar = user.currentCar, let blockingCar = user.cars?.first(where: { $0.plate == currentCar.blocking }) else {
                print("No blocking relationship found for this car.")
                return
            }
            
            // Chiamata all'API per risolvere la relazione di blocco
            api.resolveBlockingRelationship(id: blockingCar.plate) { result in
                switch result {
                case .success(let message):
                    print(message)
                    // Resetta la relazione di blocco
                    self.user.currentCar?.blocking = nil
                    self.user.currentCar?.status = .free
                case .failure(let error):
                    print("Failed to unpark the car: \(error.localizedDescription)")
                }
            }
        }
        
        func formattedDate(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm a"  // Mostra solo ora e minuti
            return formatter.string(from: date)
        }
        
        func setReleaseTime(releaseTime: Date) {
            guard let currentCar = user.currentCar, let blockingCar = user.cars?.first(where: { $0.plate == currentCar.blocking }) else {
                print("No blocking relationship found for this car.")
                return
            }
            
            api.setReleaseTime(id: blockingCar.plate, releaseTime: formattedDate(releaseTime)) { result in
                switch result {
                case .success(let message):
                    print(message)
                    if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                        self.user.cars?[index].releaseTime = releaseTime
                    }
                case .failure(let error):
                    print("Failed to set releaseTime: \(error.localizedDescription)")
                }
            }
        }
        
        func requestRelease() {
            guard let currentCar = user.currentCar, let blockingCar = user.cars?.first(where: { $0.plate == currentCar.blocking }) else {
                print("No blocking relationship found for this car.")
                return
            }
            
            let askedRelease = !blockingCar.askedRelease
            
            api.requestRelease(id: blockingCar.plate, askedRelease: askedRelease) { result in
                switch result {
                case .success(let message):
                    print(message)
                    if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                        self.user.cars?[index].askedRelease = askedRelease
                    }
                case .failure(let error):
                    print("Failed to request release: \(error.localizedDescription)")
                }
            }
        }
        
        func deleteCar(car: Car) {
            guard let index = user.cars?.firstIndex(where: { $0.plate == car.plate }) else {
                print("Car not found in user's cars list.")
                return
            }
            
            api.removeCar(plate: car.plate) { result in
                switch result {
                case .success(let message):
                    print(message)
                    self.user.cars?.remove(at: index)
                    
                    // Se l'auto eliminata era la currentCar, resetta currentCar a nil
                    if self.user.currentCar?.plate == car.plate {
                        self.user.currentCar = nil
                    }
                case .failure(let error):
                    print("Failed to delete car: \(error.localizedDescription)")
                }
            }
        }
        
        func registerCar(plate: String) {
            if user.cars?.contains(where: { $0.plate == plate }) == true {
                print("Car is already registered.")
                return
            }
            
            api.registerCar(plate: plate) { result in
                switch result {
                case .success(let message):
                    print(message)
                    let newCar = Car(plate: plate, status: .free)
                    self.user.cars?.append(newCar)
                    
                    // Se non c'è una currentCar selezionata, imposta la nuova macchina come currentCar
                    if self.user.currentCar == nil {
                        self.user.currentCar = newCar
                    }
                case .failure(let error):
                    print("Failed to register car: \(error.localizedDescription)")
                }
            }
        }
        
        func reportBlockingCar(blocker: String, blocked: String, isMyCarBlocked: Bool) {
            api.createBlockingRelationship(blockingCar: blocker, blockedCar: blocked) { result in
                switch result {
                case .success(let blockingRelationship):
                    print("Blocking relationship created successfully: \(blockingRelationship)")
                    
                    if isMyCarBlocked {
                        if let index = self.user.cars?.firstIndex(where: { $0.plate == blocked }) {
                            self.user.cars?[index].blocking = blockingRelationship.id
                        }
                    } else {
                        if let index = self.user.cars?.firstIndex(where: { $0.plate == blocker }) {
                            self.user.cars?[index].blocking = blockingRelationship.id
                        }
                    }
                case .failure(let error):
                    print("Failed to create blocking relationship: \(error.localizedDescription)")
                }
            }
        }




    
}
