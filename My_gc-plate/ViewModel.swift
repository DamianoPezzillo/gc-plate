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

struct Car: Identifiable, Decodable {
    var id: String { plate } // Usa plate come identificatore univoco
    let plate: String
    var status: CarStatus = .free
    var blockingRelationship : BlockingRelationship?
    // var owner (device id)
}

enum CarStatus: String, Decodable {
    case parked_blocker = "Blocking a car"
    case parked_blocked = "Blocked by a car"
    case free = "Free"
}

struct BlockingRelationship: Decodable {
    let id: String
    let blockerCar: String // Plate string
    let blockedCar: String // Plate string
    var askedRelease: Bool = false
    var releaseTime: Date?
    
    // Inizializzatore personalizzato che imposta l'id come UUID()
    init(blockerCar: String, blockedCar: String, askedRelease: Bool = false, releaseTime: Date? = nil) {
        self.id = UUID().uuidString // Imposta id come UUID nuovo ogni volta
        self.blockerCar = blockerCar
        self.blockedCar = blockedCar
        self.askedRelease = askedRelease
        self.releaseTime = releaseTime
    }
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
    
    var myCars: [Car]? = [
        Car(plate: "GC333ZZ", status: .free),
        Car(plate: "TC3100ZZ", status: .parked_blocker, blockingRelationship: BlockingRelationship(blockerCar: "TC3100ZZ", blockedCar: "BLOCKED1", askedRelease: true)),
        Car(plate: "AC3101ZZ", status: .free),
        Car(plate: "DD113ZZ", status: . parked_blocked, blockingRelationship: BlockingRelationship(blockerCar: "BLOCKER2", blockedCar: "DD113ZZ"))]
    var currentCar: Car?
    
    
    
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
        guard let currentCar = currentCar, let blockingRelationship = currentCar.blockingRelationship else {
            print("No blocking relationship found for this car.")
            return
        }
        
        // Chiamata all'API per risolvere la relazione di blocco
        api.resolveBlockingRelationship(id: blockingRelationship.id) { result in
            switch result {
            case .success(let message):
                // Se l'API ha risolto la relazione, aggiorna lo stato del car
                print(message)
                // Resetta la relazione di blocco
                self.currentCar?.blockingRelationship = nil
                self.currentCar?.status = .free
                // Eventualmente invia una notifica ad un altro utente o aggiornamenti
                // self.notifyOtherUser() // (Questa funzione va definita se necessaria)
            case .failure(let error):
                // Gestisci eventuali errori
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
        // Verifica che la macchina abbia una relazione di blocco attiva
        guard let currentCar = currentCar, let blockingRelationship = currentCar.blockingRelationship else {
            print("No blocking relationship found for this car.")
            return
        }
        
        // Chiamata all'API per risolvere settare release time
        api.setReleaseTime(id: blockingRelationship.id, releaseTime: formattedDate(releaseTime)) { result in
            switch result {
            case .success(let message):
                // Se l'API ha settato il releaseTime, aggiorna lo stato dela relation
                print(message)
                if let index = self.myCars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                
                    self.myCars?[index].blockingRelationship?.releaseTime = releaseTime
                    
                    // ⚡️ Forziamo l'aggiornamento della UI creando una nuova istanza di currentCar
                    self.currentCar = Car(
                        plate: self.myCars?[index].plate ?? "",
                        status: self.myCars?[index].status ?? .free,
                        blockingRelationship: self.myCars?[index].blockingRelationship
                    )
                    
                }
                // self.notifyOtherUser() // (Questa funzione va definita se necessaria)
            case .failure(let error):
                // Gestisci eventuali errori
                print("Failed to set releaseTime: \(error.localizedDescription)")
            }
        }
    }
    
