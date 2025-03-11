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
    var id: Int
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
    var isSelectionViewPresented = false
    var isCurrentCarViewPresented = false
    var isTimePickerPresented = false
    
    let licensePlatePattern = "^[A-Z]{2}[0-9]{3}[A-Z]{2}$"
    
    var user: User = User(id: 0, cars: [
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
        
        // Assicurati che currentCar non sia nil e che lo stato sia attualmente "parked_blocker"
        guard let currentCar = user.currentCar, currentCar.status == .parked_blocker else {
            print("no current car selected or current car is not blocking another car")
            return
        }
        
        // Rimuovere il blocco sull'auto bloccata
        self.api.blockCar(userId: self.user.id, plate: currentCar.plate, blockedPlate: "") { blockResult in
            switch blockResult {
            case .success:
                print("Blocco rimosso")
                if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                    self.user.cars?[index].blocking = nil
                    self.user.cars?[index].status = .free
                    self.user.currentCar = self.user.cars?[index]
                    // notificare utente
                }
                
            case .failure(let error):
                print("operazione di sblocco non riuscita: \(error)")
            }
        }
        
    }
        
        func formattedDate(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm a"  // Mostra solo ora e minuti
            return formatter.string(from: date)
        }
        
        func setReleaseTime(releaseTime: Date) {
            // Assicurati che currentCar non sia nil e che lo stato sia "parked_blocked"
            guard let currentCar = user.currentCar, currentCar.status == .parked_blocked else {
                print("No blocking relationship found for this car.")
                return
            }
            
            api.setReleaseTime(userId: user.id, plate: currentCar.plate, releaseTime: formattedDate(releaseTime)) { result in
                switch result {
                case .success(let message):
                    print(message)
                    if let index = self.user.cars?.firstIndex(where: { $0.plate == self.user.currentCar?.plate }) {
                        self.user.cars?[index].releaseTime = releaseTime
                        self.user.currentCar = self.user.cars?[index]
                    }
                case .failure(let error):
                    print("Failed to set releaseTime: \(error.localizedDescription)")
                }
            }
        }
        
        func requestRelease() {
            // Assicurati che currentCar non sia nil e che lo stato sia "parked_blocked"
            guard let currentCar = user.currentCar, currentCar.status == .parked_blocked else {
                print("No blocking relationship found for this car.")
                return
            }
            
            // Imposta la variabile askedRelease, assumendo che l'auto sia bloccata
            let askedRelease = !currentCar.askedRelease
            
            // Chiamata API per richiedere il rilascio
            api.setAskedRelease(userId: user.id, plate: currentCar.plate, askedRelease: askedRelease) { result in
                switch result {
                case .success(let message):
                    print(message)
                    // Aggiorna il flag askedRelease nella lista delle auto dell'utente
                    if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                        self.user.cars?[index].askedRelease = askedRelease
                        self.user.currentCar = self.user.cars?[index]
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
            
            api.removeCar(userId: user.id, plate: car.plate) { result in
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
            getOwner(plate: plate) { owner in
                guard let owner = owner else {
                    print("this car can be claimed")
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
                        case .failure(let error):
                            print("Failed to register car: \(error.localizedDescription)")
                        }
                    }
                    return
                }
                
                // gestire richiesta di cambio di proprietà
                // TO DO
                
            }
        }
        
        func setCurrentCar(plate: String) {
            // Assicurati che l'auto con la targa fornita esista nella lista delle auto dell'utente
            guard let selectedCar = user.cars?.first(where: { $0.plate == plate }) else {
                print("Car with plate \(plate) not found.")
                return
            }
            
            // Chiamata API per impostare l'auto come currentCar
            api.setCurrentCar(userId: self.user.id, plate: plate) { result in
                switch result {
                case .success(let message):
                    print("Successfully set current car: \(message)")
                    // Imposta l'auto come currentCar
                    self.user.currentCar = selectedCar
                case .failure(let error):
                    print("Failed to set current car: \(error.localizedDescription)")
                }
            }
        }

    
        // Funzione chiamata quando l'utente parcheggia in doppia fila
        func blockCar(blocked: String) {
            
            // Assicurati che currentCar non sia nil e che lo stato sia attualmente "free"
            guard let currentCar = user.currentCar, currentCar.status == .free else {
                print("Blocking relationship already present for this car")
                return
            }
            
            // Controllo che l'auto che si vuole bloccare è registrata nell'app
            getOwner(plate: blocked) { owner in
                guard let owner = owner else {
                    print("Cannot block: the car \(blocked) is not registered in the app.")
                    return
                }
                
                print("Car \(blocked) is registered and belongs to user \(owner.id). Proceeding with blocking...")
                
                self.api.blockCar(userId: self.user.id, plate: currentCar.plate, blockedPlate: blocked) { result in
                    switch result {
                    case .success(let successString):
                        print("\(successString) : \(currentCar.plate) blocks \(blocked)")
                        
                        if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                            self.user.cars?[index].blocking = blocked
                            self.user.cars?[index].status = .parked_blocker
                            self.user.currentCar = self.user.cars?[index]
                            
                        }
                        
                        // notifica utenti
                        return
                        
                    case .failure(let error):
                        print("Failed to create blocking relationship: \(error.localizedDescription)")
                        return
                    }
                }
            }
        }
        
        
        func reportBlock(blocker: String) {
            // Assicurati che currentCar non sia nil e che lo stato sia attualmente "free"
            guard let currentCar = user.currentCar, currentCar.status == .free else {
                print("Blocking relationship already present for this car")
                return
            }
            
            getOwner(plate: blocker) { owner in
                guard let owner = owner else {
                    print("Cannot report block: the car \(blocker) is not registered in the app.")
                    return
                }
                
                print("Car \(blocker) is registered and belongs to user \(owner.id). Reporting block...")
                
                self.api.blockCar(userId: owner.id, plate: blocker, blockedPlate: currentCar.plate) { result in
                    switch result {
                    case .success(let successString):
                        print("\(successString) : \(blocker) blocks \(currentCar.plate)")
                        
                        //cambiare stato della current car
                        if let index = self.user.cars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                            self.user.cars?[index].status = .parked_blocked
                            self.user.currentCar = self.user.cars?[index]
                        }
                        
                        // notifica utenti
                        return
                        
                    case .failure(let error):
                        print("Failed to create blocking relationship: \(error.localizedDescription)")
                        return
                    }
                }
            }
        }
        
        func getOwner(plate: String, completion: @escaping (User?) -> Void) {
            api.getUsers() { result in
                switch result {
                case .success(let users):
                    // Esegui una ricerca per vedere se l'auto con la targa scannerizzata appartiene a un altro utente
                    for user in users {
                        if user.id != self.user.id {  // Ignora l'utente attuale
                            // Verifica se l'auto con la targa esiste tra le auto di questo utente
                            if let cars = user.cars, cars.contains(where: { $0.plate == plate }) {
                                // Se la macchina appartiene a un altro utente, restituisci il user
                                print("This car is registered to another user: \(user.id)")
                                completion(user)  // Ritorna l'utente
                                return
                            }
                        }
                    }
                    
                    // Se non è stato trovato alcun utente con quella targa
                    print("This car is not registered to any user.")
                    completion(nil)  // Nessun utente trovato
                    
                case .failure(let error):
                    print("Failed to assess if the car is registered: \(error.localizedDescription)")
                    completion(nil)  // Gestisci l'errore
                }
            }
        }
        
}

