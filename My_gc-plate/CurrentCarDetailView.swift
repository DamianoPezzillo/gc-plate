import SwiftUI

struct CurrentCarDetailView: View {
    @State var car: Car
    @State var viewModel: ViewModel
    
    // Formatta il release time se esiste
    var formattedReleaseTime: String? {
        if let releaseTime = car.releaseTime {
            let formatter = DateFormatter()
            formatter.dateFormat = "hh:mm a" // 12h format con AM/PM
            return formatter.string(from: releaseTime)
        }
        return nil
    }
    
    var body: some View {
        VStack {
            List {
                Section(header: Text("Car Details")) {
                    InfoRow(label: "Plate", value: car.plate)
                    InfoRow(label: "Status", value: getStatusText(status: car.status))
                }
                
                // Se la macchina è un bloccante
                if car.status == .parked_blocker {
                    
                    Section(header: Text("Blocked car details")) {
                        InfoRow(label: "Blocked car's Plate", value: car.blocking ?? "unknown")
                        if let releaseTime = formattedReleaseTime {
                            InfoRow(label: "Release Time", value: releaseTime)
                        }
                    }
                    
                }
                
                // Se la macchina è bloccata
                if car.status == .parked_blocked {
                    
                    Section(header: Text("Blocker car details")) {
                        InfoRow(label: "Blocker's Plate", value: "unknown")
                        if let releaseTime = formattedReleaseTime {
                            InfoRow(label: "Release Time", value: releaseTime)
                        }
                    }
                    
                }
            }
        }
        .frame(maxHeight: .infinity) // Imposta un'altezza massima per la view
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


// Helper View per le righe informative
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
