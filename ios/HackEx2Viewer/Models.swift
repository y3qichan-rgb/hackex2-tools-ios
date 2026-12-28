import Foundation

// Sync-viewer data model. Mirrors the Windows/Android collected shape.
// This app never collects: no accessibility, no OCR, no game input.

struct Player: Identifiable, Codable, Hashable {
    var id: String { name }
    var name: String
    var crewTag: String?
    var ip: String?
    var wallet: String?
    var level: Int?
    var reboot: Int = 0
    var rep: Int?
    var score: Int?
    var lifetime: Int?
    var fw: Int?
    var enc: Int?
    var device: Int?
    var network: Int?
    var hot: Int?
    var cryptoPerHour: Double?
    var expectedCrypto: Double?
    var peakHours: String?
    var lastReset: Date?
    var expectedBasis: String?
    var hourBars: [Double] = Array(repeating: 0, count: 24) // collection by hour
    var apps: [String: Int] = [:]     // owned: bypasser/cracker/proxy/antivirus/keygen/trace/spam/rootkit
    var status: [String: Int] = [:]   // deployed spam/rootkit (siphon display omitted)
    var missing: Bool = false
    var lastSeen: Date?
}

struct RankingRow: Identifiable, Codable, Hashable {
    var id: String { "\(period)-\(rank)-\(name)" }
    var period: String   // DEC 2026 / NOV 2026 / 3 MONTHS / REBOOT / CREW POWER
    var rank: Int
    var name: String
    var crewTag: String?
    var score: Int
    var reboot: Int?
    var isCrew: Bool = false
}

struct Crew: Identifiable, Codable, Hashable {
    var id: String { name }
    var name: String
    var tag: String?
    var srv: Int?
    var memberCount: Int?
    var members: [String] = []        // IP text as collected (masked stays masked)
    var chat: [ChatMessage] = []
}

struct ChatMessage: Identifiable, Codable, Hashable {
    var id: String { "\(ts)-\(sender)-\(body.hashValue)" }
    var ts: Date          // game clock is UTC; displayed in device local time
    var sender: String
    var role: String?
    var body: String
}

struct QueueItem: Identifiable, Codable, Hashable {
    var id: String { ip }
    var ip: String
    var state: String     // pending/done/skipped/not_found
    var order: Double = 0
}

struct Snapshot: Codable {
    var players: [Player] = []
    var rankings: [RankingRow] = []
    var crews: [Crew] = []
    var queue: [QueueItem] = []
    var spamDeployed: Int?
    var proxyExpires: Date?
    var feed: [String] = []
    var lastSynced: Date?
    var serverSeq: Int = 0
}

extension Snapshot {
    static var demo: Snapshot {
        var p = Player(name: "poseidon_11", crewTag: "POSE", ip: "203.0.113.7",
                       wallet: "a1b2…c3d4", level: 48, reboot: 1, rep: 12480,
                       score: 9214, lifetime: 24930, fw: 20, enc: 18, device: 22,
                       network: 19, hot: 7900, cryptoPerHour: 412,
                       expectedCrypto: 8412, peakHours: "21–24h",
                       lastReset: Date().addingTimeInterval(-5 * 3600),
                       expectedBasis: "Hot 7,900 observed 2h ago + inflow at 412/hr, ×0.9 transfer fee.",
                       apps: ["bypasser": 20, "cracker": 18, "proxy": 17],
                       status: ["spam": 15, "rootkit": 5])
        p.hourBars = [8,5,3,2,2,4,10,18,26,34,40,44,38,32,28,30,36,46,58,72,88,100,92,64]
        let others = [
            Player(name: "sinikaketeru", ip: "198.51.100.9", level: 44, fw: 18, enc: 17,
                   expectedCrypto: 6930),
            Player(name: "Arche", crewTag: "KTL", ip: "192.0.2.44", level: 51, fw: 22,
                   enc: 20, expectedCrypto: 5118),
            Player(name: "winter", crewTag: "DDSEC", ip: "192.0.2.45", level: 39, fw: 17,
                   enc: 16, expectedCrypto: 4802),
        ]
        return Snapshot(
            players: [p] + others,
            rankings: [
                RankingRow(period: "DEC 2026", rank: 335, name: "poseidon_11", score: 24930),
                RankingRow(period: "DEC 2026", rank: 336, name: "sinikaketeru", score: 24865),
                RankingRow(period: "DEC 2026", rank: 340, name: "Lovingweirdo", score: 24650),
                RankingRow(period: "DEC 2026", rank: 340, name: "Cryoses", score: 24650),
                RankingRow(period: "REBOOT", rank: 12, name: "poseidon_11", score: 24930, reboot: 1),
            ],
            crews: [Crew(name: "特務機関 NERV", tag: "NERV", srv: 14, memberCount: 29,
                         members: ["203.0.113.7", "xxx.xxx.xxx.12"],
                         chat: [ChatMessage(ts: Date().addingTimeInterval(-3600),
                                            sender: "203.0.113.7", role: "MEMBER",
                                            body: "demo message (fictional)")])],
            queue: [QueueItem(ip: "198.51.100.23", state: "pending", order: 1),
                    QueueItem(ip: "192.0.2.44", state: "pending", order: 2),
                    QueueItem(ip: "192.0.2.46", state: "not_found", order: 3)],
            spamDeployed: 54,
            proxyExpires: Date().addingTimeInterval(93 * 3600 + 34 * 60),
            feed: ["demo mode — set a server endpoint in Settings to sync"],
            lastSynced: nil)
    }
}
