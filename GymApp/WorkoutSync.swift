import Foundation
import Security
#if canImport(UIKit)
import SwiftUI
#endif

struct SyncConfiguration {
    let root: URL
    let key: String
    init?(host: String, key: String) {
        guard let url = URL(string:host), url.scheme == "https", let server = url.host,
              server.hasSuffix(".supabase.co"), url.user == nil, url.password == nil,
              url.port == nil, url.query == nil, url.fragment == nil, url.path.isEmpty || url.path == "/",
              key.hasPrefix("sb_publishable_") else { return nil }
        self.root = url
        self.key = key
    }
}

struct SyncSession: Codable {
    let access_token: String
    let refresh_token: String
    let user: User
    struct User: Codable { let id: UUID }
}
enum SyncProblem: LocalizedError {
    case invalidConfiguration, authorization, memberSetup, alreadyPaired, network, keychain
    var errorDescription: String? {
        switch self {
        case .invalidConfiguration: "Enter your Supabase project URL and publishable key."
        case .authorization: "Sign in again with an invited account."
        case .memberSetup: "This account needs a configured two-person household."
        case .alreadyPaired: "This phone is already paired to a different account."
        case .network: "Workout sync could not finish. Your saved records are still on this phone."
        case .keychain: "The sign-in session could not be saved securely."
        }
    }
}
struct SyncAPI {
    struct Member: Codable {
        var user_id: UUID
        var household_id: UUID
        var display_name: String
    }
    struct Remote: Codable {
        var id: UUID
        var household_id: UUID
        var lifter_id: UUID
        var started_at: String
        var finished_at: String
        var session: Workout

