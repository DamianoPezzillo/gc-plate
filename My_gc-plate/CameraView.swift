//
//  CameraView.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import SwiftUI

struct CameraView: View {
    
    @Binding var isPresented: Bool
    @Binding var recognizedText: String
    
    @Binding var image: CGImage?
    
    let cameraManager = CameraManager()
    
    var body: some View {
        GeometryReader { geometry in
            if let image = image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width,
                           height: geometry.size.height)
            } else {
                ContentUnavailableView("Loading camera feed", systemImage: "camera.viewfinder")
                                        .frame(width: geometry.size.width,
                           height: geometry.size.height)
            }
        }
        .onDisappear {
            cameraManager.stopSession()
        }
    }
}


