//
//  SelectionOptionsView.swift
//  My_gc-plate
//
//  Created by Studenti on 10/02/25.
//

import Foundation
import SwiftUI

struct SelectionOptionsView: View {
    
    @Binding var isPresented: Bool
    @Binding var recognizedText: String
    
    var body: some View {
        VStack(spacing: 20) {
            // recognized plate
            Text(recognizedText)
                .font(.largeTitle)
                .padding()
            
            // register car button
            Button(action: {
                            registerCar()
                        }) {
                            Text("✅ This is my car")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
            
            // this car blocks mine button
            Button(action: {
                            reportBlockingCar()
                        }) {
                            Text("🚧 Mark this car as blocker")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
            
            // I am blocking this car
            Button(action: {
                            reportBlockingCar()
                        }) {
                            Text("🚧 Mark my car as blocker")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
            
            
            // Close Button
                        Button(action: {
                            isPresented = false
                        }) {
                            Text("Cancel")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                    .padding()
        
    }
    
    // Button actions
    func registerCar() {
        print("Car registered as mine: \(recognizedText)")
        // Save to user profile or database
    }
    
    func reportBlockingCar() {
        print("Car reported as blocking: \(recognizedText)")
        // Trigger notification or chat with owner
    }
    
    func registerParkedCar() {
        print("Car registered as parked: \(recognizedText)")
        // Save to history or database
    }
}
