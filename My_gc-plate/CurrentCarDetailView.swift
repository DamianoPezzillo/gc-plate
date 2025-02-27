import SwiftUI

struct CurrentCarDetailView: View {
    @State var car: Car
    @State var viewModel: ViewModel
    
    // Formatta il release time se esiste
    var formattedReleaseTime: String? {
        if let releaseTime = car.blockingRelationship?.releaseTime {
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
                    InfoRow(label: "Status", value: car.status.rawValue)
                }
                
                // Se la macchina è un bloccante
                if car.status == .parked_blocker {
                    if let blockingRelationship = car.blockingRelationship {
                        Section(header: Text("Blocked car details")) {
                            InfoRow(label: "Blocked car's Plate", value: blockingRelationship.blockedCar)
                            if let releaseTime = formattedReleaseTime {
                                InfoRow(label: "Release Time", value: releaseTime)
                            }
                        }
                    }
                }
                
                // Se la macchina è bloccata
                if car.status == .parked_blocked {
                    if let blockingRelationship = car.blockingRelationship {
                        Section(header: Text("Blocker car details")) {
                            InfoRow(label: "Blocker's Plate", value: blockingRelationship.blockerCar)
                            if let releaseTime = formattedReleaseTime {
                                InfoRow(label: "Release Time", value: releaseTime)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity) // Imposta un'altezza massima per la view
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
