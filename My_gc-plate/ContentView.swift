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
        VStack {
            Button("Open Camera") {
                viewModel.isCameraViewPresented = true
            }
            .sheet(isPresented: $viewModel.isCameraViewPresented) {
                CameraView(isPresented: $viewModel.isCameraViewPresented, recognizedText: $viewModel.recognizedText, image: $viewModel.currentFrame)
            }

            Spacer()

            Text(viewModel.recognizedText)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
