//
//  ContentView.swift
//  Schedule Creator
//
//  Created by Bain Gurley on 9/16/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var completionTime = Date()
    @StateObject private var scheduleCreator = ScheduleCreator(completionTime: Date())
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView(selection: $selectedTab) {
            // Setup Tab
            SetupView(scheduleCreator: scheduleCreator, completionTime: $completionTime)
                .tabItem {
                    Label("Setup", systemImage: "person.3.fill")
                }
                .tag(0)

            // Schedule Tab
            ScheduleView(scheduleCreator: scheduleCreator)
                .tabItem {
                    Label("Schedule", systemImage: "calendar")
                }
                .tag(1)

            // Export Tab
            ExportView(scheduleCreator: scheduleCreator)
                .tabItem {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .tag(2)
        }
        .frame(minWidth: 900, minHeight: 600)
        .onChange(of: completionTime) { _, newValue in
            scheduleCreator.schedule.completionTime = newValue
        }
    }
}

// MARK: - Setup View
struct SetupView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @Binding var completionTime: Date

    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Wedding Hair & Makeup Schedule Creator")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)

            // Completion Time Picker
            HStack {
                Text("Completion Time:")
                    .font(.headline)
                DatePicker("", selection: $completionTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.field)
                    .frame(width: 150)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)

            // Content Area
            HSplitView {
                // Artists Section
                VStack {
                    Text("Artists")
                        .font(.title2)
                        .fontWeight(.semibold)
                    ArtistListView(scheduleCreator: scheduleCreator)
                }
                .frame(minWidth: 300)

                // Clients Section
                VStack {
                    Text("Clients")
                        .font(.title2)
                        .fontWeight(.semibold)
                    ClientListView(scheduleCreator: scheduleCreator)
                }
                .frame(minWidth: 300)
            }
            .padding()

            Spacer()
        }
        .padding()
    }
}

// MARK: - Artist List View
struct ArtistListView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @State private var showingAddArtist = false

    var body: some View {
        VStack {
            List {
                ForEach(scheduleCreator.schedule.artists, id: \.id) { artist in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(artist.name)
                                .font(.headline)
                            Text(artist.skillsDescription)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: {
                            scheduleCreator.schedule.removeArtist(artist)
                        }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }
            }
            .frame(minHeight: 200)

            Button(action: { showingAddArtist = true }) {
                Label("Add Artist", systemImage: "plus.circle.fill")
            }
            .sheet(isPresented: $showingAddArtist) {
                AddArtistView(scheduleCreator: scheduleCreator)
            }
        }
    }
}

// MARK: - Client List View
struct ClientListView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @State private var showingAddClient = false

    var body: some View {
        VStack {
            List {
                ForEach(scheduleCreator.schedule.clients, id: \.id) { client in
                    HStack {
                        VStack(alignment: .leading) {
                            HStack {
                                Text(client.name)
                                    .font(.headline)
                                if client.isBride {
                                    Text("BRIDE")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.pink)
                                        .foregroundColor(.white)
                                        .cornerRadius(4)
                                }
                            }
                            Text(client.servicesDescription)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(client.serviceTime) minutes")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: {
                            scheduleCreator.schedule.removeClient(client)
                        }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }
            }
            .frame(minHeight: 200)

            Button(action: { showingAddClient = true }) {
                Label("Add Client", systemImage: "plus.circle.fill")
            }
            .sheet(isPresented: $showingAddClient) {
                AddClientView(scheduleCreator: scheduleCreator)
            }
        }
    }
}

// MARK: - Add Artist View
struct AddArtistView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @State private var name = ""
    @State private var canDoHair = true
    @State private var canDoMakeup = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Add Artist")
                .font(.title2)
                .fontWeight(.semibold)

            TextField("Artist Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 250)

            VStack(alignment: .leading, spacing: 10) {
                Toggle("Can do Hair", isOn: $canDoHair)
                Toggle("Can do Makeup", isOn: $canDoMakeup)
            }

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape)

                Button("Add") {
                    let artist = Artist(name: name, canDoHair: canDoHair, canDoMakeup: canDoMakeup)
                    scheduleCreator.schedule.addArtist(artist)
                    dismiss()
                }
                .keyboardShortcut(.return)
                .disabled(name.isEmpty || (!canDoHair && !canDoMakeup))
            }
        }
        .padding()
        .frame(width: 350, height: 250)
    }
}

// MARK: - Add Client View
struct AddClientView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @State private var name = ""
    @State private var needsHair = true
    @State private var needsMakeup = true
    @State private var isBride = false
    @State private var clientType = "Attendant"
    @Environment(\.dismiss) private var dismiss

    let clientTypes = ["Bride", "Attendant", "Mother of Bride", "Mother of Groom", "Flower Girl", "Other"]

    var body: some View {
        VStack(spacing: 20) {
            Text("Add Client")
                .font(.title2)
                .fontWeight(.semibold)

            Picker("Client Type", selection: $clientType) {
                ForEach(clientTypes, id: \.self) { type in
                    Text(type).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 400)
            .onChange(of: clientType) { _, newValue in
                isBride = (newValue == "Bride")
                if newValue == "Bride" {
                    needsHair = true
                    needsMakeup = true
                    name = "Bride"
                } else if newValue == "Flower Girl" {
                    needsHair = true
                    needsMakeup = false
                    name = "Flower Girl"
                } else {
                    name = newValue
                }
            }

            if clientType == "Other" {
                TextField("Client Name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 250)
            }

            VStack(alignment: .leading, spacing: 10) {
                Toggle("Needs Hair", isOn: $needsHair)
                    .disabled(isBride)
                Toggle("Needs Makeup", isOn: $needsMakeup)
                    .disabled(isBride)
            }

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape)

                Button("Add") {
                    let client = Client(name: name, needsHair: needsHair, needsMakeup: needsMakeup, isBride: isBride)
                    scheduleCreator.schedule.addClient(client)
                    dismiss()
                }
                .keyboardShortcut(.return)
                .disabled(name.isEmpty || (!needsHair && !needsMakeup))
            }
        }
        .padding()
        .frame(width: 450, height: 300)
    }
}

// Schedule View wrapper
struct ScheduleView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator

    var body: some View {
        ScheduleDisplayView(scheduleCreator: scheduleCreator)
    }
}

// Export View wrapper
struct ExportView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator

    var body: some View {
        PDFExportView(scheduleCreator: scheduleCreator)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Artist.self, Client.self, TimeSlot.self, Schedule.self], inMemory: true)
}
