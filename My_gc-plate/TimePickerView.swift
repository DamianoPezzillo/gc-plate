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
    
            Text("")
                .padding()
            
            DatePicker("Select Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden() // Hide default label
            
            Button("Confirm") {
                // Save selectedTime to car.unblockTime
                setReleaseTime()
                viewModel.isTimePickerPresented = false
                // chiudere sheet e segnalare all'utente successo operazione
            }
            .frame(width: 250, height: 30)
            .padding(10)
            .font(.title3)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
            
            Text("")
                .padding()
        }
    }
    
    func setReleaseTime() {
        /*
         guard var car = viewModel.currentCar, var relationship = car.blockingRelationship else {
         return
         }
         
         relationship.releaseTime = selectedTime
         car.blockingRelationship = relationship
         viewModel.currentCar = car // Aggiorna la variabile in ViewModel per notificare il cambiamento
         
         viewModel.isTimePickerPresented = false // Chiudi il TimePicker
         */
        if let currentCar = viewModel.currentCar {
            if let index = viewModel.myCars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                viewModel.myCars?[index].blockingRelationship?.releaseTime = selectedTime
                
                // ⚡️ Forziamo l'aggiornamento della UI creando una nuova istanza di currentCar
                viewModel.currentCar = Car(
                    plate: viewModel.myCars?[index].plate ?? "",
                    status: viewModel.myCars?[index].status ?? .free,
                    blockingRelationship: viewModel.myCars?[index].blockingRelationship
                )
                
            }
        }
    }
}

