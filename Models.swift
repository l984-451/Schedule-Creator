//
//  Models.swift
//  Schedule Creator
//
//  Created on 9/16/25.
//

import Foundation
import SwiftData

// MARK: - Artist Model
@Model
final class Artist {
    var id: UUID
    var name: String
    var canDoHair: Bool
    var canDoMakeup: Bool

    init(name: String, canDoHair: Bool, canDoMakeup: Bool) {
        self.id = UUID()
        self.name = name
        self.canDoHair = canDoHair
        self.canDoMakeup = canDoMakeup
    }

    var skillsDescription: String {
        var skills: [String] = []
        if canDoHair { skills.append("Hair") }
        if canDoMakeup { skills.append("Makeup") }
        return skills.joined(separator: ", ")
    }
}

// MARK: - Client Model
@Model
final class Client {
    var id: UUID
    var name: String
    var needsHair: Bool
    var needsMakeup: Bool
    var isBride: Bool

    init(name: String, needsHair: Bool, needsMakeup: Bool, isBride: Bool = false) {
        self.id = UUID()
        self.name = name
        self.needsHair = needsHair
        self.needsMakeup = needsMakeup
        self.isBride = isBride
    }

    var serviceTime: Int {
        if isBride {
            return 180 // 3 hours for bride
        }
        var time = 0
        if needsHair { time += 45 }
        if needsMakeup { time += 45 }
        return time
    }

    var servicesDescription: String {
        if isBride {
            return "Full Bridal Services"
        }
        var services: [String] = []
        if needsHair { services.append("Hair") }
        if needsMakeup { services.append("Makeup") }
        return services.joined(separator: " & ")
    }
}

// MARK: - TimeSlot Model
enum ServiceType: String, Codable {
    case hair = "Hair"
    case makeup = "Makeup"
    case brideFull = "Full Bridal Services"
}

@Model
final class TimeSlot {
    var id: UUID
    var artist: Artist?
    var client: Client?
    var serviceTypeRaw: String
    var startTime: Date
    var duration: Int // in minutes

    var serviceType: ServiceType {
        get { ServiceType(rawValue: serviceTypeRaw) ?? .hair }
        set { serviceTypeRaw = newValue.rawValue }
    }

    var endTime: Date {
        startTime.addingTimeInterval(TimeInterval(duration * 60))
    }

    init(artist: Artist, client: Client, serviceType: ServiceType, startTime: Date, duration: Int) {
        self.id = UUID()
        self.artist = artist
        self.client = client
        self.serviceTypeRaw = serviceType.rawValue
        self.startTime = startTime
        self.duration = duration
    }
}

// MARK: - Schedule Model
@Model
final class Schedule {
    var id: UUID
    var completionTime: Date
    var artists: [Artist]
    var clients: [Client]
    var timeSlots: [TimeSlot]
    var createdAt: Date

    init(completionTime: Date) {
        self.id = UUID()
        self.completionTime = completionTime
        self.artists = []
        self.clients = []
        self.timeSlots = []
        self.createdAt = Date()
    }

    func addArtist(_ artist: Artist) {
        artists.append(artist)
    }

    func addClient(_ client: Client) {
        clients.append(client)
    }

    func removeArtist(_ artist: Artist) {
        artists.removeAll { $0.id == artist.id }
    }

    func removeClient(_ client: Client) {
        clients.removeAll { $0.id == client.id }
    }
}