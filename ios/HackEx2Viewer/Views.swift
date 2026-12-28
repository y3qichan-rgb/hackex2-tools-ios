import SwiftUI

struct RootView: View {
    @EnvironmentObject var state: AppState
    @State private var showSettings = false
    var body: some View {
        ZStack {
            TabView {
                HomeView(showSettings: $showSettings)
                    .tabItem { Label { Text("Home") } icon: { commonIconImage("home") } }
                PlayersView()
                    .tabItem { Label { Text("Players") } icon: { commonIconImage("players") } }
                QueueView()
                    .tabItem { Label { Text("Queue") } icon: { commonIconImage("queue") } }
                RankingsView()
                    .tabItem { Label { Text("Rank") } icon: { commonIconImage("rankings") } }
                CrewsView()
                    .tabItem { Label { Text("Crews") } icon: { commonIconImage("crews") } }
            }
            .tint(state.theme.accent)
            if state.theme == .hackex2 { ScanlineOverlay() }
        }
        .background(state.theme.bg)
        .foregroundStyle(state.theme.text)
        .font(.mono(14))
        .preferredColorScheme(state.theme.colorScheme)
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
}

func fmt(_ v: Int?) -> String {
    guard let v else { return "—" }
    return NumberFormatter.localizedString(from: NSNumber(value: v), number: .decimal)
}
func fmtD(_ v: Double?) -> String {
    guard let v else { return "—" }
    return NumberFormatter.localizedString(from: NSNumber(value: Int(v.rounded())), number: .decimal)
}

struct SectionTitle: View {
    @EnvironmentObject var state: AppState
    let text: String
    var body: some View {
        Text(text).font(.mono(12)).foregroundStyle(state.theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 16).padding(.bottom, 8)
    }
}

struct KVRow: View {
    @EnvironmentObject var state: AppState
    let key: String; let value: String
    var body: some View {
        HStack { Text(key); Spacer(); Text(value).font(.mono(14, bold: true)) }
            .padding(.vertical, 8)
            .overlay(alignment: .bottom) { Rectangle().fill(state.theme.border).frame(height: 1) }
    }
}

struct HomeView: View {
    @EnvironmentObject var state: AppState
    @Binding var showSettings: Bool
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if state.isDemo {
                        Text("Demo data — set endpoint + token in Settings, then pull to refresh.")
                            .font(.mono(12)).foregroundStyle(state.theme.muted).padding(.bottom, 8)
                    }
                    SectionTitle(text: "SUMMARY")
                    KVRow(key: "Players", value: fmt(state.snapshot.players.count))
                    KVRow(key: "Spam deployed", value: "\(fmt(state.snapshot.spamDeployed)) / 69")
                    KVRow(key: "Expected total",
                          value: fmtD(state.snapshot.players.compactMap(\.expectedCrypto).reduce(0, +)))
                    if let exp = state.snapshot.proxyExpires {
                        KVRow(key: "Proxy expires",
                              value: exp.formatted(date: .abbreviated, time: .shortened))
                    }
                    SectionTitle(text: "SYNC")
                    KVRow(key: "Last synced",
                          value: state.snapshot.lastSynced?.formatted(date: .abbreviated, time: .shortened) ?? "never")
                    if let msg = state.syncMessage {
                        Text(msg).font(.mono(12)).foregroundStyle(state.theme.muted).padding(.top, 8)
                    }
                    SectionTitle(text: "FEED")
                    ForEach(state.snapshot.feed, id: \.self) { line in
                        Text(line).font(.mono(12)).foregroundStyle(state.theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 2)
                    }
                }
                .padding(16)
            }
            .background(state.theme.bg)
            .navigationTitle("HackEx2 Tools")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { CommonIcon(name: "settings", size: 20) }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Task { await state.refresh() } } label: {
                        if state.syncing { ProgressView() }
                        else { CommonIcon(name: "refresh", size: 20) }
                    }
                }
            }
            .refreshable { await state.refresh() }
        }
    }
}

