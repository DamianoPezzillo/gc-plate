//
//  ContentView.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = ViewModel.shared
    
    // Variabili per l'alert
    @State private var alertTitle: String = ""
    @State private var alertMessage: String = ""
    @State private var showAlert: Bool = false

    var body: some View {
        VStack(spacing: 20) {
            
            // Current car section
            if let currentCar = viewModel.user.currentCar {
                VStack {
                    Text("🚗 Current Car")
                        .font(.title2)
                        .bold()
                    
                    Button(action: {
                        viewModel.isCurrentCarViewPresented = true
                    }) {
                        VStack {
                            Text("Plate: \(currentCar.plate)")
                                .font(.headline)
                            
                            Text("Status: \(getStatusText(status: currentCar.status))")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(10)
                    }
                    .sheet(isPresented: $viewModel.isCurrentCarViewPresented) {
                        CurrentCarDetailView(car: currentCar, viewModel: viewModel)
                            .presentationDetents([.fraction(viewModel.user.currentCar?.status == .free ? 0.20 : 0.40)])
                    }
                    
                    // Notifica richiesta di rilascio (lato bloccato)
                    if currentCar.status == .parked_blocked && currentCar.askedRelease {
                        Text("✅ Release request sent successfully!")
                            .foregroundColor(.green)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.green.opacity(0.2))
                            .cornerRadius(10)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.center)
                    }
                    
                    //Notifica richiesta rilascio (lato bloccante)
                    if currentCar.status == .parked_blocker && currentCar.blockingAskedRelease {
                        Text("⚠️ The blocked car requested immediate release!")
                            .foregroundColor(.orange)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.orange.opacity(0.2))
                            .cornerRadius(10)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.center)
                    }
                    
                    // Notifica settating del release time (lato bloccato)
                    if (currentCar.status == .parked_blocked && currentCar.releaseTime != nil) {
                        VStack {
                            Text("✅ Release Time Set!")
                                .bold()
                                .foregroundColor(.green)
                            Text("The car will be released by: \(viewModel.formattedDate(currentCar.releaseTime!))")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.green.opacity(0.2))
                        .cornerRadius(10)
                    }
                    
                    // Notifica settating del release time (lato bloccante)
                    if (currentCar.status == .parked_blocker && currentCar.blockingReleaseTime != nil) {
                        VStack {
                            Text("⚠️ Blocked car has set a Release Time")
                                .bold()
                                .foregroundColor(.orange)
                            Text("The car must be released by: \(viewModel.formattedDate(currentCar.blockingReleaseTime!))")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.green.opacity(0.2))
                        .cornerRadius(10)
                    }
                   
                    // Blocker car options section
                    if currentCar.status == .parked_blocker {
                        // Unpark button section
                        Button(action: {
                            viewModel.unparkCar { result in
                                switch result {
                                case .success(let message):
                                    print(message)
                                case .failure(let error):
                                    self.alertTitle = "Error"
                                    self.alertMessage = error.localizedDescription
                                    print(error.localizedDescription)
                                    self.showAlert = true
                                }
                                
                            }
                        }) {
                            Text("Unpark car")
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                        }
                    }
                    
                    // Blocked car options section
                    if currentCar.status == .parked_blocked {
                        
                        // ReleaseTime setter button section
                        Button(action: {
                            viewModel.isTimePickerPresented = true
                        }) {
                            Text("Set Release Time")
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                        }
                        .sheet(isPresented: $viewModel.isTimePickerPresented) {
                            TimePickerView(viewModel: viewModel)
                                .presentationDetents([.fraction(0.45)])
                        }
                        
                        // RequestRelease button section
                        Button(action: {
                            viewModel.requestRelease { result in
                                switch result {
                                case .success(let message):
                                    print(message)
                                case .failure(let error):
                                    self.alertTitle = "Error"
                                    self.alertMessage = error.localizedDescription
                                    print(error.localizedDescription)
                                    self.showAlert = true
                                }
                                
                            }
                        }) {
                            Text(currentCar.askedRelease == true ? "Cancel Release Request" : "Request Immediate Release")
                                .padding()
                                .frame(maxWidth: .infinity)
                                .foregroundColor(.red)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                        }
                    }
                }
                .padding()
            }
            
            // My Cars Section
            VStack(spacing: 10) {
                Text("🚙 My Cars")
                    .font(.title2)
                    .bold()
                if let cars = viewModel.user.cars {
                    List(0...cars.count, id: \.self) { index in
                        if index < cars.count {
                            let car = cars[index]
                            Button(action: {
                                viewModel.setCurrentCar(plate: car.plate) { result in
                                    switch result {
                                    case .success(let message):
                                        print(message)
                                    case .failure(let error):
                                        self.alertTitle = "Error"
                                        self.alertMessage = error.localizedDescription
                                        print(error.localizedDescription)
                                        self.showAlert = true
                                    }
                                }
                            }) {
                                HStack {
                                    Text(car.plate)
                                    Spacer()
                                    if viewModel.user.currentCar?.plate == car.plate {
                                        Text("✔️ Selected")
                                            .foregroundColor(.green)
                                    }
                                    Spacer()
                                    Button(action: {
                                        viewModel.deleteCar(car: car) { result in
                                            switch result {
                                            case .success(let message):
                                                print(message)
                                            case .failure(let error):
                                                self.alertTitle = "Error"
                                                self.alertMessage = error.localizedDescription
                                                print(error.localizedDescription)
                                                self.showAlert = true
                                            }
                                        }
                                    }) {
                                        Image(systemName: "trash")
                                            .foregroundColor(.red)
                                    }
                                }
                            }
                        } else {
                            // **Bottone "Add Car" come ultimo elemento della lista**
                            Button(action: {
                                viewModel.isAddingCar = true
                                viewModel.isCameraViewPresented = true
                                Task {
                                    await viewModel.handleCameraPreviews()
                                }
                            }) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.blue)
                                    Text("Add Car")
                                        .foregroundColor(.blue)
                                }
                                .frame(maxWidth: .infinity, maxHeight: .leastNormalMagnitude)
                                .padding()
                            }
                            .sheet(isPresented: $viewModel.isRegistrationViewPresented) {
                                RegisteringView(isPresented: $viewModel.isRegistrationViewPresented, recognizedText: $viewModel.recognizedText, viewModel: $viewModel)
                                    .presentationDetents([.fraction(0.50)])
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(10)
                }
                
            }

            // Report Block Button (ex Open Camera)
            CustomButton(title: "Report Block", icon: "exclamationmark.triangle.fill", color: .blue) {
                            viewModel.isAddingCar = false
                            viewModel.isCameraViewPresented = true
                            Task {
                                await viewModel.handleCameraPreviews()
                            }
                        }
            .sheet(isPresented: $viewModel.isCameraViewPresented) {
                CameraView(isPresented: $viewModel.isCameraViewPresented, recognizedText: $viewModel.recognizedText, image: $viewModel.currentFrame)
            }
            .sheet(isPresented: $viewModel.isBlockViewPresented) {
                BlockView(isPresented: $viewModel.isBlockViewPresented, recognizedText: $viewModel.recognizedText, viewModel: $viewModel)
                    .presentationDetents([.fraction(0.50)])
            }
        }
        .padding()
        .alert(isPresented: $showAlert) {
            Alert(title: Text(alertTitle), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
    }
    
    func getStatusText(status: CarStatus) -> String {
        switch status {
        case .free:
            return "free to go"
        case .parked_blocked:
            return "blocked by a car"
        case .parked_blocker:
            return "blocking a car"
        }
    }
    
}

#Preview {
    ContentView()
}
