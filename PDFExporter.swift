//
//  PDFExporter.swift
//  Schedule Creator
//
//  Created on 9/16/25.
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers

class PDFExporter {
    static func generatePDF(from scheduleCreator: ScheduleCreator) -> Data? {
        let pdfMetaData = [
            kCGPDFContextCreator: "Wedding Schedule Creator",
            kCGPDFContextAuthor: "Schedule Creator App",
            kCGPDFContextTitle: "Wedding Hair & Makeup Schedule"
        ]

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // Letter size
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { context in
            context.beginPage()

            let attributes = [
                NSAttributedString.Key.font: NSFont.systemFont(ofSize: 24, weight: .bold)
            ]

            // Title
            let title = "Wedding Hair & Makeup Schedule"
            let titleSize = title.size(withAttributes: attributes)
            let titleRect = CGRect(
                x: (pageRect.width - titleSize.width) / 2,
                y: 50,
                width: titleSize.width,
                height: titleSize.height
            )
            title.draw(in: titleRect, withAttributes: attributes)

            // Completion Time
            let completionAttributes = [
                NSAttributedString.Key.font: NSFont.systemFont(ofSize: 16, weight: .semibold)
            ]
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            let completionText = "All services must be completed by: \(formatter.string(from: scheduleCreator.schedule.completionTime))"
            let completionRect = CGRect(x: 50, y: 120, width: pageRect.width - 100, height: 30)
            completionText.draw(in: completionRect, withAttributes: completionAttributes)

            // Schedule Table
            drawScheduleTable(context: context, scheduleCreator: scheduleCreator, startY: 170, pageRect: pageRect)

            // Artist Summary
            drawArtistSummary(context: context, scheduleCreator: scheduleCreator, startY: 450, pageRect: pageRect)
        }

        return data
    }

    private static func drawScheduleTable(context: UIGraphicsPDFRendererContext, scheduleCreator: ScheduleCreator, startY: CGFloat, pageRect: CGRect) {
        let tableRect = CGRect(x: 50, y: startY, width: pageRect.width - 100, height: 250)

        // Table Headers
        let headers = ["Time", "Artist", "Client", "Service"]
        let columnWidths = [150.0, 120.0, 150.0, 92.0]
        var currentX: CGFloat = tableRect.minX

        let headerAttributes = [
            NSAttributedString.Key.font: NSFont.systemFont(ofSize: 12, weight: .bold)
        ]

        for (index, header) in headers.enumerated() {
            let headerRect = CGRect(x: currentX, y: tableRect.minY, width: columnWidths[index], height: 20)
            header.draw(in: headerRect, withAttributes: headerAttributes)
            currentX += columnWidths[index]
        }

        // Draw line under headers
        context.cgContext.move(to: CGPoint(x: tableRect.minX, y: tableRect.minY + 25))
        context.cgContext.addLine(to: CGPoint(x: tableRect.maxX, y: tableRect.minY + 25))
        context.cgContext.strokePath()

        // Table Content
        let sortedSlots = scheduleCreator.schedule.timeSlots.sorted { $0.startTime < $1.startTime }
        let rowAttributes = [
            NSAttributedString.Key.font: NSFont.systemFont(ofSize: 11)
        ]

        var currentY = tableRect.minY + 35

        for slot in sortedSlots {
            currentX = tableRect.minX

            let formatter = DateFormatter()
            formatter.timeStyle = .short
            let timeRange = "\(formatter.string(from: slot.startTime)) - \(formatter.string(from: slot.endTime))"

            // Time
            let timeRect = CGRect(x: currentX, y: currentY, width: columnWidths[0], height: 20)
            timeRange.draw(in: timeRect, withAttributes: rowAttributes)
            currentX += columnWidths[0]

            // Artist
            let artistRect = CGRect(x: currentX, y: currentY, width: columnWidths[1], height: 20)
            (slot.artist?.name ?? "Unknown").draw(in: artistRect, withAttributes: rowAttributes)
            currentX += columnWidths[1]

            // Client
            let clientRect = CGRect(x: currentX, y: currentY, width: columnWidths[2], height: 20)
            let clientName = slot.client?.isBride == true ? "\(slot.client?.name ?? "Unknown") (BRIDE)" : (slot.client?.name ?? "Unknown")
            clientName.draw(in: clientRect, withAttributes: rowAttributes)
            currentX += columnWidths[2]

            // Service
            let serviceRect = CGRect(x: currentX, y: currentY, width: columnWidths[3], height: 20)
            slot.serviceType.rawValue.draw(in: serviceRect, withAttributes: rowAttributes)

            currentY += 25
        }
    }

