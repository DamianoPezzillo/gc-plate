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
    @Binding var viewModel: ViewModel
    
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: 20) {
            Text(recognizedText)
                .font(.largeTitle)
                .bold()
                .padding()
            
            Button(action: {
                viewModel.registerCar(plate: recognizedText)
            }) {
                Text("✅ This is my car")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            
            Button(action: {
                guard let _ = viewModel.user.currentCar?.plate else {
                    errorMessage = "Error: No current car selected."
                    showError = true
                    return
                }
                viewModel.reportBlock(blocker: recognizedText)
            }) {
                Text("🚧 Mark this car as blocker")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            
            Button(action: {
                guard let myCarPlate = viewModel.user.currentCar?.plate else {
                    errorMessage = "Error: No current car selected."
                    showError = true
                    return
                }
                viewModel.blockCar(blocked: recognizedText)
            }) {
                Text("🚧 Mark my car as blocker")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            
            Button(action: {
                isPresented = false
            }) {
                Text("Cancel")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .cornerRadius(10)
            }
        }
        .padding()
        .alert("Error", isPresented: $showError) {
            Button("OK") {
                isPresented = false // Chiude l'intera view
            }
        } message: {
            Text(errorMessage)
        }
    }
    
}
