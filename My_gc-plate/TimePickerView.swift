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
                .labelsHidden() // Hide default label
            
            Button("Confirm") {
                // Save selectedTime to car.unblockTime
                setReleaseTime()
                // chiudere sheet e segnalare all'utente successo operazione
            }
            .padding()
            // .background(Color.blue)
            // .foregroundColor(.white)
            .cornerRadius(10)
        }
    }
    
    func setReleaseTime() {
        // set expire time
    }
}

