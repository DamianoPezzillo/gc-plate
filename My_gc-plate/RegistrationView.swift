//
//  RegistrationView.swift
//  My_gc-plate
//
//  Created by Studenti on 03/04/25.
//

import SwiftUI

struct RegisteringView: View {
    @Binding var isPresented: Bool
    @Binding var recognizedText: String
    @Binding var viewModel: ViewModel
    
    @State private var showError = false
    @State private var errorTitle = ""
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 5) {
                Text("Recognized Plate")
                    .font(.headline)
                    .foregroundColor(.gray)
                
                Text(recognizedText)
                    .font(.largeTitle)
                    .bold()
            }
            .padding()
            
            CustomButton(title: "Register car", icon: "checkmark.seal.fill", color: .green) {
                viewModel.registerCar(plate: recognizedText) { result in
                    handleResult(result, errorTitle: "Block operation failed")
                }
            }
            
            CustomButton(title: "Cancel", icon: "xmark.circle.fill", color: .blue) {
                isPresented = false
            }
        }
        .padding()
        .alert("Error", isPresented: $showError) {
            Button("OK") { isPresented = false }
        } message: {
            VStack {
                Text(errorTitle).font(.headline)
                Text(errorMessage)
            }
        }
    }
    
    private func handleResult(_ result: Result<String, Error>, errorTitle: String) {
        switch result {
        case .success(let message):
            print(message)
            viewModel.isRegistrationViewPresented = false
        case .failure(let error):
            isPresented = false
            self.errorTitle = errorTitle
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
}


