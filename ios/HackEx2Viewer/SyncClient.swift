import Foundation

// Pull-only sync against the HackEx2 Tools server scaffold:
//   GET /sync/pull?since=<server_seq>&limit=500   Bearer, db:read
// Response: {"records":[envelope+server_seq],"server_seq":max,
//            "next_since":n,"has_more":bool}
// This app never pushes. The only outbound traffic is auth + pull.
enum SyncError: LocalizedError {
    case noEndpoint, noToken, http(Int), badResponse
    var errorDescription: String? {
        switch self {
        case .noEndpoint: return "No server endpoint set (Settings)."
        case .noToken: return "No sync token saved (Settings)."
        case .http(let code): return "Server returned HTTP \(code)."
        case .badResponse: return "Unexpected server response."
        }
    }
}

struct PullPage: Decodable {
    var records: [Envelope]
    var serverSeq: Int
    var nextSince: Int
    var hasMore: Bool
    enum CodingKeys: String, CodingKey {
        case records
        case serverSeq = "server_seq"
        case nextSince = "next_since"
        case hasMore = "has_more"
    }
}

struct Envelope: Decodable {
    var kind: String
    var screen: String?
    var entityKey: String?
    var tsMs: Int64?
    var record: [String: JSONValue]?
    enum CodingKeys: String, CodingKey {
        case kind, screen, record
        case entityKey = "entity_key"
        case tsMs = "ts_ms"
    }
}

enum JSONValue: Decodable {
    case string(String), number(Double), bool(Bool), null
    case array([JSONValue]), object([String: JSONValue])
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Double.self) { self = .number(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }
    var str: String? { if case .string(let s) = self { return s }; return nil }
    var int: Int? { if case .number(let n) = self { return Int(n) }; return nil }
    var dbl: Double? { if case .number(let n) = self { return n }; return nil }
}

