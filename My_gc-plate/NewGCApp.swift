//
//  NewGCApp.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import SwiftUI

@main
struct NewGCApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
        
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
