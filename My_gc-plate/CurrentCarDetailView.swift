//
//  CurrentCarDetailView.swift
//  My_gc-plate
//
//  Created by Studenti on 10/02/25.
//

import Foundation
import SwiftUI

struct CurrentCarDetailView: View {
    var car: Car
    var viewModel: ViewModel
    
    var body: some View {
        VStack(spacing: 20) {
            Text("🚗 Car Details")
                .font(.title)
                .bold()
            
            Text("Plate: \(car.plate)")
                .font(.headline)
            
            Text("Status: \(car.status.rawValue)")
            
            Text("Park status: \(car.parkStatus.rawValue)")
            
            // Chat Button (if car is blocked)
            if car.status == .parked && car.parkStatus == .blocked {
                Button(action: {
                    // viewModel.openChat(with: car)
                }) {
                    Text("💬 Chat with Blocker")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            }
            
            Spacer()
        }
        .padding()
    }
}
