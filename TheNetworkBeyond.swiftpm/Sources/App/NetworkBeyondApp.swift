//
//  NetworkBeyondApp.swift
//  The Network Beyond — SwiftUI app
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

#if canImport(SwiftUI)
import SwiftUI

@main
struct NetworkBeyondApp: App {
    @StateObject private var store = FanStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Color(hex: "#FF7A4D"))
        }
    }
}

/// Keeps one fan's progress on the device (UserDefaults). Nothing leaves the phone.
@MainActor
final class FanStore: ObservableObject {
    @Published var progress: FanProgress { didSet { save() } }
    @Published var message: String?
    private let key = "network-beyond.progress"

    init() {
        // UI tests launch with -reset-progress so every run starts as a new fan.
        // It only clears this app's own saved progress, and only when passed at launch.
        if ProcessInfo.processInfo.arguments.contains("-reset-progress") {
            UserDefaults.standard.removeObject(forKey: key)
        }
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(FanProgress.self, from: data) {
            progress = saved
        } else {
            progress = FanProgress()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(progress) { UserDefaults.standard.set(data, forKey: key) }
    }

    func run(_ body: (inout FanProgress) throws -> Void, success: String) {
        var copy = progress
        do {
            try body(&copy)
            progress = copy
            message = success
        } catch let error as PrelaunchError {
            message = switch error {
            case .alreadyDone(let what): "Already done: \(what)"
            case .unknownOrbit: "That orbit isn't open yet."
            case .consentRequired: "Tick the box to agree to launch emails first."
            case .invalidEmail: "That email address doesn't look right."
            case .quizIncomplete: "Answer every question first."
            }
        } catch {
            message = "Something went wrong. Try again."
        }
    }

    func reset() { progress = FanProgress(); message = "Progress reset." }
}

struct RootView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("Launch", systemImage: "flame.fill") }
            OrbitsView().tabItem { Label("Orbits", systemImage: "circle.hexagongrid.circle") }
            QuizView().tabItem { Label("Quiz", systemImage: "questionmark.bubble") }
            ShareView().tabItem { Label("Share", systemImage: "square.and.arrow.up") }
        }
    }
}

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt64(s, radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}
#endif