struct PlayersView: View {
    @EnvironmentObject var state: AppState
    @State private var query = ""
    var filtered: [Player] {
        let ps = state.snapshot.players.sorted {
            ($0.expectedCrypto ?? -1) > ($1.expectedCrypto ?? -1)
        }
        guard !query.isEmpty else { return ps }
        return ps.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || ($0.ip ?? "").contains(query)
                || ($0.crewTag ?? "").localizedCaseInsensitiveContains(query)
        }
    }
    var body: some View {
        NavigationStack {
            List(filtered) { p in
                NavigationLink(value: p) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 8) {
                                Text(p.name).font(.mono(14, bold: true))
                                if let tag = p.crewTag {
                                    Text("[\(tag)]").font(.mono(12))
                                        .foregroundStyle(state.theme.muted)
                                }
                                if p.missing {
                                    Text("Missing").font(.mono(12)).foregroundStyle(.red)
                                }
                            }
                            Text("\(p.ip ?? "—") · FW\(fmt(p.fw)) · ENC\(fmt(p.enc))")
                                .font(.mono(12)).foregroundStyle(state.theme.muted)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(fmtD(p.expectedCrypto)).font(.mono(14, bold: true))
                            Text("Expected").font(.mono(12)).foregroundStyle(state.theme.muted)
                        }
                    }
                }
                .listRowBackground(state.theme.bg)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(state.theme.bg)
            .searchable(text: $query, prompt: "Search name / IP / crew")
            .navigationTitle("Players")
            .navigationDestination(for: Player.self) { ProfileView(player: $0) }
            .refreshable { await state.refresh() }
        }
    }
}

struct Tile: View {
    @EnvironmentObject var state: AppState
    let label: String
    let level: Int?
    static func slug(_ label: String) -> String {
        ["DEV": "device", "NET": "network", "FW": "firewall", "ENC": "encryptor",
         "BYP": "bypasser", "CRK": "password-cracker", "PRX": "proxy",
         "AV": "antivirus", "KEY": "keygen", "TRC": "trace",
         "SPAM": "spam", "ROOT": "rootkit"][label] ?? "info"
    }
    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(state.theme.panel)
                    .overlay(RoundedRectangle(cornerRadius: 6)
                        .stroke(state.theme.border, lineWidth: 1))
                    .frame(width: 52, height: 52)
                SoftwareIcon(slug: Tile.slug(label))
                    .foregroundStyle(level == nil ? state.theme.muted : state.theme.accent)
                    .padding(.bottom, 16)
                Text(level.map(String.init) ?? "—")
                    .font(.mono(12, bold: true))
                    .frame(minWidth: 28)
                    .padding(.horizontal, 4)
                    .background(state.theme.bg)
                    .overlay(RoundedRectangle(cornerRadius: 4)
                        .stroke(state.theme.border, lineWidth: 1))
                    .offset(y: 8)
                    .foregroundStyle(level == nil ? state.theme.muted : state.theme.text)
            }
            .padding(.bottom, 8)
        }
    }
}

