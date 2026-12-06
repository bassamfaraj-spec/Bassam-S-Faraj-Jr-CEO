//
//  DeviceHub.swift
//  Bassam S Faraj Jr CEO
//
//  The owner's devices, Apple signing identity and scheduled runs, as the
//  Bassam System knows them. A device is "connected" only when the system has
//  a fresh report from it; listing a device does not mean the system controls it.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

public enum DeviceConnection: String, Codable, Sendable {
    case reporting          // the system has a fresh read-only report from it
    case notConnected       // known, but nothing has been read from it yet
    case outOfScope         // the system does not control this kind of device
}

public struct HubDevice: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let role: String
    public let connection: DeviceConnection
    public let nextStep: String
}

public struct SigningCertificate: Codable, Equatable, Sendable {
    public let serial: String
    public let validFrom: String
    public let validUntil: String
}

public struct SigningIdentity: Codable, Equatable, Sendable {
    public let name: String
    public let teamID: String
    public let certificates: [SigningCertificate]

    /// The latest expiry among the certificates.
    public var validUntil: String { certificates.map(\.validUntil).max() ?? "" }
}

public struct ScheduledRun: Codable, Equatable, Sendable {
    public let name: String
    public let schedule: String
    public let does: String
}

public enum DeviceHub {
    public static let devices: [HubDevice] = [
        HubDevice(id: "macbook-air", name: "MacBook Air (Mac14,15, 8 GB)", role: "Runs the Bassam System, builds the apps, signs them",
                  connection: .notConnected, nextStep: "Pull the branch and run scripts/mac/start-bassam-system.sh"),
        HubDevice(id: "iphone", name: "iPhone", role: "Runs The Network Beyond app",
                  connection: .notConnected, nextStep: "Plug in, choose it in Xcode, press Run"),
        HubDevice(id: "ipad", name: "iPad", role: "Runs The Network Beyond app in Swift Playgrounds",
                  connection: .notConnected, nextStep: "Open TheNetworkBeyond.swiftpm in Swift Playgrounds"),
        HubDevice(id: "toshiba-hd", name: "Toshiba hard drive (Time Machine)", role: "Independent encrypted backup (FAR-019)",
                  connection: .notConnected, nextStep: "Plug it in and run scripts/mac/backup-check.sh"),
        HubDevice(id: "ethernet", name: "Ethernet", role: "Wired network for the Mac",
                  connection: .outOfScope, nextStep: "Nothing to do in the Bassam System"),
        HubDevice(id: "homekit", name: "HomeKit devices", role: "Home accessories",
                  connection: .outOfScope, nextStep: "Name one task for them first; the system does not control accessories"),
    ]

    public static let signing = SigningIdentity(
        name: "Apple Development: Bassam Faraj (243LBRDV4W)", teamID: "M86Q5S763K",
        certificates: [
            SigningCertificate(serial: "4D584460E43158B412F3BFC51F6BDB8F", validFrom: "2026-06-05", validUntil: "2027-06-05"),
            SigningCertificate(serial: "31AC0254423EB062190D3D846A70F497", validFrom: "2026-06-07", validUntil: "2027-06-07"),
            SigningCertificate(serial: "1077412E6BCA50A8D1B5D94C460E4714", validFrom: "2026-08-09", validUntil: "2027-08-09"),
        ])

    public static let runs: [ScheduledRun] = [
        ScheduledRun(name: "Bassam morning run", schedule: "Every day, 6:13 AM Eastern (ready before 6:30)",
                     does: "Tests the system, runs the briefing, network and P1 register, refreshes the control panels, checks scheduled posts, then gives the morning brief."),
    ]
}
