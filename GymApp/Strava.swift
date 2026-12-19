import AuthenticationServices
import SwiftUI

struct StravaExportView: View {
    @Environment(\.webAuthenticationSession) private var web
    @AppStorage("sync.project") private var project = ""
    @AppStorage("sync.publicKey") private var publicKey = ""
    let workout: Workout
    @State private var status = ""
    @State private var busy = false
    private var config: SyncConfiguration? { SyncConfiguration(host: project, key: publicKey) }

    var body: some View {
        Section("Strava") {
            if config == nil {
                Text("Configure workout sync to connect your Strava account.").foregroundStyle(.secondary)
            } else {
                Button("Connect Strava") { run(connect: true) }.disabled(busy)
                Button("Export weight training") { run(connect: false) }.disabled(busy)
            }
            if !status.isEmpty { Text(status).font(.footnote) }
        }
    }
    private func run(connect: Bool) {
        guard let config, let host = config.root.host, let saved = SyncVault.session(host:host), !busy else {
            status = "Sign in to workout sync first."
            return
        }
        busy = true
        Task {
            defer { busy = false }
            do {
                let api = SyncAPI(config:config)
                let session = try await api.refresh(saved)
                guard workout.lifter == session.user.id else { throw SyncProblem.authorization }
                try SyncVault.save(session, host:host)
                if !connect {
                    let members = try await api.members(session)
                    guard let member = members.first(where: { $0.user_id == session.user.id }),
                          let row = SyncAPI.Remote(workout:workout,household:member.household_id) else { throw SyncProblem.memberSetup }
                    try await api.push([row],session:session)
                }
                let operation = connect ? "connect" : "export"
                let result = try await call(config, session:session, operation:operation)
                if connect, let url = result.url {
                    guard url.scheme == "https", url.host == "www.strava.com" else { throw SyncProblem.network }
                    let callback = try await web.authenticate(using:url, callback:.customScheme("gymapp"), additionalHeaderFields: [:])
                    status = callback.host == "strava" && callback.path == "/connected" ?
                        "Strava connected. Tap Export weight training when ready." : "Strava authorization was not completed."
                } else { status = result.message }
            } catch { status = error.localizedDescription }
        }
    }
    private struct Result: Decodable { var message: String; var url: URL? }
    private func call(_ config: SyncConfiguration, session: SyncSession, operation: String) async throws -> Result {
        let endpoint = config.root.appending(path:"functions/v1/gym-strava").appending(path:operation)
        var request = URLRequest(url:endpoint,timeoutInterval:30)
        request.httpMethod = "POST"
        request.setValue(config.key,forHTTPHeaderField:"apikey")
        request.setValue("Bearer " + session.access_token,forHTTPHeaderField:"Authorization")
        request.setValue("application/json",forHTTPHeaderField:"Content-Type")
        request.httpBody = try JSONEncoder().encode(["workoutID":workout.id.uuidString])
        let (data, response) = try await URLSession.shared.data(for:request)
        let status = (response as? HTTPURLResponse)?.statusCode
        if status == 401 { throw SyncProblem.authorization }
        guard let result = try? JSONDecoder().decode(Result.self,from:data) else { throw SyncProblem.network }
        return result
    }
}
