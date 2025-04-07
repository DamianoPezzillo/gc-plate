//
//  AppDelegate.swift
//  My_gc-plate
//
//  Created by Studenti on 07/04/25.
//

import UIKit
import UserNotifications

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


class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Richiesta permessi per le push (anche se silenziose, utile per debug/test)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        application.registerForRemoteNotifications()
        return true
    }

    // Ricezione della notifica silenziosa
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        // Verifica che la notifica contenga il payload necessario
        if let eventData = userInfo["event"] as? [String: Any] {
            // Decodifica l'evento
            if let event = try? JSONDecoder().decode(Event.self, from: JSONSerialization.data(withJSONObject: eventData, options: [])) {
                // Passa l'evento al viewModel
                ViewModel.shared.handleEvent(event: event)
            }
        }
        completionHandler(.newData)
    }
}

