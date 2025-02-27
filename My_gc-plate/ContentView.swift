//
//  ContentView.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = ViewModel()

    var body: some View {
        VStack(spacing: 20) {
            
            // Current car section
            if let currentCar = viewModel.currentCar {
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
                            Text("Status: \(currentCar.status.rawValue)")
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
                            .presentationDetents([.fraction(viewModel.currentCar?.status == .free ? 0.20 : 0.40)])
                        }
                    
                    // Notifica richiesta di rilascio
                    if let blockingInfo = currentCar.blockingRelationship, blockingInfo.askedRelease {
                        Text(currentCar.status == .parked_blocked ? "✅ Release request sent successfully!" : "⚠️ The blocked car requested immediate release!")
                            .foregroundColor(currentCar.status == .parked_blocked ? .green : .orange)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(currentCar.status == .parked_blocked ? Color.green.opacity(0.2) : Color.orange.opacity(0.2))
                            .cornerRadius(10)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.center)
                    }
                    
                    // ✅ Notifica di successo dopo aver settato un release time
                    if let releaseTime = currentCar.blockingRelationship?.releaseTime {
                        VStack {
                            Text("✅ Release Time Set!")
                                .bold()
                                .foregroundColor(.green)
                            Text("The car will be released by: \(formattedDate(releaseTime))")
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
                          // unpark action
                        }) {
                            Text("Unpark car")
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.gray.opacity(0.2))
                                // .foregroundColor(.white)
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
                                // .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                        .sheet(isPresented: $viewModel.isTimePickerPresented) {
                            TimePickerView(viewModel: viewModel)
                                .presentationDetents([.fraction(0.45)])
                        }
                        
                        // RequestRelease button section
                        Button(action: {
                                        // Cambia stato della richiesta di rilascio
                                        if let index = viewModel.myCars?.firstIndex(where: { $0.plate == currentCar.plate }) {
                                            viewModel.myCars?[index].blockingRelationship?.askedRelease.toggle()
                                            
                                            // ⚡️ Forziamo l'aggiornamento della UI creando una nuova istanza di currentCar
                                                    viewModel.currentCar = Car(
                                                        plate: viewModel.myCars?[index].plate ?? "",
                                                        status: viewModel.myCars?[index].status ?? .free,
                                                        blockingRelationship: viewModel.myCars?[index].blockingRelationship
                                                    )
                                        }
                                    }) {
                                        Text(currentCar.blockingRelationship?.askedRelease == true ? "Cancel Release Request" : "Request Immediate Release")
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
            VStack() {
                Text("🚙 My Cars")
                    .font(.title2)
                    .bold()

                List(viewModel.myCars ?? []) { car in
                    Button(action: {
                        viewModel.currentCar = car
                    }) {
                        HStack {
                            Text(car.plate)
                            Spacer()
                            if viewModel.currentCar?.plate == car.plate {
                                Text("✔️ Selected")
                                    .foregroundColor(.green)
                            }
                            Spacer()
                            Button(action: {
                                // remove car from myCars array
                                        }) {
                                            Image(systemName: "trash")
                                                .foregroundColor(.red)
                                        }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(10)
            }
            
            
             
            // Camera Button
            Button(action: {
                viewModel.isCameraViewPresented = true
                Task {
                    await viewModel.handleCameraPreviews()
                }
            }) {
                Text("📸 Open Camera")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .sheet(isPresented: $viewModel.isCameraViewPresented) {
                CameraView(isPresented: $viewModel.isCameraViewPresented, recognizedText: $viewModel.recognizedText, image: $viewModel.currentFrame)
            }
            .sheet(isPresented: $viewModel.isSelectionViewPresented) {
                SelectionOptionsView(isPresented: $viewModel.isSelectionViewPresented, recognizedText: $viewModel.recognizedText)
            }
        }
        .padding()

    }
    
    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm a"  // Mostra solo ora e minuti
        return formatter.string(from: date)
    }
    
}

#Preview {
    ContentView()
}