struct HourBars: View {
    @EnvironmentObject var state: AppState
    let bars: [Double]
    var peakStart: Int {
        guard bars.count == 24 else { return 21 }
        var best = 0; var bestSum = -1.0
        for i in 0..<24 {
            let s = bars[i] + bars[(i + 1) % 24] + bars[(i + 2) % 24]
            if s > bestSum { bestSum = s; best = i }
        }
        return best
    }
    var body: some View {
        let maxV = max(bars.max() ?? 1, 1)
        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<24, id: \.self) { i in
                    let isPeak = (i - peakStart + 24) % 24 < 3
                    Rectangle()
                        .fill(isPeak ? state.theme.accent : state.theme.muted.opacity(0.45))
                        .frame(height: max(2, 76 * CGFloat(bars[i] / maxV)))
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 76, alignment: .bottom)
            .overlay(alignment: .bottom) { Rectangle().fill(state.theme.border).frame(height: 1) }
            HStack {
                ForEach(["0", "6", "12", "18", "24"], id: \.self) { t in
                    Text(t).font(.mono(12)).foregroundStyle(state.theme.muted)
                    if t != "24" { Spacer() }
                }
            }
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject var state: AppState
    let player: Player
    @State private var showInfo = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text(player.name).font(.mono(16, bold: true))
                    if let tag = player.crewTag {
                        Text("[\(tag)]").font(.mono(12)).foregroundStyle(state.theme.muted)
                    }
                    if player.reboot > 0 {
                        Text("R\(player.reboot)").font(.mono(12))
                            .foregroundStyle(state.theme.muted)
                    }
                }
                Text(player.ip ?? "—").font(.mono(28, bold: true)).padding(.top, 12)
                    .textSelection(.enabled)
                if let wallet = player.wallet {
                    Text(wallet).font(.mono(12)).foregroundStyle(state.theme.muted)
                        .padding(.top, 4).textSelection(.enabled)
                }

                HStack(alignment: .firstTextBaseline) {
                    Text("EXPECTED CRYPTO").font(.mono(12))
                        .foregroundStyle(state.theme.muted)
                    Button { showInfo = true } label: {
                        CommonIcon(name: "info", size: 14)
                    }
                    .foregroundStyle(state.theme.muted)
                    Spacer()
                    Text("≈ \(fmtD(player.expectedCrypto))")
                        .font(.mono(16, bold: true)).foregroundStyle(state.theme.accent)
                }
                .padding(.top, 16)
                .overlay(alignment: .top) { Rectangle().fill(state.theme.border).frame(height: 1) }
                KVRow(key: "Hot", value: fmt(player.hot))
                KVRow(key: "Crypto/hr", value: fmtD(player.cryptoPerHour))
                KVRow(key: "Peak", value: player.peakHours ?? "—")
                KVRow(key: "Last reset",
                      value: player.lastReset?.formatted(date: .abbreviated, time: .shortened) ?? "—")

                HStack(spacing: 0) {
                    stat("LVL", fmt(player.level)).frame(width: 64)
                    stat("REP", fmt(player.rep))
                    stat("SCORE", fmt(player.score))
                    stat("LIFETIME", fmt(player.lifetime))
                }
                .padding(.top, 12)

                SectionTitle(text: "CRYPTO BY HOUR")
                HourBars(bars: player.hourBars)

                SectionTitle(text: "SYSTEM")
                tileRow([("DEV", player.device), ("NET", player.network),
                         ("FW", player.fw), ("ENC", player.enc)])
                SectionTitle(text: "APP")
                tileRow([("BYP", player.apps["bypasser"]), ("CRK", player.apps["cracker"]),
                         ("PRX", player.apps["proxy"]), ("AV", player.apps["antivirus"])])
                tileRow([("KEY", player.apps["keygen"]), ("TRC", player.apps["trace"]),
                         ("SPAM", player.apps["spam"]), ("ROOT", player.apps["rootkit"])])
                SectionTitle(text: "STATUS")
                tileRow([("SPAM", player.status["spam"]), ("ROOT", player.status["rootkit"])])
            }
            .padding(16)
        }
        .background(state.theme.bg)
        .navigationTitle("Player")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Expected Crypto", isPresented: $showInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(player.expectedBasis
                 ?? "Estimated from observed hot balance + inflow rate, ×0.9 transfer fee. Detail syncs from PC/Android.")
        }
    }

    func stat(_ k: String, _ v: String) -> some View {
        VStack(spacing: 4) {
            Text(k).font(.mono(12)).foregroundStyle(state.theme.muted)
            Text(v).font(.mono(14, bold: true)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    func tileRow(_ items: [(String, Int?)]) -> some View {
        HStack(spacing: 16) {
            ForEach(items, id: \.0) { Tile(label: $0.0, level: $0.1) }
            Spacer()
        }
    }
}

struct RankingsView: View {
    @EnvironmentObject var state: AppState
    @State private var period = "DEC 2026"
    @State private var page = 0
    let periods = ["DEC 2026", "NOV 2026", "3 MONTHS", "REBOOT"]
    let pageSize = 50
    var rows: [RankingRow] {
        state.snapshot.rankings
            .filter { $0.period == period && !$0.isCrew }
            .sorted { ($0.rank, -$0.score, $0.name) < ($1.rank, -$1.score, $1.name) }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Period", selection: $period) {
                    ForEach(periods, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(16)
                .onChange(of: period) { page = 0 }
                List(Array(rows.dropFirst(page * pageSize).prefix(pageSize))) { r in
                    HStack(spacing: 12) {
                        Text("\(r.rank)").font(.mono(12))
                            .foregroundStyle(state.theme.muted).frame(width: 40, alignment: .leading)
                        Text(r.name).font(.mono(14, bold: true))
                        if let tag = r.crewTag {
                            Text("[\(tag)]").font(.mono(12)).foregroundStyle(state.theme.muted)
                        }
                        if let rb = r.reboot, rb > 0 {
                            Text("R\(rb)").font(.mono(12)).foregroundStyle(state.theme.muted)
                        }
                        Spacer()
                        Text(fmt(r.score)).font(.mono(14, bold: true))
                    }
                    .listRowBackground(state.theme.bg)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                HStack {
                    Button("Prev") { page = max(0, page - 1) }.disabled(page == 0)
                    Spacer()
                    Text("\(rows.isEmpty ? 0 : page * pageSize + 1)–\(min(rows.count, (page + 1) * pageSize)) of \(rows.count)")
                        .font(.mono(12)).foregroundStyle(state.theme.muted)
                    Spacer()
                    Button("Next") { page += 1 }
                        .disabled((page + 1) * pageSize >= rows.count)
                }
                .padding(16)
            }
            .background(state.theme.bg)
            .navigationTitle("Rankings")
            .refreshable { await state.refresh() }
        }
    }
}

struct CrewsView: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        NavigationStack {
            List(state.snapshot.crews) { crew in
                NavigationLink(value: crew) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(crew.name).font(.mono(14, bold: true))
                            if let tag = crew.tag {
                                Text("[\(tag)]").font(.mono(12))
                                    .foregroundStyle(state.theme.muted)
                            }
                        }
                        Text("SRV \(fmt(crew.srv)) · \(fmt(crew.memberCount)) members")
                            .font(.mono(12)).foregroundStyle(state.theme.muted)
                    }
                }
                .listRowBackground(state.theme.bg)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(state.theme.bg)
            .navigationTitle("Crews")
            .navigationDestination(for: Crew.self) { CrewDetailView(crew: $0) }
            .refreshable { await state.refresh() }
        }
    }
}

