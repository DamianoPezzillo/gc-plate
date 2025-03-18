//
//  WebSocketManager.swift
//  My_gc-plate
//
//  Created by Studenti on 18/03/25.
//

import Foundation

class WebSocketManager: NSObject, URLSessionWebSocketDelegate {
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession = URLSession(configuration: .default)

    func connect() {
        let url = URL(string: "")! // to be determined
        webSocketTask = urlSession.webSocketTask(with: url)
        webSocketTask?.resume()
        listenForMessages()
    }

    private func listenForMessages() {
        webSocketTask?.receive { result in
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):                     // da definire
                    print("Ricevuto messaggio: \(text)")     // da definire
                default:
                    break
                }
            case .failure(let error):
                print("Errore WebSocket: \(error)")
            }
            self.listenForMessages() // Continua a ricevere dati
        }
    }

    func sendMessage(_ message: String) {
        let message = URLSessionWebSocketTask.Message.string(message)
        webSocketTask?.send(message) { error in
            if let error = error {
                print("Errore nell'invio: \(error)")
            }
        }
    }

    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
    }
}