    func requestRelease() {
        // Verifica che la macchina abbia una relazione di blocco attiva
        guard let currentCar = currentCar, let blockingRelationship = currentCar.blockingRelationship else {
            print("No blocking relationship found for this car.")
            return
        }
        let askedRelease = !blockingRelationship.askedRelease
        // Chiamata all'API per inviare la richiesta di rilascio
        api.requestRelease(id: blockingRelationship.id, askedRelease: askedRelease) { result in
            switch result {
            case .success(let message):
                // Se la richiesta è andata a buon fine, aggiorna lo stato della relazione
                print(message)
                
                if let index = self.myCars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                    // Aggiorna la proprietà della richiesta di rilascio
                    self.myCars?[index].blockingRelationship?.askedRelease = blockingRelationship.askedRelease
                    
                    // Forziamo l'aggiornamento della UI
                    self.currentCar = Car(
                        plate: self.myCars?[index].plate ?? "",
                        status: self.myCars?[index].status ?? .free,
                        blockingRelationship: self.myCars?[index].blockingRelationship
                    )
                    
                    // Notifica l'utente (opzionale, aggiungi se serve)
                    // self.notifyOtherUser()
                }
            case .failure(let error):
                // Gestisci l'errore nel caso in cui la richiesta non vada a buon fine
                print("Failed to request release: \(error.localizedDescription)")
                // Puoi aggiungere qui una notifica di errore per l'utente, se necessario
            }
        }
    }
    
    func deleteCar(car: Car) {
        // Verifica che la macchina sia tra le auto di proprietà dell'utente
        guard let index = myCars?.firstIndex(where: { $0.plate == car.plate }) else {
            print("Car not found in myCars list.")
            return
        }
        
        // Chiamata all'API per cancellare l'auto dalla lista myCars
        api.removeCar(plate: car.plate) { result in
            switch result {
            case .success(let message):
                // Se l'API ha cancellato l'auto, rimuovila dalla lista myCars
                print(message)
                self.myCars?.remove(at: index)
                
                // Se l'auto eliminata era la currentCar, resetta currentCar a nil
                if self.currentCar?.plate == car.plate {
                    self.currentCar = nil
                }
                
                // Eventualmente invia una notifica ad un altro utente o aggiornamenti
                // self.notifyOtherUser() // (Questa funzione va definita se necessaria)
                
            case .failure(let error):
                // Gestisci eventuali errori
                print("Failed to delete car: \(error.localizedDescription)")
            }
        }
    }
    
    func registerCar(plate: String) {
        // Controlla che l'auto non sia già presente nella lista
        if myCars?.contains(where: { $0.plate == plate }) == true {
            print("Car is already registered in myCars.")
            return
        }
        
        // controllo che non sia già di proprietà di un altro utente
        // TO DO
        
        // Chiamata all'API per registrare l'auto
        api.registerCar(plate: plate) { result in
            switch result {
            case .success(let message):
                // Se l'API ha registrato l'auto con successo, aggiorna lo stato dell'app
                print(message)
                
                let newCar = Car(plate: plate, status: .free, blockingRelationship: nil)
                self.myCars?.append(newCar)
                
                // Se non c'è nessuna currentCar selezionata, imposta la nuova macchina come currentCar
                if self.currentCar == nil {
                    self.currentCar = newCar
                }
                
            case .failure(let error):
                // Gestione degli errori
                print("Failed to register car: \(error.localizedDescription)")
            }
        }
    }

    func reportBlockingCar(blocker: String, blocked: String, isMyCarBlocked: Bool) {
        
        // Controllo che entrambe la auto non siano già coinvolte in altre blocking relationship
        // TO DO
        
        // Chiamata alla funzione API per creare una blocking relationship
        api.createBlockingRelationship(blockingCar: blocker, blockedCar: blocked) { result in
            switch result {
            case .success(let blockingRelationship):
                print("Blocking relationship created successfully: \(blockingRelationship)")
                
                // Trova l'auto dell'utente coinvolta nella relazione
                if isMyCarBlocked {
                    // Se la mia auto è bloccata, aggiorna la blockingRelationship nell'auto bloccata
                    if let index = self.myCars?.firstIndex(where: { $0.plate == blocked }) {
                        self.myCars?[index].blockingRelationship = blockingRelationship
                    }
                    // notify users
                    // TO DO
                } else {
                    // Se la mia auto è il bloccatore, aggiorna la blockingRelationship nell'auto bloccante
                    if let index = self.myCars?.firstIndex(where: { $0.plate == blocker }) {
                        self.myCars?[index].blockingRelationship = blockingRelationship
                    }
                    // notify users
                    // TO DO
                }
                
                // Notifica che la relazione di blocco è stata creata con successo
                // self.notifyOtherUser() // Puoi aggiungere una notifica qui, se necessaria.
                
            case .failure(let error):
                print("Failed to create blocking relationship: \(error.localizedDescription)")
                // Gestisci eventuali errori, puoi mostrarli all'utente se necessario.
                // self.showErrorAlert(error.localizedDescription) // Funzione di gestione errore
            }
        }
    }




    
}
