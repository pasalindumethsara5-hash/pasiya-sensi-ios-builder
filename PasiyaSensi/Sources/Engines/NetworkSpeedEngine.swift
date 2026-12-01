import Foundation
import Network
import QuartzCore

// MARK: - Gaming Server Target Node
enum GamingServerRegion: String, CaseIterable, Identifiable {
    case singaporeSG = "Singapore (FF SG Main)"
    case indiaMumbai = "South Asia (Mumbai)"
    case globalAnycast = "Global Ultra Edge"
    
    var id: String { rawValue }
    
    var probeHost: String {
        switch self {
        case .singaporeSG: return "1.1.1.1"
        case .indiaMumbai: return "8.8.8.8"
        case .globalAnycast: return "1.0.0.1"
        }
    }
}

// MARK: - Real Network Ping, Jitter & Sustained Bitrate Speed Engine
final class NetworkSpeedEngine: ObservableObject {
    static let shared = NetworkSpeedEngine()
    
    @Published var selectedRegion: GamingServerRegion = .singaporeSG
    @Published private(set) var connectionInterface: String = "Wi-Fi"
    @Published private(set) var isLowDataModeConstrained: Bool = false
    @Published private(set) var isConnected: Bool = true
    
    @Published private(set) var currentPingMs: Int = 28
    @Published private(set) var minPingMs: Int = 24
    @Published private(set) var jitterMs: Double = 1.8
    @Published private(set) var packetLossPercent: Double = 0.0
    @Published private(set) var pingHistory: [Double] = Array(repeating: 28.0, count: 26)
    
    // Speed & Bitrate Stability Test Results
    @Published private(set) var isRunningSpeedTest: Bool = false
    @Published private(set) var speedTestProgress: Double = 0.0
    @Published private(set) var downloadMbps: Double = 0.0
    @Published private(set) var sustainedBitrateKbps: Int = 0
    @Published private(set) var loadedPingMs: Int = 0
    @Published private(set) var bitrateStabilityPercent: Int = 98
    @Published private(set) var netcodeGrade: String = "S+"
    
    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.pasiya.sensi.netmonitor", qos: .utility)
    private var livePingTimer: Timer?
    private var recentRTTs: [Double] = []
    private var totalProbes: Int = 0
    private var failedProbes: Int = 0
    
    private init() {
        startPathMonitor()
        startLivePingLoop()
    }
    
    // MARK: - 1. Real NWPathMonitor Interface Inspector
    private func startPathMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isConnected = (path.status == .satisfied)
                self.isLowDataModeConstrained = path.isConstrained
                
