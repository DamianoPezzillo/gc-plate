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
    
    var body: some View {
        VStack {
            DatePicker("Select Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden() // Nasconde l'etichetta predefinita
            
            Button("Confirm") {
                setReleaseTime()
                viewModel.isTimePickerPresented = false
            }
            .frame(maxWidth: 115, minHeight: 35) // Imposta una larghezza massima
            .padding(10)
            .font(.title3)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
        }

    }
    
    func setReleaseTime() {
        
        if let currentCar = viewModel.currentCar {
            if let index = viewModel.myCars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                viewModel.setReleaseTime(releaseTime: selectedTime)
                /*
                viewModel.myCars?[index].blockingRelationship?.releaseTime = selectedTime
                
                // ⚡️ Forziamo l'aggiornamento della UI creando una nuova istanza di currentCar
                viewModel.currentCar = Car(
                    plate: viewModel.myCars?[index].plate ?? "",
                    status: viewModel.myCars?[index].status ?? .free,
                    blockingRelationship: viewModel.myCars?[index].blockingRelationship
                )
                 */
                
            }
        }
    }
}

