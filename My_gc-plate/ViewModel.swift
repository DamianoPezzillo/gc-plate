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
    var id: String
    var cars: [Car]?
    var currentCar: Car?
}

struct Car: Identifiable, Decodable {
    var id: String { plate } // Usa plate come identificatore univoco
    let plate: String
    var status: CarStatus = .free
    var askedRelease: Bool = false
    var releaseTime: Date?
    var blocking: String?
    var blockingAskedRelease: Bool = false // Se l'auto che sto bloccando ha chiesto il rilascio
    var blockingReleaseTime: Date? // Tempo di richiesta di rilascio (se presente)
}

enum CarStatus: String, Decodable {
    case parked_blocker
    case parked_blocked
    case free
}

@Observable
class ViewModel {
    
    var api: API = API.shared
    
    var currentFrame: CGImage?
    var boundingBox: CGRect?
    
    var recognizedText: String = "FH555SV"
    var isCameraViewPresented = false
    var isAddingCar = false
    var isRegistrationViewPresented = false
    var isBlockViewPresented = false
    var isCurrentCarViewPresented = false
    var isTimePickerPresented = false
    
    let licensePlatePattern = "^[A-Z]{2}[0-9]{3}[A-Z]{2}$"
    
    
    var user: User = User(id: "0", cars: [
        Car(plate: "GC333ZZ", status: .free),
        Car(plate: "TC3100ZZ", status: .parked_blocker, blocking: "BLOCKED1", blockingAskedRelease: true),
        Car(plate: "AC3101ZZ", status: .free),
        Car(plate: "DD113ZZ", status: . parked_blocked)])
     
    /*
    var user: User
    
    var webSocketManager: WebSocketManager
     */
    private var cameraManager = CameraManager()
    
    /*
    init() {
        self.user = User(id: "") // Temporaneamente inizializzato con una stringa vuota
        self.webSocketManager = WebSocketManager(urlString: "")
        self.webSocketManager.onEventReceived = { [weak self] event in
            self?.handleEvent(event: event)
        }
        let deviceId = getOrCreateDeviceId()
        
        // Solo quando il deviceId è stato recuperato o creato, procedi con l'aggiornamento dell'utente
        if !deviceId.isEmpty {
            self.user.id = deviceId // Imposta l'ID dell'utente
            
            // Carica i dati dell'utente
            api.getUserCars(userId: deviceId) { result in
                switch result {
                case .success(let cars):
                    self.user.cars = cars
                case .failure(let failure):
                    print("Failed to load registered cars: \(failure.localizedDescription)")
                }
            }
            
            api.getCurrentCar(userId: deviceId) { result in
                switch result {
                case .success(let car):
                    self.user.currentCar = car
                case .failure(let failure):
                    print("Failed to load current car: \(failure.localizedDescription)")
                }
            }
            
            // Avvia la connessione WebSocket quando il ViewModel viene creato
            webSocketManager.connect()
            
        } else {
            print("Error: Device ID could not be created.")
        }
    }
    
    deinit {
        // Disconnessione WebSocket quando il ViewModel viene deallocato
        webSocketManager.disconnect()
    }
    */
    
    private func handleEvent(event: Event) {
        switch event.type {
        case .blockedByUserB:
            if let index = self.user.cars?.firstIndex(where: {$0.plate == event.blockingUserId}) {
                self.user.cars?[index].status = .parked_blocked
                // user.currentCar = user.cars?[index]
            }
        case .blockUserB:
            if let index = self.user.cars?.firstIndex(where: {$0.plate == event.carId}) {
                self.user.cars?[index].status = .parked_blocker
                self.user.cars?[index].blocking = event.blockingUserId
                // user.currentCar = user.cars?[index]
            }
        case .unblockedByUserB:
            if let index = self.user.cars?.firstIndex(where: {$0.plate == event.blockingUserId}) {
                self.user.cars?[index].status = .free
                // user.currentCar = user.cars?[index]
            }
        case .releaseRequestedByUserB:
            if let index = self.user.cars?.firstIndex(where: {$0.plate == event.carId}) {
                self.user.cars?[index].blockingAskedRelease.toggle()
                // user.currentCar = user.cars?[index]
            }
        case .releaseTimeSetByUserB:
            if let index = self.user.cars?.firstIndex(where: {$0.plate == event.carId}) {
                self.user.cars?[index].blockingReleaseTime = event.releaseTime
                // user.currentCar = user.cars?[index]
            }
        }
    }
    