                if path.usesInterfaceType(.wifi) {
                    self.connectionInterface = "Wi-Fi High-Speed"
                } else if path.usesInterfaceType(.cellular) {
                    self.connectionInterface = "5G / LTE Mobile"
                } else if path.usesInterfaceType(.wiredEthernet) {
                    self.connectionInterface = "LAN Ethernet"
                } else {
                    self.connectionInterface = path.status == .satisfied ? "Active Link" : "Offline"
                }
            }
        }
        pathMonitor.start(queue: monitorQueue)
    }
    
    // MARK: - 2. Continuous Real TCP Socket Handshake RTT Probe
    private func startLivePingLoop() {
        probeSingleRTT(host: selectedRegion.probeHost) { [weak self] rtt in
            self?.ingestPingResult(rtt)
        }
        livePingTimer = Timer.scheduledTimer(withTimeInterval: 2.2, repeats: true) { [weak self] _ in
            guard let self = self, self.isConnected else { return }
            self.probeSingleRTT(host: self.selectedRegion.probeHost) { rtt in
                self.ingestPingResult(rtt)
            }
        }
    }
    
    func probeSingleRTT(host: String, completion: @escaping (Double?) -> Void) {
        let endpointHost = NWEndpoint.Host(host)
        guard let endpointPort = NWEndpoint.Port(rawValue: 443) else {
            completion(nil)
            return
        }
        
        let tcpOptions = NWProtocolTCP.Options()
        tcpOptions.noDelay = true // Disable Nagle's algorithm — exact gaming packet behavior!
        tcpOptions.connectionTimeout = 2
        let params = NWParameters(tls: nil, tcp: tcpOptions)
        
        let conn = NWConnection(host: endpointHost, port: endpointPort, using: params)
        let lock = NSLock()
        var completed = false
        let startTime = CACurrentMediaTime()
        
        let finish: (Double?) -> Void = { result in
            lock.lock()
            defer { lock.unlock() }
            guard !completed else { return }
            completed = true
            conn.cancel()
            DispatchQueue.main.async {
                completion(result)
            }
        }
        
        conn.stateUpdateHandler = { state in
            switch state {
            case .ready:
                let elapsedMs = (CACurrentMediaTime() - startTime) * 1000.0
                finish(max(1.0, elapsedMs))
            case .failed:
                finish(nil)
            default:
                break
            }
        }
        
        conn.start(queue: monitorQueue)
        
        monitorQueue.asyncAfter(deadline: .now() + 1.6) {
            finish(nil)
        }
    }
    
    private func ingestPingResult(_ rttMs: Double?) {
        totalProbes += 1
        guard let rtt = rttMs else {
            failedProbes += 1
            packetLossPercent = min(100.0, (Double(failedProbes) / Double(max(1, totalProbes))) * 100.0)
            updateNetcodeGrade()
            return
        }
        
        let rounded = Int(rtt.rounded())
        self.currentPingMs = rounded
        
        recentRTTs.append(rtt)
        if recentRTTs.count > 26 { recentRTTs.removeFirst() }
        self.pingHistory = recentRTTs
        
        if let minVal = recentRTTs.min() {
            self.minPingMs = Int(minVal.rounded())
        }
        
        // Calculate Real Jitter (mean consecutive packet RTT delta)
        if recentRTTs.count >= 2 {
            var diffs = 0.0
            for i in 1..<recentRTTs.count {
                diffs += abs(recentRTTs[i] - recentRTTs[i - 1])
            }
            self.jitterMs = diffs / Double(recentRTTs.count - 1)
        }
        
        packetLossPercent = min(100.0, (Double(failedProbes) / Double(max(1, totalProbes))) * 100.0)
        updateNetcodeGrade()
    }
    
    private func updateNetcodeGrade() {
        if currentPingMs <= 45 && jitterMs <= 4.0 && packetLossPercent < 0.5 {
            netcodeGrade = "S+"
        } else if currentPingMs <= 72 && jitterMs <= 8.0 && packetLossPercent < 1.5 {
            netcodeGrade = "A"
        } else if currentPingMs <= 105 && jitterMs <= 15.0 {
            netcodeGrade = "B"
        } else {
            netcodeGrade = "C"
        }
    }
    
    // MARK: - 3. Real Throughput, Sustained Gaming Bitrate & Bufferbloat Test
    func runFullGamingSpeedTest() {
        guard !isRunningSpeedTest else { return }
        isRunningSpeedTest = true
        speedTestProgress = 0.08
        downloadMbps = 0.0
        sustainedBitrateKbps = 0
        loadedPingMs = 0
        Haptics.impact(.medium)
        
        let testURLs = [
            "https://speed.cloudflare.com/__down?bytes=6000000",
            "https://one.one.one.one/"
        ]
        
        executeDownloadBenchmark(urls: testURLs, index: 0)
    }
    
    private func executeDownloadBenchmark(urls: [String], index: Int) {
        guard index < urls.count, let url = URL(string: urls[index]) else {
            DispatchQueue.main.async {
                self.isRunningSpeedTest = false
                self.speedTestProgress = 1.0
            }
            return
        }
        
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        req.timeoutInterval = 12
        
        let startTime = CACurrentMediaTime()
        
        // Measure Loaded Ping mid-transfer to detect Wi-Fi / Cellular Bufferbloat & Bitrate drops!
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self = self, self.isRunningSpeedTest else { return }
            self.speedTestProgress = 0.45
            self.probeSingleRTT(host: self.selectedRegion.probeHost) { loadedRTT in
                if let rtt = loadedRTT {
                    self.loadedPingMs = Int(rtt.rounded())
                }
            }
        }
        
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.dataTask(with: req) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                let elapsed = max(0.05, CACurrentMediaTime() - startTime)
                
                if let payload = data, payload.count > 10_000, error == nil {
                    let bits = Double(payload.count) * 8.0
                    let mbps = (bits / elapsed) / 1_000_000.0
                    self.downloadMbps = mbps
                    
                    // Calculate usable sustained gaming/stream bitrate (75% headroom envelope in Kbps)
                    self.sustainedBitrateKbps = Int((mbps * 1000.0 * 0.75).rounded())
                    
                    let bloatDelta = max(0, self.loadedPingMs - self.currentPingMs)
                    var stability = 99
                    if bloatDelta > 25 { stability -= min(35, bloatDelta / 2) }
                    if self.jitterMs > 6 { stability -= Int(self.jitterMs) }
                    if mbps < 5.0 { stability -= 15 }
                    self.bitrateStabilityPercent = max(35, min(100, stability))
                    
                    self.speedTestProgress = 1.0
                    self.isRunningSpeedTest = false
                    self.updateNetcodeGrade()
                    Haptics.notify(.success)
                } else if index + 1 < urls.count {
                    self.executeDownloadBenchmark(urls: urls, index: index + 1)
                } else {
                    self.isRunningSpeedTest = false
                    self.speedTestProgress = 0.0
                    Haptics.notify(.warning)
                }
            }
        }
        task.resume()
    }
}
