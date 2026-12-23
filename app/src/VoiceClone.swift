import SwiftUI
import AppKit
import AVFoundation

let home = FileManager.default.homeDirectoryForCurrentUser
let backendDir = home.appendingPathComponent("Library/Application Support/VoiceClone")
let outputsDir = backendDir.appendingPathComponent("outputs")
let pythonPath = backendDir.appendingPathComponent("venv/bin/python").path

struct Clip: Identifiable, Hashable {
    let url: URL
    let date: Date
    let duration: Double
    var id: String { url.path }
    var name: String { url.deletingPathExtension().lastPathComponent }
}

final class VoiceEngine: ObservableObject {
    enum State: Equatable { case starting, ready, working, failed(String) }
    @Published var state: State = .starting
    @Published var status = "Starting the voice engine…"
    @Published var elapsed: Double = 0
    @Published var clips: [Clip] = []
    @Published var playingURL: URL?
    @Published var lastTook: Double?

    private var process: Process?
    private var stdinPipe: Pipe?
    private var buffer = Data()
    private var timer: Timer?
    private var started = Date()
    private var player: AVAudioPlayer?
    private var playerDelegate = PlayerDelegate()

    init() {
        playerDelegate.onFinish = { [weak self] in DispatchQueue.main.async { self?.playingURL = nil } }
        refreshClips()
        start()
    }

    func start() {
        guard FileManager.default.fileExists(atPath: pythonPath) else {
            state = .failed("Python environment not found"); status = "Can't find the voice engine at ~/Library/Application Support/VoiceClone"; return
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: pythonPath)
        p.arguments = ["-u", backendDir.appendingPathComponent("voice_server.py").path]
        p.currentDirectoryURL = backendDir
        var env = ProcessInfo.processInfo.environment
        env["HF_HUB_OFFLINE"] = "1"
        env["PYTHONUNBUFFERED"] = "1"
        env["PATH"] = "/opt/homebrew/bin:/usr/bin:/bin"
        p.environment = env
        let inP = Pipe(), outP = Pipe(), errP = Pipe()
        p.standardInput = inP; p.standardOutput = outP; p.standardError = errP
        outP.fileHandleForReading.readabilityHandler = { [weak self] h in
            let d = h.availableData
            guard !d.isEmpty else { return }
            DispatchQueue.main.async { self?.consume(d) }
        }
        errP.fileHandleForReading.readabilityHandler = { h in _ = h.availableData }
        p.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.stopTimer()
                self.state = .failed("Engine stopped")
                self.status = "The voice engine stopped (code \(proc.terminationStatus)). Click Restart."
            }
        }
        do {
            try p.run()
            process = p; stdinPipe = inP
            state = .starting; status = "Starting the voice engine…"
        } catch {
            state = .failed(error.localizedDescription); status = "Couldn't start: \(error.localizedDescription)"
        }
    }

    func restart() {
        if let p = process, p.isRunning { p.terminationHandler = nil; p.terminate() }
        process = nil; buffer = Data(); start()
    }

    func shutdown() { if let p = process, p.isRunning { p.terminationHandler = nil; p.terminate() } }

    private func consume(_ d: Data) {
        buffer.append(d)
        while let nl = buffer.firstIndex(of: 0x0A) {
            let line = buffer.subdata(in: buffer.startIndex..<nl)
            buffer.removeSubrange(buffer.startIndex...nl)
            guard let obj = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
                  let type = obj["type"] as? String else { continue }
            handle(type, obj)
        }
    }

    private func handle(_ type: String, _ o: [String: Any]) {
        switch type {
        case "ready":
            state = .ready; status = "Ready. Type something and hit Say It."
        case "started":
            status = "Making your voice…"
        case "chunk":
            let i = o["index"] as? Int ?? 1, n = o["total"] as? Int ?? 1
            status = n > 1 ? "Making your voice… part \(i) of \(n)" : "Making your voice…"
        case "done":
            stopTimer()
            state = .ready
            let took = o["took"] as? Double ?? elapsed
            lastTook = took
            status = String(format: "Done in %.0f s", took)
            refreshClips()
            if let path = o["path"] as? String { play(URL(fileURLWithPath: path)) }
        case "error":
            stopTimer(); state = .ready
            status = "Oops: \(o["message"] as? String ?? "something went wrong")"
        default: break
        }
    }

    func say(text: String, voice: String, best: Bool, seed: Int?) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, state == .ready, let h = stdinPipe?.fileHandleForWriting else { return }
        var req: [String: Any] = ["id": UUID().uuidString, "text": t, "voice": voice,
                                  "method": best ? "rk4" : "midpoint", "steps": 8]
        if let s = seed { req["seed"] = s }
        guard var data = try? JSONSerialization.data(withJSONObject: req) else { return }
        data.append(0x0A)
        state = .working; status = "Making your voice…"
        startTimer()
        h.write(data)
    }

    private func startTimer() {
        started = Date(); elapsed = 0
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.elapsed = Date().timeIntervalSince(self.started)
        }
    }
    private func stopTimer() { timer?.invalidate(); timer = nil }

    func refreshClips() {
        let fm = FileManager.default
        try? fm.createDirectory(at: outputsDir, withIntermediateDirectories: true)
        let urls = (try? fm.contentsOfDirectory(at: outputsDir, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        clips = urls.filter { ["wav", "mp3", "m4a"].contains($0.pathExtension.lowercased()) }.map { u in
            let d = (try? u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date.distantPast
            let dur = (try? AVAudioPlayer(contentsOf: u).duration) ?? 0
            return Clip(url: u, date: d, duration: dur)
        }.sorted { $0.date > $1.date }
    }

    func play(_ url: URL) {
        player?.stop()
        if playingURL == url { playingURL = nil; return }
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return }
        p.delegate = playerDelegate
        player = p; p.play(); playingURL = url
    }

    func reveal(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    func trash(_ url: URL) {
        if playingURL == url { player?.stop(); playingURL = nil }
        try? FileManager.default.trashItem(at: url, resultingItemURL: nil)
        refreshClips()
    }
}

final class PlayerDelegate: NSObject, AVAudioPlayerDelegate {
    var onFinish: (() -> Void)?
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { onFinish?() }
}

struct VisualEffect: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .hudWindow; v.blendingMode = .behindWindow; v.state = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.10)))
    }
}

