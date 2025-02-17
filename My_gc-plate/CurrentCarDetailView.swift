//
//  CurrentCarDetailView.swift
//  My_gc-plate
//
//  Created by Studenti on 10/02/25.
//

import SwiftUI

struct CurrentCarDetailView: View {
    var car: Car
    @State var viewModel: ViewModel
    // Precompute the formatted time for use in the view
    var formattedReleaseTime: String {
        let releaseTime = Date(timeIntervalSince1970: 1676482800) // Hardcoded date (e.g., Feb 17, 2023, 10:00 AM UTC)
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: releaseTime)
    }
    
    var body: some View {
        List {
            Section(header: Text("Car Details")) {
                InfoRow(label: "Plate", value: car.plate)
                InfoRow(label: "Status", value: car.status.rawValue)
                InfoRow(label: "Park Status", value: car.parkStatus.rawValue)
            }
            
            // Blocked car Section
            if car.parkStatus == .blocker {
                let blocked = "debug_blocked"
                Section(header: Text("Blocked car details")) {
                    InfoRow(label: "Blocked car's Plate", value: blocked)
                    // if the blocked car set an release time
                    InfoRow(label: "Release time", value: formattedReleaseTime)
                    
                }
            }
            
            // Blocker Section
            if car.parkStatus == .blocked {
                let blocker = "debug_blocker"
                Section(header: Text("Blocker details")) {
                    InfoRow(label: "Blocker's Plate", value: blocker)
                    InfoRow(label: "Release Time", value: formattedReleaseTime)
                    
                    Button(action: {
                        viewModel.isTimePickerPresented = true
                        // viewModel.informBlockerOfReleaseTime(blocker)
                    }) {
                        Text("Set Release Time")
                            .frame(maxWidth: .infinity)
                            // .padding()
                            // .background(Color.orange)
                            // .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    
                    Button(action: {
                        // viewModel.requestImmediateRelease(from: blocker)
                    }) {
                        Text("Request Immediate Release")
                            .frame(maxWidth: .infinity)
                            // .padding()
                            // .background(Color.red)
                            .foregroundColor(.red)
                            .cornerRadius(10)
                    }
                    
                    
                    
                }
            }
            
            // Park/Unpark Button
            Section {
                Button(action: {
                    if car.status == .traveling {
                       // viewModel.parkCar()
                    } else {
                       // viewModel.unparkCar()
                    }
                }) {
                    Text(car.status == .traveling ? "🅿️ Park Car" : "❌ 🅿️ Unpark Car")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            }
            .listRowBackground(Color(.systemGroupedBackground))
        }
        .sheet(isPresented: $viewModel.isTimePickerPresented) {
            TimePickerView(viewModel: viewModel)
                .presentationDetents([.fraction(0.43)])
        }
    }
}

// Helper View for Info Rows
struct InfoRow: View {
    var label: String
    var value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .bold()
        }
    }
}
