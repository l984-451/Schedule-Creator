//
//  ScheduleView.swift
//  Schedule Creator
//
//  Created on 9/16/25.
//

import SwiftUI

struct ScheduleDisplayView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @State private var hasGeneratedSchedule = false
    @State private var showingError = false

    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Generated Schedule")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)

            // Generate Schedule Button
            if !hasGeneratedSchedule || scheduleCreator.schedule.timeSlots.isEmpty {
                VStack(spacing: 20) {
                    Text("No schedule generated yet")
                        .font(.title2)
                        .foregroundColor(.secondary)

                    Button(action: generateSchedule) {
                        Label("Generate Schedule", systemImage: "calendar.badge.plus")
                            .font(.headline)
                    }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .disabled(scheduleCreator.schedule.artists.isEmpty || scheduleCreator.schedule.clients.isEmpty)

                    if scheduleCreator.schedule.artists.isEmpty || scheduleCreator.schedule.clients.isEmpty {
                        Text("Please add at least one artist and one client")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Schedule Table
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Completion Time Header
                        HStack {
                            Text("All services must be completed by:")
                                .font(.headline)
                            Text(scheduleCreator.schedule.completionTime, style: .time)
                                .font(.headline)
                                .foregroundColor(.blue)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)

                        // Schedule Timeline
                        ScheduleTimelineView(timeSlots: scheduleCreator.schedule.timeSlots)

                        // Artist Summary
                        ArtistSummaryView(scheduleCreator: scheduleCreator)
                    }
                    .padding()
                }

                // Regenerate Button
                Button(action: generateSchedule) {
                    Label("Regenerate Schedule", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .alert("Schedule Error", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(scheduleCreator.errorMessage ?? "An error occurred while generating the schedule")
        }
    }

    private func generateSchedule() {
        _ = scheduleCreator.createSchedule()
        hasGeneratedSchedule = true

        if scheduleCreator.errorMessage != nil {
            showingError = true
        }
    }
}

// MARK: - Schedule Timeline View
struct ScheduleTimelineView: View {
    let timeSlots: [TimeSlot]

    var sortedSlots: [TimeSlot] {
        timeSlots.sorted { $0.startTime < $1.startTime }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Time")
                    .frame(width: 150, alignment: .leading)
                    .font(.headline)
                Text("Artist")
                    .frame(width: 150, alignment: .leading)
                    .font(.headline)
                Text("Client")
                    .frame(width: 200, alignment: .leading)
                    .font(.headline)
                Text("Service")
                    .frame(width: 150, alignment: .leading)
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(Color.gray.opacity(0.2))

            // Time Slots
            ForEach(sortedSlots, id: \.id) { slot in
                TimeSlotRowView(slot: slot)
                    .background(sortedSlots.firstIndex(where: { $0.id == slot.id })! % 2 == 0 ? Color.clear : Color.gray.opacity(0.05))
            }
        }
        .background(Color.white)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Time Slot Row View
struct TimeSlotRowView: View {
    let slot: TimeSlot

    var timeRange: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "\(formatter.string(from: slot.startTime)) - \(formatter.string(from: slot.endTime))"
    }

    var body: some View {
        HStack {
            Text(timeRange)
                .frame(width: 150, alignment: .leading)
                .font(.system(.body, design: .monospaced))

            Text(slot.artist?.name ?? "Unknown")
                .frame(width: 150, alignment: .leading)

            HStack(spacing: 4) {
                Text(slot.client?.name ?? "Unknown")
                if slot.client?.isBride == true {
                    Text("BRIDE")
                        .font(.caption)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Color.pink)
                        .foregroundColor(.white)
                        .cornerRadius(3)
                }
            }
            .frame(width: 200, alignment: .leading)

            Text(slot.serviceType.rawValue)
                .frame(width: 150, alignment: .leading)
                .foregroundColor(serviceColor(for: slot.serviceType))

            Spacer()
        }
        .padding()
    }

    private func serviceColor(for type: ServiceType) -> Color {
        switch type {
        case .hair:
            return .orange
        case .makeup:
            return .purple
        case .brideFull:
            return .pink
        }
    }
}

// MARK: - Artist Summary View
struct ArtistSummaryView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Artist Assignments")
                .font(.title2)
                .fontWeight(.semibold)

            ForEach(scheduleCreator.schedule.artists, id: \.id) { artist in
                let artistSlots = scheduleCreator.schedule.timeSlots
                    .filter { $0.artist?.id == artist.id }
                    .sorted { $0.startTime < $1.startTime }

                if !artistSlots.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(artist.name)
                            .font(.headline)

                        ForEach(artistSlots, id: \.id) { slot in
                            HStack {
                                Text("•")
                                Text(slot.startTime, style: .time)
                                    .font(.system(.body, design: .monospaced))
                                Text("-")
                                Text("\(slot.client?.name ?? "Unknown")")
                                Text("(\(slot.serviceType.rawValue))")
                                    .foregroundColor(.secondary)
                            }
                            .padding(.leading, 20)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.gray.opacity(0.05))
                    .cornerRadius(8)
                }
            }
        }
    }
}