let accent = LinearGradient(colors: [Color(red: 0.55, green: 0.35, blue: 1.0), Color(red: 0.15, green: 0.75, blue: 1.0)],
                            startPoint: .topLeading, endPoint: .bottomTrailing)

struct ContentView: View {
    @EnvironmentObject var engine: VoiceEngine
    @AppStorage("text") private var text = ""
    @AppStorage("voice") private var voice = "normal"
    @AppStorage("best") private var best = false
    @AppStorage("useSeed") private var useSeed = false
    @AppStorage("seed") private var seed = 1
    @FocusState private var focused: Bool

    var busy: Bool { engine.state == .working }
    var canSay: Bool { engine.state == .ready && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ZStack {
            VisualEffect().ignoresSafeArea()
            LinearGradient(colors: [Color(red: 0.10, green: 0.06, blue: 0.22).opacity(0.75), Color.black.opacity(0.55)],
                           startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                header
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $text)
                                .font(.system(size: 18, weight: .regular, design: .rounded))
                                .scrollContentBackground(.hidden)
                                .focused($focused)
                                .frame(minHeight: 130)
                            if text.isEmpty {
                                Text("Type anything and I'll say it in your cloned voice…")
                                    .font(.system(size: 18, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.35))
                                    .padding(.leading, 5).allowsHitTesting(false)
                            }
                        }
                        controls
                    }
                }
                statusBar
                clipsList
            }
            .padding(22)
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 620, minHeight: 640)
        .onAppear { focused = true }
    }

    var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(accent).frame(width: 40, height: 40)
                Image(systemName: "waveform").font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("Voice Clone").font(.system(size: 24, weight: .bold, design: .rounded))
                Text("Your AI voice, running on this Mac").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    var controls: some View {
        HStack(spacing: 14) {
            Picker("", selection: $voice) {
                Text("Normal").tag("normal")
                Text("Excited").tag("excited")
            }.pickerStyle(.segmented).frame(width: 170).help("Voice style")
            Picker("", selection: $best) {
                Text("Fast").tag(false)
                Text("Best").tag(true)
            }.pickerStyle(.segmented).frame(width: 130).help("Fast ≈ 10 s, Best ≈ 20 s per line")
            Toggle("Seed", isOn: $useSeed).toggleStyle(.checkbox).help("Same seed = same take. Change it for a different take.")
            if useSeed {
                TextField("", value: $seed, format: .number).frame(width: 54).textFieldStyle(.roundedBorder)
                Stepper("", value: $seed, in: 0...99999).labelsHidden()
            }
            Spacer()
            Button(action: { engine.say(text: text, voice: voice, best: best, seed: useSeed ? seed : nil) }) {
                HStack(spacing: 8) {
                    if busy { ProgressView().controlSize(.small).tint(.white) }
                    else { Image(systemName: "play.fill") }
                    Text(busy ? "Working" : "Say It").fontWeight(.semibold)
                }
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(Capsule().fill(accent).opacity(canSay || busy ? 1 : 0.4))
                .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .disabled(!canSay)
            .keyboardShortcut(.return, modifiers: .command)
        }
    }

    var statusBar: some View {
        HStack(spacing: 10) {
            switch engine.state {
            case .starting: ProgressView().controlSize(.small)
            case .working: ProgressView().controlSize(.small)
            case .ready: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            case .failed: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
            Text(engine.status).font(.system(size: 13, design: .rounded))
            if busy { Text(String(format: "%.0f s", engine.elapsed)).monospacedDigit().foregroundStyle(.secondary) }
            Spacer()
            if case .failed = engine.state { Button("Restart") { engine.restart() } }
            Text("⌘↩ to say").font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 6)
    }

    var clipsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Your clips").font(.system(size: 15, weight: .semibold, design: .rounded))
                Text("\(engine.clips.count)").font(.system(size: 12)).foregroundStyle(.secondary)
                Spacer()
                Button { NSWorkspace.shared.open(outputsDir) } label: { Image(systemName: "folder") }.buttonStyle(.borderless).help("Open clips folder")
                Button { engine.refreshClips() } label: { Image(systemName: "arrow.clockwise") }.buttonStyle(.borderless).help("Refresh")
            }
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(engine.clips) { c in ClipRow(clip: c) }
                    if engine.clips.isEmpty {
                        Text("No clips yet").foregroundStyle(.secondary).padding(.top, 20)
                    }
                }
            }
        }
    }
}

