import SwiftUI

struct BlockView: View {
    @Binding var isPresented: Bool
    @Binding var recognizedText: String
    @Binding var viewModel: ViewModel
    
    @State private var showError = false
    @State private var errorTitle = ""
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 5) {
                Text("Recognized Plate")
                    .font(.headline)
                    .foregroundColor(.gray)
                
                Text(recognizedText)
                    .font(.largeTitle)
                    .bold()
            }
            .padding()
            
            Text("What is the role of this car?")
                .font(.title2)
                .bold()
                .padding(.bottom, 10)
            
            CustomButton(title: "Blocked", icon: "hand.raised.fill", color: .red) {
                viewModel.blockCar(blocked: recognizedText) { result in
                    handleResult(result, errorTitle: "Block operation failed")
                }
                
            }
            
            CustomButton(title: "Blocker", icon: "exclamationmark.triangle.fill", color: .orange) {
                viewModel.reportBlock(blocker: recognizedText) { result in
                    handleResult(result, errorTitle: "Block report failed")
                }

            }
            
        }
        .padding()
        .alert("Error", isPresented: $showError) {
            Button("OK") { isPresented = false }
        } message: {
            VStack {
                Text(errorTitle).font(.headline)
                Text(errorMessage)
            }
        }
    }
    
    private func handleResult(_ result: Result<String, Error>, errorTitle: String) {
        switch result {
        case .success(let message):
            print(message)
            viewModel.isBlockViewPresented = false
        case .failure(let error):
            self.errorTitle = errorTitle
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
}

// Custom button component
struct CustomButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(color)
            .foregroundColor(.white)
            .cornerRadius(12)
            .shadow(radius: 2)
        }
    }
}
