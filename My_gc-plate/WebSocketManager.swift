//
//  WebSocketManager.swift
//  My_gc-plate
//
//  Created by Studenti on 18/03/25.
//

import Foundation

enum EventType: String, Decodable {
    case blockedByUserB
    case blockUserB // quando un altro utente segnala che sta venendo bloccato da te
    case unblockedByUserB
    case releaseRequestedByUserB
    case releaseTimeSetByUserB
}

struct Event: Decodable {
    let type: EventType
    let carId: String  // id dell'auto dell'utente
    let releaseTime: Date?
    let blockingUserId: String?  // id dell'auto che sta venendo bloccata
}

class WebSocketManager: NSObject, URLSessionWebSocketDelegate {
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession: URLSession
    private let url: URL
    
    var onEventReceived: ((Event) -> Void)?
    
    private var isConnected = false
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 5

    init(urlString: String) {
        guard let wsUrl = URL(string: urlString) else {
            fatalError("URL WebSocket non valido")
        }
        self.url = wsUrl
        self.urlSession = URLSession(configuration: .default, delegate: nil, delegateQueue: .main)
    }
    
    func connect() {
        guard !isConnected else { return }
        
        webSocketTask = urlSession.webSocketTask(with: url)
        webSocketTask?.resume()
        isConnected = true
        listenForMessages()
        
        print("Connesso al WebSocket: \(url)")
    }

    private func listenForMessages() {
        webSocketTask?.receive { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleReceivedMessage(text)
                default:
                    print("Messaggio WebSocket non riconosciuto")
                }
            case .failure(let error):
                self.handleError(error)
            }
            
            self.listenForMessages() // Continua a ricevere dati
        }
    }
    
    private func handleReceivedMessage(_ text: String) {
        do {
            let data = Data(text.utf8)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            let event = try decoder.decode(Event.self, from: data)
            onEventReceived?(event)
            
        } catch {
            print("Errore nella decodifica del messaggio WebSocket: \(error)")
        }
    }
    
    private func handleError(_ error: Error) {
        print("Errore WebSocket: \(error)")
        isConnected = false
        attemptReconnect()
    }

    private func attemptReconnect() {
        guard reconnectAttempts < maxReconnectAttempts else {
            print("Numero massimo di tentativi di riconnessione raggiunto")
            return
        }
        
        reconnectAttempts += 1
        let delay = Double(reconnectAttempts) * 2.0 // Backoff progressivo
        
        DispatchQueue.global().asyncAfter(deadline: .now() + delay) { [weak self] in
            print("Tentativo di riconnessione #\(self?.reconnectAttempts ?? 0)")
            self?.connect()
        }
    }
    
    func sendMessage(_ message: String) {
        let wsMessage = URLSessionWebSocketTask.Message.string(message)
        webSocketTask?.send(wsMessage) { error in
            if let error = error {
                print("Errore nell'invio del messaggio WebSocket: \(error)")
            }
        }
    }

    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        isConnected = false
    }
}
