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
                            Text("Status: \(currentCar.status.rawValue) and \(currentCar.parkStatus.rawValue)")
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
                        }
                    
                    if currentCar.parkStatus == .blocker || currentCar.parkStatus == .blocked{
                        //&& immediate relase
                        //Immediate Release section
                        VStack(spacing: 10) {
                            Text(currentCar.parkStatus == .blocker ? "The blocked car requested immediate release" : "The blocker car was notified of the release request")
                                .font(.title2)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .bold()
                            
                            //Text(viewModel.countdownText)
                            //  .font(.largeTitle)
                            //  .bold()
                            
                            if (currentCar.parkStatus == .blocker) {
                                Text("Release the car as soon as possible or police will be called.")
                                    .font(.title3)
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal)
                            }
                            
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(currentCar.parkStatus == .blocker ? Color.red : Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                        .onAppear {
                            // viewModel.startCountdown()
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
}

#Preview {
    ContentView()
}
