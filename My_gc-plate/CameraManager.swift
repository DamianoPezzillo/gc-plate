//
//  CameraManager.swift
//  NewGC
//
//  Created by Stefano Zeppieri on 10/12/24.
//

import AVFoundation
import CoreImage
import UIKit

class CameraManager: NSObject {
    
    private let captureSession = AVCaptureSession()
    private var deviceInput: AVCaptureDeviceInput?
    private var videoOutput: AVCaptureVideoDataOutput?
    private let systemPreferredCamera = AVCaptureDevice.default(for: .video)

    private let ciContext = CIContext()
    
    private var sessionQueue = DispatchQueue(label: "video.preview.session")
    
    private var addToPreviewStream: ((CGImage) -> Void)?
    
    lazy var previewStream: AsyncStream<CGImage> = {
        AsyncStream { continuation in
            addToPreviewStream = { cgImage in
                continuation.yield(cgImage)
            }
            // Close the stream when the object is deinitialized
            continuation.onTermination = { _ in
                self.addToPreviewStream = nil
            }
        }
    }()
    
    private var isAuthorized: Bool {
        get async {
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            
            // Determine if the user previously authorized camera access.
            var isAuthorized = status == .authorized
            
            // If the system hasn't determined the user's authorization status,
            // explicitly prompt them for approval.
            if status == .notDetermined {
                isAuthorized = await AVCaptureDevice.requestAccess(for: .video)
            }
            
            return isAuthorized
        }
    }
    // Attiva la telecamera anche all'apertura dell'app
    override init() {
        super.init()
        
        Task {
            print("attivando camera da cameraManager")
            await configureSession()
            await startSession()
        }
        
    }
    
    private func configureSession() async {
        guard await isAuthorized,
              let systemPreferredCamera,
              let deviceInput = try? AVCaptureDeviceInput(device: systemPreferredCamera)
        else { return }
        
        captureSession.beginConfiguration()
        
        defer {
            self.captureSession.commitConfiguration()
        }
        
        let videoOutput = AVCaptureVideoDataOutput()
        
        videoOutput.setSampleBufferDelegate(self, queue: sessionQueue)

        guard captureSession.canAddInput(deviceInput) else {
            return
        }
        
        guard captureSession.canAddOutput(videoOutput) else {
            return
        }
        
        captureSession.addInput(deviceInput)
        captureSession.addOutput(videoOutput)
        
        self.videoOutput = videoOutput
    }
    
    
    private func startSession() async {
        guard await isAuthorized else { return }
        captureSession.startRunning()
        updateRotationAngle(to: .landscapeRight)
    }
    
    func stopSession() {
        if captureSession.isRunning {
            captureSession.stopRunning()
        }

        // Remove all inputs and outputs to release memory
        for input in captureSession.inputs {
            captureSession.removeInput(input)
        }
        for output in captureSession.outputs {
            captureSession.removeOutput(output)
        }

        // Release references
        videoOutput?.setSampleBufferDelegate(nil, queue: nil)
        videoOutput = nil
        deviceInput = nil
        sessionQueue = DispatchQueue(label: "video.preview.session") // Reset queue
    }

    
    func updateRotationAngle(to orientation: UIDeviceOrientation) {
        guard let connection = videoOutput?.connection(with: .video) else {
            print("No video connection available.")
            return
        }
        
        switch orientation {
        case .portrait:
            connection.videoRotationAngle = 0
        case .portraitUpsideDown:
            connection.videoRotationAngle = 180
        case .landscapeLeft:
            connection.videoRotationAngle = 270 // Device orientation is inverse of video rotation
        case .landscapeRight:
            connection.videoRotationAngle = 90 // Device orientation is inverse of video rotation
        default:
            break
        }
    }

}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let currentFrame = sampleBuffer.toCGImage(using: ciContext) else {
            print("Can't translate to CGImage")
            return
        }
        addToPreviewStream?(currentFrame)
    }
    
}


extension CMSampleBuffer {
    func toCGImage(using context: CIContext) -> CGImage? {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(self) else { return nil }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        return ciImage.toCGImage(using: context)
    }
}

extension CIImage {
    func toCGImage(using context: CIContext) -> CGImage? {
        return context.createCGImage(self, from: self.extent)
    }
}
