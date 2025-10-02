import SwiftUI

struct ContentView: View {
    @State private var isConnected = false
    @State private var statusMessage = "Not connected"
    @State private var receivedMessage = ""
    
    let manager = BluetoothManager()
    
    var body: some View {
        VStack(spacing: 30) {
            Text("micro:bit Controller")
                .font(.largeTitle)
                .bold()
            
            Image(systemName: isConnected ? "antenna.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
                .font(.system(size: 60))
                .foregroundColor(isConnected ? .blue : .gray)
            
            Text(statusMessage)
                .multilineTextAlignment(.center)
                .padding()
            
            if !receivedMessage.isEmpty {
                Text("Received: \(receivedMessage)")
                    .font(.headline)
                    .foregroundColor(.green)
            }
            
            if isConnected {
                Button("Disconnect") {
                    manager.disconnect()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            } else {
                Button("Connect to micro:bit") {
                    manager.startScanning()
                }
                .buttonStyle(.borderedProminent)
            }
            
            Spacer()
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Instructions:")
                    .font(.headline)
                Text("• Button A → Play Sonatina")
                Text("• Button B → Play Lunar Eclipse")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
        .padding()
        .onAppear {
            manager.onUpdate = {
                DispatchQueue.main.async {
                    self.isConnected = manager.isConnected
                    self.statusMessage = manager.statusMessage
                    self.receivedMessage = manager.receivedMessage
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
