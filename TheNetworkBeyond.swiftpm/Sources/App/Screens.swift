//
//  Screens.swift
//  The Network Beyond — launch, orbits, quiz and share screens
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

#if canImport(SwiftUI)
import SwiftUI

// MARK: - Launch (countdown, warp level, check-in, waitlist)

struct HomeView: View {
    @EnvironmentObject var store: FanStore
    @State private var email = ""
    @State private var consent = false
    /// 44 points at the default text size; grows and shrinks with the reader's text size.
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 44

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(Eotheverse.credit.uppercased())
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(Eotheverse.network).font(.system(size: titleSize, weight: .heavy)).lineSpacing(-4)

                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        CountdownCard(countdown: Countdown(now: context.date))
                    }

                    WarpCard(points: store.progress.points)

                    Button {
                        store.run({ try $0.checkIn(on: .now) }, success: "+5 · Checked in for today")
                    } label: {
                        Label("Daily check-in", systemImage: "checkmark.seal.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)

                    GroupBox("Get launch news") {
                        VStack(alignment: .leading, spacing: 12) {
                            if let joined = store.progress.waitlistEmail {
                                Label("You're on the list as \(joined)", systemImage: "envelope.badge.fill")
                            } else {
                                TextField("Email", text: $email)
                                    .textContentType(.emailAddress).keyboardType(.emailAddress)
                                    .textInputAutocapitalization(.never).textFieldStyle(.roundedBorder)
                                Toggle("Email me about the launch. I can unsubscribe anytime.", isOn: $consent)
                                    .font(.footnote)
                                Button("Join the waitlist (+50)") {
                                    store.run({ try $0.joinWaitlist(email: email, consent: consent) },
                                              success: "+50 · You're on the waitlist")
                                }
                                .buttonStyle(.bordered)
                                Text("Saved on this device for the prelaunch. Business inquiries: \(Eotheverse.businessEmail)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }

                    if let message = store.message {
                        Text(message).font(.callout.weight(.semibold)).foregroundStyle(.tint)
                    }

                    GroupBox("Questions, answered") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(FAQ.all) { item in
                                DisclosureGroup(item.question) {
                                    Text(item.answer).font(.callout).foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(LinearGradient(colors: [Color(hex: "#1A0B08"), Color(hex: "#7A1F0C")],
                                       startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            .toolbar {
                Menu {
                    Button("Reset my progress", role: .destructive) { store.reset() }
                } label: { Label("More", systemImage: "ellipsis.circle") }
            }
        }
    }
}

struct CountdownCard: View {
    let countdown: Countdown
    @ScaledMetric(relativeTo: .largeTitle) private var digitSize: CGFloat = 34

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(countdown.headline).font(.headline)
            if countdown.phase == .prelaunch {
                // Four across when they fit; two rows at the largest text sizes.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) {
                        unit(countdown.days, "days"); unit(countdown.hours, "hrs")
                        unit(countdown.minutes, "min"); unit(countdown.seconds, "sec")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 16) { unit(countdown.days, "days"); unit(countdown.hours, "hrs") }
                        HStack(spacing: 16) { unit(countdown.minutes, "min"); unit(countdown.seconds, "sec") }
                    }
                }
                // VoiceOver reads one sentence instead of eight separate numbers and labels.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(countdown.days) days, \(countdown.hours) hours, \(countdown.minutes) minutes and \(countdown.seconds) seconds to go")
            }
            Text("Launch · Friday, March 26, 2027").font(.footnote).foregroundStyle(.secondary)
        }
        .padding().frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
    private func unit(_ n: Int, _ label: String) -> some View {
        VStack { Text("\(n)").font(.system(size: digitSize, weight: .bold, design: .rounded)).monospacedDigit()
                 Text(label).font(.caption).foregroundStyle(.secondary) }
    }
}

struct WarpCard: View {
    let points: Int
    var body: some View {
        let level = WarpLevel.level(for: points)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(WarpLevel.name(for: points)).font(.title2.bold())
                Spacer()
                Text("\(points) pts").monospacedDigit().foregroundStyle(.secondary)
            }
            ProgressView(value: Double(level), total: 9)
            Text(WarpLevel.toNext(points).map { "\($0) points to the next warp level" } ?? "Maximum warp. See you at launch.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding().background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Orbits (vote which opens first)

struct OrbitsView: View {
    @EnvironmentObject var store: FanStore
    var body: some View {
        NavigationStack {
            List(Orbit.all) { orbit in
                Button {
                    store.run({ try $0.vote(for: orbit.id) }, success: "Voted for \(orbit.name) to open first")
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: orbit.symbol).font(.title2).frame(width: 44, height: 44)
                            .background(Color(hex: orbit.colorHex).opacity(0.25), in: Circle())
                            .foregroundStyle(Color(hex: orbit.colorHex))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(orbit.name).font(.headline)
                            Text(orbit.tagline).font(.subheadline).foregroundStyle(.secondary)
                            Text(orbit.status).font(.caption).foregroundStyle(.tertiary)
                        }
                        Spacer()
                        if store.progress.votedOrbit == orbit.id {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
                // The checkmark is visual only; VoiceOver hears "Selected" instead.
                .accessibilityAddTraits(store.progress.votedOrbit == orbit.id ? .isSelected : [])
            }
            .navigationTitle("Which orbit opens first?")
        }
    }
}

// MARK: - Quiz

struct QuizView: View {
    @EnvironmentObject var store: FanStore
    @State private var answers: [Int: Trait] = [:]
    @State private var result: Orbit?

    var body: some View {
        NavigationStack {
            Form {
                ForEach(Quiz.questions.indices, id: \.self) { i in
                    let q = Quiz.questions[i]
                    Section(q.prompt) {
                        ForEach(q.options.indices, id: \.self) { j in
                            let option = q.options[j]
                            Button {
                                answers[i] = option.trait
                            } label: {
                                HStack {
                                    Text(option.text)
                                    Spacer()
                                    if answers[i] == option.trait { Image(systemName: "largecircle.fill.circle").accessibilityHidden(true) }
                                }
                            }
                            .accessibilityAddTraits(answers[i] == option.trait ? .isSelected : [])
                        }
                    }
                }
                Section {
                    Button("Find my orbit") {
                        let ordered = Quiz.questions.indices.compactMap { answers[$0] }
                        store.run({ result = try $0.completeQuiz(ordered) }, success: "Orbit found")
                    }
                    .disabled(answers.count < Quiz.questions.count)
                    if let result {
                        Label("You're in \(result.name): \(result.tagline)", systemImage: result.symbol)
                            .foregroundStyle(Color(hex: result.colorHex))
                    }
                }
            }
            .navigationTitle("Find your orbit")
        }
    }
}

// MARK: - Share

struct ShareView: View {
    @EnvironmentObject var store: FanStore
    @State private var platform: Platform = .instagram

    var body: some View {
        NavigationStack {
            Form {
                Picker("Platform", selection: $platform) {
                    ForEach([Platform.instagram, .x, .threads, .facebook, .linkedin], id: \.self) { Text($0.rawValue) }
                }
                let caption = ShareKit.caption(for: platform,
                                               orbit: store.progress.quizOrbit.flatMap(Orbit.named),
                                               countdown: Countdown(now: .now))
                Section("Your caption · \(caption.count)/\(platform.captionLimit)") {
                    Text(caption).textSelection(.enabled)
                    ShareLink(item: caption) { Label("Share (+15)", systemImage: "square.and.arrow.up") }
                        .simultaneousGesture(TapGesture().onEnded { store.progress.recordShare() })
                }
                Section("Follow") {
                    ForEach(Eotheverse.handles, id: \.self) { h in
                        Link("\(h.platform.rawValue) · \(h.display)", destination: h.url)
                    }
                }
                Section("Your activity") {
                    ForEach(Array(store.progress.history.reversed().enumerated()), id: \.offset) { Text($0.element) }
                }
            }
            .navigationTitle("Share the countdown")
        }
    }
}
#endif
