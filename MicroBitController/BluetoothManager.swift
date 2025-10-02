import Foundation
import CoreBluetooth
import AudioToolbox
import UIKit

class BluetoothManager: NSObject {
    private var connectionTimer: Timer?
    var isConnected = false
    var statusMessage = "Not connected"
    var receivedMessage = ""
    var onUpdate: (() -> Void)?
    
    private var centralManager: CBCentralManager! //CBCentralManager is main class for bluetooth service
    private var microbitPeripheral: CBPeripheral?
    
    let uartServiceUUID = CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    let uartRXCharUUID = CBUUID(string: "6E400002-B5A3-F393-E0A9-E50E24DCCA9E")
    
    override init() {   // initialize the NSObject instance BluetoothManager
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    // continue from here after lunch
    
    func startScanning() {
        statusMessage = "Scanning..."
        onUpdate?()
        centralManager.scanForPeripherals(withServices: nil, options: nil)
    }
    
    func disconnect() {
        if let peripheral = microbitPeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
    }
}

extension BluetoothManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            statusMessage = "Ready"
        } else {
            statusMessage = "Enable Bluetooth"
        }
        onUpdate?()
    }
    
    
    // discover microbit using keywords in name and connect to the first microbit found
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        if let name = peripheral.name, name.contains("BBC") || name.contains("micro") {
            statusMessage = "Connecting..."
            onUpdate?()
            microbitPeripheral = peripheral
            peripheral.delegate = self
            central.stopScan()
            central.connect(peripheral, options: nil)
            startConnectionTimeout()  // Add this line
        }
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connectionTimer?.invalidate()  // Add this line
        statusMessage = "Connected"
        isConnected = true
        onUpdate?()
        peripheral.discoverServices([uartServiceUUID])
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        statusMessage = "Disconnected"
        isConnected = false
        onUpdate?()
    }
    // 1. Handle connection failures
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        statusMessage = "Connection failed"
        if let error = error {
            print("Connection error: \(error.localizedDescription)")
        }
        isConnected = false
        microbitPeripheral = nil
        onUpdate?()
        
        // Optional: Retry after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.startScanning()
        }
    }
    // continue from here, Oct 2
    // 2. Add a connection timeout
    func startConnectionTimeout() {
        connectionTimer?.invalidate()
        connectionTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: false) { [weak self] _ in
            guard let self = self, !self.isConnected else { return }
            self.statusMessage = "Connection timeout"
            self.onUpdate?()
            if let peripheral = self.microbitPeripheral {
                self.centralManager.cancelPeripheralConnection(peripheral)
            }
            self.microbitPeripheral = nil
        }
    }
}

// continue from here after snack, Oct 2
extension BluetoothManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)    // nil is assigned to CBUUID, so it search all available services
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }
        for characteristic in characteristics {
            if characteristic.uuid == uartRXCharUUID {
                peripheral.setNotifyValue(true, for: characteristic)
                statusMessage = "Ready!"
                onUpdate?()
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value,
              let message = String(data: data, encoding: .utf8) else { return }
        
        let clean = message.trimmingCharacters(in: .whitespacesAndNewlines)
        receivedMessage = clean
        onUpdate?()
        
        if clean.contains("PLAY_MUSIC") {
            if let url = URL(string: "https://www.youtube.com/watch?v=mjzitV8KvZE&list=RDmjzitV8KvZE&start_radio=1") {
                UIApplication.shared.open(url)
            }
        } else if clean.contains("OPEN_YOUTUBE") {
            if let url = URL(string: "https://youtu.be/Sb_H-7O_Spg") {
                UIApplication.shared.open(url)
            }
        }
    }
}
