//
//  TimePickerView.swift
//  My_gc-plate
//
//  Created by Studenti on 14/02/25.
//

import Foundation
import SwiftUI

struct TimePickerView: View {
    @State private var selectedTime = Date()
    @State var viewModel : ViewModel
    @State private var alertTitle : String = ""
    @State private var alertMessage : String = ""
    @State private var showAlert = false
    
    var body: some View {
        VStack {
            DatePicker("Select Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden() // Nasconde l'etichetta predefinita
            
            Button("Confirm") {
                viewModel.setReleaseTime(releaseTime: selectedTime) { result in
                    switch result {
                    case .success(let message):
                        self.alertTitle = "Success"
                        self.alertMessage = message
                    case .failure(let error):
                        self.alertTitle = "Error"
                        self.alertMessage = error.localizedDescription
                        print(error.localizedDescription)
                    }
                    self.showAlert = true
                }
                viewModel.isTimePickerPresented = false
            }
            .frame(maxWidth: 115, minHeight: 35) // Imposta una larghezza massima
            .padding(10)
            .font(.title3)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text(alertTitle), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }

    }

}