    // Recupera o genera un nuovo device ID
    private func getOrCreateDeviceId() -> String {
        let key = "device_id"
        
        // Controlla se esiste un deviceId salvato
        if let savedId = UserDefaults.standard.string(forKey: key) {
            print("saved id retrieved: \(savedId)")
            return savedId
        } else {
            // Se non esiste, crea un nuovo deviceId e salvalo in UserDefaults
            api.createUser { result in
                switch result {
                case .success(let newId):
                    print("new id created: \(newId)")
                    UserDefaults.standard.set(newId, forKey: key)
                case .failure(let failure):
                    print("Failed to create user: \(failure.localizedDescription)")
                }
            }
            
            // Riprova a ottenere l'ID
            if let savedId = UserDefaults.standard.string(forKey: key) {
                return savedId
            } else {
                print("Registration failed, try closing and reopening the app.")
                return "" // Restituisci una stringa vuota nel caso di errore
            }
        }
    }
    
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
                                if !self.isCameraViewPresented {
                                    if self.isAddingCar == true {
                                        self.isCameraViewPresented = false
                                        self.isRegistrationViewPresented = true
                                    } else {
                                        self.isCameraViewPresented = false
                                        self.isBlockViewPresented = true
                                    }
                                }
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
    
    func unparkCar(completion: @escaping (Result<String, Error>) -> Void) {
        guard let currentCar = user.currentCar, currentCar.status == .parked_blocker else {
            completion(.failure(NSError(domain: "ViewModelError", code: 1, userInfo: [NSLocalizedDescriptionKey: "No current car selected or current car is not blocking another car"])))
            return
        }
        /*
        self.api.blockCar(userId: self.user.id, plate: currentCar.plate, blockedPlate: "") { blockResult in
            switch blockResult {
            case .success:
                if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                    self.user.cars?[index].blocking = nil
                    self.user.cars?[index].blockingReleaseTime = nil
                    self.user.cars?[index].blockingAskedRelease = false
                    self.user.cars?[index].status = .free
                    self.user.currentCar = self.user.cars?[index]
                }
                completion(.success("Blocco rimosso"))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
            self.user.cars?[index].blocking = nil
            self.user.cars?[index].blockingReleaseTime = nil
            self.user.cars?[index].blockingAskedRelease = false
            self.user.cars?[index].status = .free
            self.user.currentCar = self.user.cars?[index]
        }
    }

    func formattedDate(_ date: Date) -> String {
                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm a"  // Mostra solo ora e minuti
                return formatter.string(from: date)
    }
    
    func setReleaseTime(releaseTime: Date, completion: @escaping (Result<String, Error>) -> Void) {
        guard let currentCar = user.currentCar, currentCar.status == .parked_blocked else {
            completion(.failure(NSError(domain: "ViewModelError", code: 2, userInfo: [NSLocalizedDescriptionKey: "No blocking relationship found for this car"])))
            return
        }
        /*
        api.setReleaseTime(userId: user.id, plate: currentCar.plate, releaseTime: formattedDate(releaseTime)) { result in
            switch result {
            case .success(let message):
                if let index = self.user.cars?.firstIndex(where: { $0.plate == self.user.currentCar?.plate }) {
                    self.user.cars?[index].releaseTime = releaseTime
                    self.user.currentCar = self.user.cars?[index]
                }
                completion(.success(message))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        if let index = self.user.cars?.firstIndex(where: { $0.plate == self.user.currentCar?.plate }) {
            self.user.cars?[index].releaseTime = releaseTime
            self.user.currentCar = self.user.cars?[index]
        }
    }

    func requestRelease(completion: @escaping (Result<String, Error>) -> Void) {
        guard let currentCar = user.currentCar, currentCar.status == .parked_blocked else {
            completion(.failure(NSError(domain: "ViewModelError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No blocking relationship found for this car"])))
            return
        }
        
        let askedRelease = !currentCar.askedRelease
        /*
        api.setAskedRelease(userId: user.id, plate: currentCar.plate, askedRelease: askedRelease) { result in
            switch result {
            case .success(let message):
                if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                    self.user.cars?[index].askedRelease = askedRelease
                    self.user.currentCar = self.user.cars?[index]
                }
                completion(.success(message))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
            self.user.cars?[index].askedRelease = askedRelease
            self.user.currentCar = self.user.cars?[index]
        }
    }

    func deleteCar(car: Car, completion: @escaping (Result<String, Error>) -> Void) {
        guard let index = user.cars?.firstIndex(where: { $0.plate == car.plate }) else {
            completion(.failure(NSError(domain: "ViewModelError", code: 4, userInfo: [NSLocalizedDescriptionKey: "Car not found in user's cars list"])))
            return
        }
        /*
        api.removeCar(userId: user.id, plate: car.plate) { result in
            switch result {
            case .success(let message):
                self.user.cars?.remove(at: index)
                if self.user.currentCar?.plate == car.plate {
                    self.user.currentCar = nil
                }
                completion(.success(message))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        self.user.cars?.remove(at: index)
        if self.user.currentCar?.plate == car.plate {
            self.user.currentCar = nil
        }
    }

    func registerCar(plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        /*
        self.api.registerCar(userId: self.user.id, plate: plate) { result in
            switch result {
            case .success:
                print("Car \(plate) successfully registered!")
                if self.user.cars != nil {
                    var cars = self.user.cars
                    cars?.append(Car(plate: plate, status: .free))
                    self.user.cars = cars
                } else {
                    let newCar = Car(plate: plate, status: .free)
                    let cars = [newCar]
                    self.user.cars = cars
                    self.user.currentCar = newCar
                }
                completion(.success("Car \(plate) successfully registered"))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        if self.user.cars != nil {
            var cars = self.user.cars
            cars?.append(Car(plate: plate, status: .free))
            self.user.cars = cars
        } else {
            let newCar = Car(plate: plate, status: .free)
            let cars = [newCar]
            self.user.cars = cars
            self.user.currentCar = newCar
        }
        completion(.success("Car \(plate) successfully registered"))
    }

    func setCurrentCar(plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let selectedCar = user.cars?.first(where: { $0.plate == plate }) else {
            completion(.failure(NSError(domain: "ViewModelError", code: 5, userInfo: [NSLocalizedDescriptionKey: "Car with plate \(plate) not found"])))
            return
        }
        /*
        api.setCurrentCar(userId: self.user.id, plate: plate) { result in
            switch result {
            case .success(let message):
                self.user.currentCar = selectedCar
                completion(.success("Successfully set current car: \(message)"))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        self.user.currentCar = selectedCar
    }

    func blockCar(blocked: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let currentCar = user.currentCar, currentCar.status == .free else {
            completion(.failure(NSError(domain: "ViewModelError", code: 6, userInfo: [NSLocalizedDescriptionKey: "Current car not selected or Blocking relationship already present for current car"])))
            return
        }
        /*
        api.blockCar(userId: user.id, plate: currentCar.plate, blockedPlate: blocked) { result in
            switch result {
            case .success(let successString):
                if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                    self.user.cars?[index].blocking = blocked
                    self.user.cars?[index].status = .parked_blocker
                    self.user.currentCar = self.user.cars?[index]
                }
                completion(.success("\(successString) : \(currentCar.plate) blocks \(blocked)"))
            case .failure(let error):
                completion(.failure(error))
            }
        }
        */
        if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
            self.user.cars?[index].blocking = blocked
            self.user.cars?[index].status = .parked_blocker
            self.user.currentCar = self.user.cars?[index]
        }
        completion(.success("\(currentCar.plate) blocks \(blocked)"))
    }

    func reportBlock(blocker: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let currentCar = user.currentCar, currentCar.status == .free else {
            completion(.failure(NSError(domain: "ViewModelError", code: 7, userInfo: [NSLocalizedDescriptionKey: "Current car not selected or Blocking relationship already present for this car"])))
            return
        }
        /*
        api.blockCar(userId: user.id, plate: currentCar.plate, blockedPlate: blocker) { result in
            switch result {
            case .success(let successString):
                if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                    self.user.cars?[index].status = .parked_blocked
                    self.user.currentCar = self.user.cars?[index]
                }
                completion(.success("\(successString) : \(blocker) blocks \(currentCar.plate)"))
            case .failure(let error):
                completion(.failure(error))
            }
        }
         */
        if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
            self.user.cars?[index].status = .parked_blocked
            self.user.currentCar = self.user.cars?[index]
        }
        completion(.success("\(blocker) blocks \(currentCar.plate)"))
    }
        
}

