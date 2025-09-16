//
//  ScheduleCreator.swift
//  Schedule Creator
//
//  Created on 9/16/25.
//

import Foundation

class ScheduleCreator: ObservableObject {
    @Published var schedule: Schedule
    @Published var errorMessage: String?

    init(completionTime: Date) {
        self.schedule = Schedule(completionTime: completionTime)
    }

    func calculateStartTime() -> Date? {
        guard let bride = schedule.clients.first(where: { $0.isBride }) else {
            errorMessage = "No bride found in client list"
            return nil
        }

        let totalMinutes = schedule.clients.reduce(0) { $0 + $1.serviceTime }

        guard !schedule.artists.isEmpty else {
            errorMessage = "No artists available"
            return nil
        }

        let minArtists = schedule.artists.count
        let bufferMinutes = 30

        var estimatedDuration = (totalMinutes / minArtists) + bufferMinutes
        estimatedDuration = max(estimatedDuration, 180) // Ensure enough time for bride

        return schedule.completionTime.addingTimeInterval(TimeInterval(-estimatedDuration * 60))
    }

    func createSchedule() -> [TimeSlot] {
        schedule.timeSlots.removeAll()
        errorMessage = nil

        // Sort clients: bride first, then by total service time
        let sortedClients = schedule.clients.sorted { client1, client2 in
            if client1.isBride != client2.isBride {
                return client1.isBride
            }
            return client1.serviceTime > client2.serviceTime
        }

        guard let startTime = calculateStartTime() else {
            return []
        }

        // Track artist availability
        var artistNextAvailable: [UUID: Date] = [:]
        for artist in schedule.artists {
            artistNextAvailable[artist.id] = startTime
        }

        for client in sortedClients {
            if client.isBride {
                // Bride always gets first artist for 3 hours
                guard let artist = schedule.artists.first else {
                    errorMessage = "No artists available for bride"
                    return []
                }

                let brideStartTime = schedule.completionTime.addingTimeInterval(-180 * 60)

                let slot = TimeSlot(
                    artist: artist,
                    client: client,
                    serviceType: .brideFull,
                    startTime: brideStartTime,
                    duration: 180
                )
                schedule.timeSlots.append(slot)
                artistNextAvailable[artist.id] = slot.endTime

            } else {
                // Schedule hair first if needed
                if client.needsHair {
                    let availableArtists = schedule.artists
                        .filter { $0.canDoHair }
                        .compactMap { artist in
                            if let nextTime = artistNextAvailable[artist.id] {
                                return (artist, nextTime)
                            }
                            return nil
                        }

                    guard let (artist, nextTime) = availableArtists.min(by: { $0.1 < $1.1 }) else {
                        errorMessage = "No hair artist available for \(client.name)"
                        return []
                    }

                    let latestStart = schedule.completionTime.addingTimeInterval(-45 * 60)
                    let startTime = min(nextTime, latestStart)

                    let slot = TimeSlot(
                        artist: artist,
                        client: client,
                        serviceType: .hair,
                        startTime: startTime,
                        duration: 45
                    )
                    schedule.timeSlots.append(slot)
                    artistNextAvailable[artist.id] = slot.endTime
                }

                // Then schedule makeup if needed
                if client.needsMakeup {
                    let availableArtists = schedule.artists
                        .filter { $0.canDoMakeup }
                        .compactMap { artist in
                            if let nextTime = artistNextAvailable[artist.id] {
                                return (artist, nextTime)
                            }
                            return nil
                        }

                    guard let (artist, nextTime) = availableArtists.min(by: { $0.1 < $1.1 }) else {
                        errorMessage = "No makeup artist available for \(client.name)"
                        return []
                    }

                    var adjustedNextTime = nextTime

                    // If client also had hair, ensure makeup starts after hair
                    if client.needsHair,
                       let hairSlot = schedule.timeSlots.first(where: { $0.client?.id == client.id && $0.serviceType == .hair }) {
                        adjustedNextTime = max(nextTime, hairSlot.endTime)
                    }

                    let latestStart = schedule.completionTime.addingTimeInterval(-45 * 60)
                    let startTime = min(adjustedNextTime, latestStart)

                    let slot = TimeSlot(
                        artist: artist,
                        client: client,
                        serviceType: .makeup,
                        startTime: startTime,
                        duration: 45
                    )
                    schedule.timeSlots.append(slot)
                    artistNextAvailable[artist.id] = slot.endTime
                }
            }
        }

        optimizeSchedule()
        return schedule.timeSlots
    }

    private func optimizeSchedule() {
        // Sort by client priority (bride first) and end time
        schedule.timeSlots.sort { slot1, slot2 in
            let isBride1 = slot1.client?.isBride ?? false
            let isBride2 = slot2.client?.isBride ?? false

            if isBride1 != isBride2 {
                return isBride1
            }
            return slot1.endTime > slot2.endTime
        }

        // Work backwards from completion time
        for (index, slot) in schedule.timeSlots.enumerated() {
            if slot.client?.isBride == true {
                // Bride should finish exactly at completion time
                slot.startTime = schedule.completionTime.addingTimeInterval(TimeInterval(-slot.duration * 60))
            } else {
                // Others should finish as close to completion time as possible
                let idealEnd = schedule.completionTime
                var idealStart = idealEnd.addingTimeInterval(TimeInterval(-slot.duration * 60))

                // Check artist availability
                let artistSlots = schedule.timeSlots.filter { $0.artist?.id == slot.artist?.id && $0.id != slot.id }
                for otherSlot in artistSlots {
                    if otherSlot.startTime <= idealStart && idealStart < otherSlot.endTime {
                        // Conflict - adjust start time
                        idealStart = otherSlot.startTime.addingTimeInterval(TimeInterval(-slot.duration * 60))
                    }
                }

                // Ensure hair comes before makeup for same client
                if slot.serviceType == .makeup && slot.client?.needsHair == true {
                    if let hairSlot = schedule.timeSlots.first(where: {
                        $0.client?.id == slot.client?.id && $0.serviceType == .hair
                    }) {
                        if idealStart < hairSlot.endTime {
                            idealStart = hairSlot.endTime
                        }
                    }
                }

                slot.startTime = idealStart
            }
        }
    }
}