struct ClipRow: View {
    @EnvironmentObject var engine: VoiceEngine
    let clip: Clip
    @State private var hover = false
    static let df: DateFormatter = { let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f }()
    var playing: Bool { engine.playingURL == clip.url }
    var body: some View {
        HStack(spacing: 12) {
            Button { engine.play(clip.url) } label: {
                Image(systemName: playing ? "stop.fill" : "play.fill")
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 32, height: 32).background(Circle().fill(accent))
            }.buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(clip.name).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Text("\(Self.df.string(from: clip.date)) · \(String(format: "%.1f s", clip.duration))")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Button { engine.reveal(clip.url) } label: { Image(systemName: "magnifyingglass") }.buttonStyle(.borderless).help("Show in Finder")
            Button { engine.trash(clip.url) } label: { Image(systemName: "trash") }.buttonStyle(.borderless).help("Move to Trash")
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(hover || playing ? 0.10 : 0.04)))
        .onHover { hover = $0 }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var engine: VoiceEngine?
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { engine?.shutdown() }
}

@main
struct VoiceCloneApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var engine = VoiceEngine()
    var body: some Scene {
        WindowGroup("Voice Clone") {
            ContentView().environmentObject(engine)
                .onAppear { delegate.engine = engine }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 680, height: 720)
    }
}