        init?(workout: Workout, household: UUID) {
            guard let finish = workout.finished, workout.logged > 0 else { return nil }
            id = workout.id
            household_id = household
            lifter_id = workout.lifter
            let format = ISO8601DateFormatter()
            started_at = format.string(from: workout.started)
            finished_at = format.string(from: finish)
            session = workout
            session.healthID = nil
        }
    }
    let config: SyncConfiguration
    func signIn(email: String, password: String) async throws -> SyncSession {
        try await token(grant: "password", body: ["email":email, "password":password])
    }
    func refresh(_ session: SyncSession) async throws -> SyncSession {
        try await token(grant: "refresh_token", body: ["refresh_token":session.refresh_token])
    }
    func members(_ session: SyncSession) async throws -> [Member] {
        try JSONDecoder().decode([Member].self, from: await request("/rest/v1/gym_members", session:session))
    }
    func push(_ workouts: [Remote], session: SyncSession) async throws {
        guard !workouts.isEmpty else { return }
        _ = try await request("/rest/v1/gym_workouts", session: session, body: JSONEncoder().encode(workouts),
                              preference:"resolution=ignore-duplicates,return=minimal")
    }
    func pull(_ session: SyncSession) async throws -> [Remote] {
        var rows: [Remote] = []
        for page in 0..<50 {
            let data = try await request("/rest/v1/gym_workouts", session: session,
                                         query:[.init(name:"order", value:"id.asc"),
                                                .init(name:"limit", value:"100"),
                                                .init(name:"offset",value:String(100*page))])
            let chunk = try JSONDecoder().decode([Remote].self, from:data)
            rows.append(contentsOf:chunk)
            if chunk.count < 100 { return rows }
        }
        throw SyncProblem.network
    }
    private func token(grant: String, body: [String:String]) async throws -> SyncSession {
        do {
            let data = try await request("/auth/v1/token", body: JSONEncoder().encode(body),
                                         query:[.init(name:"grant_type",value:grant)])
            return try JSONDecoder().decode(SyncSession.self, from:data)
        } catch { throw SyncProblem.authorization }
    }
    private func request(_ path: String, session: SyncSession? = nil, body: Data? = nil,
                         query: [URLQueryItem] = [], preference: String? = nil) async throws -> Data {
        var url = URLComponents(url: config.root, resolvingAgainstBaseURL: false)
        url?.path = path
        if !query.isEmpty { url?.queryItems = query }
        guard let endpoint = url?.url else { throw SyncProblem.invalidConfiguration }
        var request = URLRequest(url:endpoint,timeoutInterval:20)
        request.setValue(config.key,forHTTPHeaderField:"apikey")
        request.setValue("application/json",forHTTPHeaderField:"Accept")
        if let session { request.setValue("Bearer " + session.access_token,forHTTPHeaderField:"Authorization") }
        if let preference { request.setValue(preference,forHTTPHeaderField:"Prefer") }
        if let body {
            request.httpMethod = "POST"
            request.httpBody = body
            request.setValue("application/json",forHTTPHeaderField:"Content-Type")
        }
        let (data,response) = try await URLSession.shared.data(for:request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 || status == 403 { throw SyncProblem.authorization }
        guard (200..<300).contains(status) else { throw SyncProblem.network }
        return data
    }
}
enum SyncVault {
    static func query(_ host: String) -> [String:Any] {
        [kSecClass as String:kSecClassGenericPassword, kSecAttrService as String:"GymApp.WorkoutSync",
         kSecAttrAccount as String:host]
    }
    static func save(_ value: SyncSession, host: String) throws {
        let item = query(host)
        let data = try JSONEncoder().encode(value)
        let updated = SecItemUpdate(item as CFDictionary, [kSecValueData as String:data] as CFDictionary)
        if updated == errSecSuccess { return }
        guard updated == errSecItemNotFound else { throw SyncProblem.keychain }
        var create = item
        create[kSecValueData as String] = data
        create[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(create as CFDictionary, nil) == errSecSuccess else { throw SyncProblem.keychain }
    }
    static func session(host: String) -> SyncSession? {
        var item = query(host)
        item[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(item as CFDictionary,&result) == errSecSuccess, let data = result as? Data
        else { return nil }
        return try? JSONDecoder().decode(SyncSession.self, from:data)
    }
    static func clear(host: String) { SecItemDelete(query(host) as CFDictionary) }
}

#if canImport(UIKit)
struct SyncView: View {
    @Environment(GymStore.self) private var store
    @AppStorage("sync.project") private var project = ""
    @AppStorage("sync.publicKey") private var publicKey = ""
    @State private var email = ""
    @State private var password = ""
    private struct Pairing {
        let api: SyncAPI
        let session: SyncSession
        let me: SyncAPI.Member
        let partner: SyncAPI.Member
        let host: String
    }
    @State private var pairing: Pairing?
    @State private var busy = false
    @State private var status = ""
    var body: some View {
        Form {
            Section("Supabase project") {
                TextField("https://…supabase.co", text: $project)
                    .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                TextField("Publishable key", text: $publicKey)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            Section("Invited account") {
                TextField("Email", text: $email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                SecureField("Password", text: $password)
                Button("Sign in and sync workouts") { run(signIn:true) }
                    .disabled(busy || email.isEmpty || password.isEmpty)
                Button("Sync workouts") { run(signIn:false) }.disabled(busy)
                Button("Sign out on this phone") {
                    if let config { SyncVault.clear(host:config.root.host ?? "") }
                    status = "Signed out."
                }.disabled(busy)
            }
            Section {
                if busy { ProgressView() }
                Text(status.isEmpty ? "Manually sync finished workouts on the recording phone, then the other phone. Profiles, castle builds, nutrition and Apple Health stay local." : status)
            }
        }
        .navigationTitle("Workout sync")
        .disabled(busy)
        .alert("Pair this phone?", isPresented: Binding(get: { pairing != nil }, set: {
            if !$0 { pairing = nil }
        }), presenting: pairing) { pair in
            Button("Pair and sync") {
                busy = true
                Task {
                    defer { busy = false }
                    do { try await sync(pair) }
                    catch { status = error.localizedDescription }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { pair in
            let owner = store.owner?.name ?? "Owner"
            let other = store.data.lifters.first { $0.id != store.data.owner }?.name ?? "Partner"
            Text("This phone’s owner \(owner) will use \(pair.me.display_name). \(other) will use \(pair.partner.display_name). All finished workouts will be shared. Signing out won’t undo this pairing.")
        }
    }
    private var config: SyncConfiguration? {
        SyncConfiguration(host: project.trimmingCharacters(in:.whitespacesAndNewlines),
                          key: publicKey.trimmingCharacters(in:.whitespacesAndNewlines))
    }
    private func run(signIn: Bool) {
        guard let config else { status = SyncProblem.invalidConfiguration.localizedDescription; return }
        guard !busy, let host = config.root.host else { return }
        busy = true
        let secret = password
        password = ""
        Task {
            defer { busy = false }
            do {
                let api = SyncAPI(config:config)
                let session: SyncSession
                if signIn { session = try await api.signIn(email:email,password:secret) }
                else {
                    guard let saved = SyncVault.session(host:host) else { throw SyncProblem.authorization }
                    session = try await api.refresh(saved)
                    try SyncVault.save(session, host: host)
                }
                let members = try await api.members(session)
                guard members.count == 2, let me = members.first(where:{ $0.user_id == session.user.id }),
                      let partner = members.first(where:{ $0.user_id != session.user.id }),
                      partner.household_id == me.household_id else { throw SyncProblem.memberSetup }
                if let existing = store.data.syncAccount,
                   existing != host + "/" + session.user.id.uuidString { throw SyncProblem.alreadyPaired }
                let pair = Pairing(api: api, session: session, me: me, partner: partner, host: host)
                if store.data.syncAccount == nil { pairing = pair }
                else { try await sync(pair) }
            } catch { status = error.localizedDescription }
        }
    }

    private func sync(_ pair: Pairing) async throws {
        try SyncVault.save(pair.session, host: pair.host)
        guard store.bindSync(owner: pair.me, partner: pair.partner, host: pair.host) else {
            throw SyncProblem.memberSetup
        }
        let remote = try await pair.api.pull(pair.session)
        let ids = Set(remote.map(\.id))
        let pending = store.completed.filter { !ids.contains($0.id) }.compactMap {
            SyncAPI.Remote(workout: $0, household: pair.me.household_id)
        }
        try await pair.api.push(pending, session: pair.session)
        guard store.mergeSynced(remote.map(\.session)) else { return }
        status = "Workouts synced."
    }
}

#endif

extension GymStore {
    func bindSync(owner: SyncAPI.Member, partner: SyncAPI.Member, host: String) -> Bool {
        if let account = data.syncAccount { return account == host + "/" + owner.user_id.uuidString }
        guard let previousOwner = self.owner,
              let previousPartner = data.lifters.first(where:{ $0.id != previousOwner.id }) else { return false }
        return change { data in
            let replacements = [previousOwner.id:owner.user_id, previousPartner.id:partner.user_id]
            for index in data.lifters.indices {
                if let match = replacements[data.lifters[index].id] { data.lifters[index].id = match }
            }
            for index in data.workouts.indices {
                if let match = replacements[data.workouts[index].lifter] { data.workouts[index].lifter = match }
            }
            data.owner = owner.user_id
            data.syncAccount = host + "/" + owner.user_id.uuidString
        }
    }
    func mergeSynced(_ workouts: [Workout]) -> Bool {
        let local = Set(data.workouts.map(\.id))
        let people = Set(data.lifters.map(\.id))
        return change { data in
            data.workouts.append(contentsOf:workouts.filter {
                !local.contains($0.id) && people.contains($0.lifter) && $0.healthID == nil && $0.finished != nil
            })
        }
    }
}