struct CrewDetailView: View {
    @EnvironmentObject var state: AppState
    let crew: Crew
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionTitle(text: "MEMBERS")
                ForEach(crew.members, id: \.self) { m in
                    Text(m).font(.mono(12)).padding(.vertical, 4)
                }
                SectionTitle(text: "CHAT (READ-ONLY)")
                ForEach(crew.chat) { msg in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(msg.ts.formatted(date: .abbreviated, time: .standard)) · \(msg.sender)\(msg.role.map { " · \($0)" } ?? "")")
                            .font(.mono(12)).foregroundStyle(state.theme.muted)
                        Text(msg.body).font(.mono(14))
                    }
                    .padding(.vertical, 8)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(state.theme.border).frame(height: 1)
                    }
                }
                if crew.chat.isEmpty {
                    Text("No chat synced yet.").font(.mono(12))
                        .foregroundStyle(state.theme.muted)
                }
            }
            .padding(16)
        }
        .background(state.theme.bg)
        .navigationTitle(crew.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct QueueView: View {
    @EnvironmentObject var state: AppState
    var items: [QueueItem] { state.snapshot.queue.sorted { $0.order < $1.order } }
    var body: some View {
        NavigationStack {
            List(items) { item in
                HStack {
                    Text(item.ip).font(.mono(14)).textSelection(.enabled)
                    Spacer()
                    Text(item.state).font(.mono(12)).foregroundStyle(state.theme.muted)
                }
                .listRowBackground(state.theme.bg)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(state.theme.bg)
            .navigationTitle("Queue (read-only)")
            .refreshable { await state.refresh() }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var token = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("Theme") {
                    Picker("Theme", selection: $state.theme) {
                        ForEach(AppTheme.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Sync server") {
                    TextField("https://sync.example.com", text: $state.endpoint)
                        .font(.mono(12)).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    SecureField("Sync token (db:read)", text: $token)
                        .font(.mono(12))
                    Button("Save token to Keychain") {
                        Keychain.save(token: token); token = ""
                        state.syncMessage = "Token saved."
                    }
                    .disabled(token.isEmpty)
                    Button("Clear token", role: .destructive) { Keychain.clear() }
                    Button {
                        Task { await state.refresh() }
                    } label: {
                        if state.syncing { ProgressView() } else { Text("Sync now") }
                    }
                    if let msg = state.syncMessage {
                        Text(msg).font(.mono(12)).foregroundStyle(state.theme.muted)
                    }
                    Text("Last synced: \(state.snapshot.lastSynced?.formatted(date: .abbreviated, time: .shortened) ?? "never")")
                        .font(.mono(12)).foregroundStyle(state.theme.muted)
                }
                Section("Storage") {
                    KVRow(key: "Cache", value: ByteCountFormatter.string(
                        fromByteCount: state.cacheBytes, countStyle: .file))
                    Text("Design cap: app + DB ≤ 30 MB. Viewer keeps latest snapshot only.")
                        .font(.mono(12)).foregroundStyle(state.theme.muted)
                }
                Section("About") {
                    Text("Sync viewer only. No auto collection, no OCR, no game input. Data comes from PC/Android via the sync server; nothing is sent except auth + pull.")
                        .font(.mono(12)).foregroundStyle(state.theme.muted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(state.theme.bg)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(state.theme.colorScheme)
    }
}