@MainActor
final class AppState: ObservableObject {
    @Published var snapshot: Snapshot
    @Published var syncing = false
    @Published var syncMessage: String?
    @Published var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "theme") }
    }
    @Published var endpoint: String {
        didSet { UserDefaults.standard.set(endpoint, forKey: "endpoint") }
    }

    private let cache = Cache()
    var cacheBytes: Int64 { cache.sizeBytes }
    var isDemo: Bool { snapshot.lastSynced == nil }

    init() {
        theme = AppTheme(rawValue: UserDefaults.standard.string(forKey: "theme") ?? "") ?? .white
        endpoint = UserDefaults.standard.string(forKey: "endpoint") ?? ""
        snapshot = cache.load() ?? .demo
    }

    func refresh() async {
        guard !endpoint.isEmpty else { syncMessage = SyncError.noEndpoint.localizedDescription; return }
        guard let token = Keychain.load(), !token.isEmpty else {
            syncMessage = SyncError.noToken.localizedDescription; return
        }
        syncing = true
        defer { syncing = false }
        do {
            var since = snapshot.serverSeq
            var merged = snapshot
            if merged.lastSynced == nil { merged = Snapshot() } // drop demo data on first real sync
            while true {
                let page = try await pull(since: since, token: token)
                for env in page.records { Self.merge(env, into: &merged) }
                since = page.nextSince
                if !page.hasMore { break }
            }
            merged.serverSeq = since
            merged.lastSynced = Date()
            snapshot = merged
            cache.save(merged)
            syncMessage = "Synced."
        } catch {
            syncMessage = (error as? LocalizedError)?.errorDescription ?? "Sync failed."
        }
    }

    private func pull(since: Int, token: String) async throws -> PullPage {
        let base = endpoint.hasSuffix("/") ? String(endpoint.dropLast()) : endpoint
        guard let url = URL(string: "\(base)/sync/pull?since=\(since)&limit=500") else {
            throw SyncError.badResponse
        }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw SyncError.badResponse }
        guard http.statusCode == 200 else { throw SyncError.http(http.statusCode) }
        return try JSONDecoder().decode(PullPage.self, from: data)
    }

    // Tolerant merge: unknown fields/screens are ignored, never guessed.
    // Masked IPs and 0.0.0.0 are never stored as real IPs.
    static func merge(_ env: Envelope, into s: inout Snapshot) {
        let r = env.record ?? [:]
        func realIP(_ v: JSONValue?) -> String? {
            guard let ip = v?.str, ip != "0.0.0.0", !ip.contains("x"), !ip.contains("*")
            else { return nil }
            return ip
        }
        switch (env.kind, env.screen) {
        case ("observation", "profile"), ("observation", "wallet"), ("observation", "apps"):
            guard let name = r["name"]?.str else { return }
            var p = s.players.first(where: { $0.name == name }) ?? Player(name: name)
            p.crewTag = r["crew_tag"]?.str ?? p.crewTag
            p.ip = realIP(r["ip"]) ?? p.ip
            p.wallet = r["wallet"]?.str ?? p.wallet
            p.level = r["level"]?.int ?? p.level
            p.reboot = r["reboot"]?.int ?? p.reboot
            p.rep = r["rep"]?.int ?? p.rep
            p.score = r["score"]?.int ?? p.score
            p.lifetime = r["lifetime"]?.int ?? p.lifetime
            p.fw = r["fw"]?.int ?? p.fw
            p.enc = r["enc"]?.int ?? p.enc
            p.device = r["device"]?.int ?? p.device
            p.network = r["network"]?.int ?? p.network
            p.hot = r["hot"]?.int ?? p.hot
            p.cryptoPerHour = r["crypto_per_hour"]?.dbl ?? p.cryptoPerHour
            p.expectedCrypto = r["expected_crypto"]?.dbl ?? p.expectedCrypto
            p.peakHours = r["peak_hours"]?.str ?? p.peakHours
            if let bars = r["hour_bars"], case .array(let a) = bars, a.count == 24 {
                p.hourBars = a.map { $0.dbl ?? 0 }
            }
            s.players.removeAll { $0.name == name }
            s.players.append(p)
        case ("observation", "leaderboard_players"), ("observation", "leaderboard_crews"):
            guard let period = r["period"]?.str, let rank = r["rank"]?.int,
                  let name = r["name"]?.str, let score = r["score"]?.int else { return }
            let row = RankingRow(period: period, rank: rank, name: name,
                                 crewTag: r["crew_tag"]?.str, score: score,
                                 reboot: r["reboot"]?.int,
                                 isCrew: env.screen == "leaderboard_crews")
            s.rankings.removeAll { $0.period == period && $0.name == name && $0.isCrew == row.isCrew }
            s.rankings.append(row)
        case ("observation", "crew_chat"):
            guard let crewName = r["crew"]?.str, let body = r["body"]?.str,
                  let sender = r["sender"]?.str else { return }
            // Game timestamps are UTC; stored as Date, shown in local time.
            let ts = r["chat_ts_epoch"]?.dbl.map { Date(timeIntervalSince1970: $0) } ?? Date()
            var crew = s.crews.first(where: { $0.name == crewName }) ?? Crew(name: crewName)
            let msg = ChatMessage(ts: ts, sender: sender, role: r["role"]?.str, body: body)
            if !crew.chat.contains(where: { $0.ts == msg.ts && $0.sender == msg.sender && $0.body == msg.body }) {
                crew.chat.append(msg)
                crew.chat.sort { $0.ts < $1.ts }
            }
            s.crews.removeAll { $0.name == crewName }
            s.crews.append(crew)
        case ("queue", _):
            guard let ip = realIP(r["ip"]), let state = r["state"]?.str else { return }
            s.queue.removeAll { $0.ip == ip }
            if state != "removed" {
                s.queue.append(QueueItem(ip: ip, state: state, order: r["order_key"]?.dbl ?? 0))
            }
        case ("missing", _):
            guard let ip = realIP(r["ip"]) else { return }
            let marked = r["state"]?.str == "marked"
            for i in s.players.indices where s.players[i].ip == ip {
                s.players[i].missing = marked
            }
        case ("tombstone", _):
            if r["scope"]?.str == "rankings" {
                if let period = r["period"]?.str {
                    s.rankings.removeAll { $0.period == period }
                } else {
                    s.rankings.removeAll()
                }
            }
        default:
            break
        }
    }
}