    private static func drawArtistSummary(context: UIGraphicsPDFRendererContext, scheduleCreator: ScheduleCreator, startY: CGFloat, pageRect: CGRect) {
        let summaryRect = CGRect(x: 50, y: startY, width: pageRect.width - 100, height: 250)

        let titleAttributes = [
            NSAttributedString.Key.font: NSFont.systemFont(ofSize: 14, weight: .semibold)
        ]
        "Artist Assignments".draw(in: CGRect(x: summaryRect.minX, y: summaryRect.minY, width: 200, height: 20), withAttributes: titleAttributes)

        let contentAttributes = [
            NSAttributedString.Key.font: NSFont.systemFont(ofSize: 11)
        ]

        var currentY = summaryRect.minY + 30

        for artist in scheduleCreator.schedule.artists {
            let artistSlots = scheduleCreator.schedule.timeSlots
                .filter { $0.artist?.id == artist.id }
                .sorted { $0.startTime < $1.startTime }

            if !artistSlots.isEmpty {
                // Artist name
                let artistAttributes = [
                    NSAttributedString.Key.font: NSFont.systemFont(ofSize: 12, weight: .medium)
                ]
                artist.name.draw(in: CGRect(x: summaryRect.minX, y: currentY, width: 200, height: 20), withAttributes: artistAttributes)
                currentY += 25

                // Artist's appointments
                for slot in artistSlots {
                    let formatter = DateFormatter()
                    formatter.timeStyle = .short
                    let appointmentText = "• \(formatter.string(from: slot.startTime)) - \(slot.client?.name ?? "Unknown") (\(slot.serviceType.rawValue))"
                    appointmentText.draw(in: CGRect(x: summaryRect.minX + 20, y: currentY, width: summaryRect.width - 20, height: 20), withAttributes: contentAttributes)
                    currentY += 20
                }

                currentY += 10
            }
        }
    }
}

// MARK: - Export View Implementation
struct PDFExportView: View {
    @ObservedObject var scheduleCreator: ScheduleCreator
    @State private var showingSavePanel = false
    @State private var pdfData: Data?
    @State private var showingPreview = false
    @State private var showingSuccess = false
    @State private var savedFileName = ""

    var body: some View {
        VStack(spacing: 30) {
            Text("Export Schedule")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)

            if scheduleCreator.schedule.timeSlots.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)

                    Text("No schedule to export")
                        .font(.title2)
                        .foregroundColor(.secondary)

                    Text("Please generate a schedule first")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 20) {
                    // Export Options
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Export Options")
                            .font(.title2)
                            .fontWeight(.semibold)

                        HStack(spacing: 20) {
                            // PDF Export
                            ExportOptionCard(
                                title: "PDF",
                                icon: "doc.richtext",
                                description: "Export as PDF document",
                                action: exportAsPDF
                            )

                            // Preview
                            ExportOptionCard(
                                title: "Preview",
                                icon: "eye",
                                description: "Preview before exporting",
                                action: previewPDF
                            )

                            // Print
                            ExportOptionCard(
                                title: "Print",
                                icon: "printer",
                                description: "Print schedule directly",
                                action: printSchedule
                            )
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)

                    // Schedule Summary
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Schedule Summary")
                            .font(.headline)

                        HStack {
                            Label("\(scheduleCreator.schedule.clients.count) clients", systemImage: "person.2")
                            Spacer()
                            Label("\(scheduleCreator.schedule.artists.count) artists", systemImage: "paintbrush")
                            Spacer()
                            Label("\(scheduleCreator.schedule.timeSlots.count) appointments", systemImage: "calendar")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }

                Spacer()
            }
        }
        .padding()
        .alert("Export Successful", isPresented: $showingSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Schedule exported as \(savedFileName)")
        }
        .sheet(isPresented: $showingPreview) {
            if let pdfData = pdfData {
                PDFPreviewView(pdfData: pdfData)
            }
        }
    }

    private func exportAsPDF() {
        guard let data = PDFExporter.generatePDF(from: scheduleCreator) else { return }
        pdfData = data

        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [UTType.pdf]
        savePanel.nameFieldStringValue = "wedding_schedule.pdf"

        savePanel.begin { result in
            if result == .OK {
                guard let url = savePanel.url else { return }

                do {
                    try data.write(to: url)
                    savedFileName = url.lastPathComponent
                    showingSuccess = true
                } catch {
                    print("Error saving PDF: \(error)")
                }
            }
        }
    }

    private func previewPDF() {
        guard let data = PDFExporter.generatePDF(from: scheduleCreator) else { return }
        pdfData = data
        showingPreview = true
    }

    private func printSchedule() {
        guard let data = PDFExporter.generatePDF(from: scheduleCreator) else { return }

        let printInfo = NSPrintInfo.shared
        printInfo.topMargin = 20
        printInfo.bottomMargin = 20
        printInfo.leftMargin = 20
        printInfo.rightMargin = 20

        let printOperation = NSPrintOperation(view: NSHostingView(rootView: EmptyView()), printInfo: printInfo)
        printOperation.runModal(for: NSApp.mainWindow!, delegate: nil, didRun: nil, contextInfo: nil)
    }
}

// MARK: - Export Option Card
struct ExportOptionCard: View {
    let title: String
    let icon: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundColor(.accentColor)

                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(width: 150, height: 120)
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
        .onHover { isHovered in
            if isHovered {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

// MARK: - PDF Preview View
struct PDFPreviewView: View {
    let pdfData: Data
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            HStack {
                Text("PDF Preview")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Done") {
                    dismiss()
                }
            }
            .padding()

            PDFKitView(data: pdfData)
                .frame(minWidth: 600, minHeight: 800)
        }
    }
}

// MARK: - PDFKit View
struct PDFKitView: NSViewRepresentable {
    let data: Data

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = PDFDocument(data: data)
        pdfView.autoScales = true
        return pdfView
    }

    func updateNSView(_ nsView: PDFView, context: Context) {
        nsView.document = PDFDocument(data: data)
    }
}