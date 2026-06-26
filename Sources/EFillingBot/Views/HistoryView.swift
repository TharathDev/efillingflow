import SwiftUI
import Charts

struct HistoryView: View {
    @ObservedObject var historyManager = HistoryManager.shared
    @State private var selectedBatchID: UUID? = nil
    @State private var searchText: String = ""
    @State private var statusFilter: String = "All" // "All", "Success", "Warning", "Failed"
    @State private var showingClearConfirmation = false
    
    private let statuses = ["All", "Success", "Warning", "Failed"]
    
    private var sortedBatches: [ProcessingBatchResult] {
        historyManager.batches.sorted { $0.timestamp > $1.timestamp }
    }
    
    private var selectedBatch: ProcessingBatchResult? {
        historyManager.batches.first { $0.id == selectedBatchID } ?? sortedBatches.first
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func formatAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
    }
    
    var body: some View {
        HStack(spacing: 0) {
            // Left sidebar: list of batches
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Past Runs")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                    
                    if !historyManager.batches.isEmpty {
                        Button(action: { showingClearConfirmation = true }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                        .help("Clear History")
                        .confirmationDialog(
                            "Are you sure you want to clear all processing history?",
                            isPresented: $showingClearConfirmation,
                            titleVisibility: .visible
                        ) {
                            Button("Clear All", role: .destructive) {
                                historyManager.clear()
                                selectedBatchID = nil
                            }
                            Button("Cancel", role: .cancel) {}
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color(NSColor.windowBackgroundColor))
                
                Divider()
                
                if historyManager.batches.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "archivebox")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("No history recorded yet")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    List(sortedBatches, selection: $selectedBatchID) { batch in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: batch.type == "Invoice" ? "doc.text.fill" : "slider.horizontal.3")
                                    .foregroundColor(.blue)
                                Text("\(batch.type) Run")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                            
                            Text(formattedDate(batch.timestamp))
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            HStack(spacing: 10) {
                                Text("✅ \(batch.successCount)")
                                    .font(.caption)
                                    .foregroundColor(.green)
                                Text("❌ \(batch.failedCount)")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        .padding(.vertical, 4)
                        .tag(batch.id)
                    }
                    .listStyle(.sidebar)
                }
            }
            .frame(width: 250)
            .background(Color(NSColor.windowBackgroundColor))
            
            Divider()
            
            // Right panel: batch details
            if let batch = selectedBatch {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Title header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(batch.type) Processing Details")
                                    .font(.system(.title, design: .rounded))
                                    .fontWeight(.bold)
                                Text(formattedDate(batch.timestamp))
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        
                        // Statistical Card Grid
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 12) {
                            statCard(title: "Total Items", value: "\(batch.results.count)", color: .blue)
                            statCard(title: "Successful", value: "\(batch.successCount)", color: .green)
                            statCard(title: "Failed", value: "\(batch.failedCount)", color: .red)
                            statCard(title: "Warnings", value: "\(batch.results.filter { $0.status == "Warning" }.count)", color: .orange)
                            
                            let rate = batch.results.isEmpty ? 0.0 : (Double(batch.successCount) / Double(batch.results.count)) * 100.0
                            statCard(title: "Success Rate", value: String(format: "%.1f%%", rate), color: rate >= 90 ? .green : (rate >= 50 ? .orange : .red))
                        }
                        
                        // Chart View
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Success vs Fail Distribution")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            let chartData = getChartData(for: batch)
                            Chart {
                                ForEach(chartData) { item in
                                    BarMark(
                                        x: .value("Status", item.status),
                                        y: .value("Count", item.count)
                                    )
                                    .foregroundStyle(item.color)
                                    .annotation(position: .top) {
                                        Text("\(item.count)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .frame(height: 160)
                            .padding(.top, 10)
                        }
                        .padding(14)
                        .background(Color(NSColor.controlBackgroundColor).opacity(0.3))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                        )
                        
                        // Table area header
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Processed Records")
                                    .font(.headline)
                                Spacer()
                                
                                // Search bar
                                HStack {
                                    Image(systemName: "magnifyingglass")
                                        .foregroundColor(.secondary)
                                    TextField("Search ID or message...", text: $searchText)
                                        .textFieldStyle(.plain)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.secondary.opacity(0.1))
                                .cornerRadius(6)
                                .frame(width: 220)
                            }
                            
                            // Segmented control status filter
                            Picker("", selection: $statusFilter) {
                                ForEach(statuses, id: \.self) { status in
                                    Text(status).tag(status)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 320)
                            
                            // Detailed Table
                            let filteredResults = getFilteredResults(from: batch.results)
                            if filteredResults.isEmpty {
                                Text("No items match the current filters.")
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
                            } else {
                                VStack(spacing: 0) {
                                    // Table Header
                                    HStack {
                                        Text("Status").frame(width: 80, alignment: .leading)
                                        Text("Date").frame(width: 100, alignment: .leading)
                                        Text(batch.type == "Invoice" ? "Invoice No" : "Employee ID").frame(width: 130, alignment: .leading)
                                        Text("Amount").frame(width: 110, alignment: .trailing)
                                        Spacer().frame(width: 15)
                                        Text("Message").frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 10)
                                    .background(Color.secondary.opacity(0.15))
                                    
                                    Divider()
                                    
                                    // Rows
                                    ForEach(filteredResults) { item in
                                        HStack {
                                            // Status Badge
                                            HStack(spacing: 4) {
                                                Circle()
                                                    .fill(statusColor(for: item.status))
                                                    .frame(width: 6, height: 6)
                                                Text(item.status)
                                                    .font(.caption)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(statusColor(for: item.status))
                                            }
                                            .frame(width: 80, alignment: .leading)
                                            
                                            // Date
                                            Text(item.date)
                                                .font(.body)
                                                .frame(width: 100, alignment: .leading)
                                            
                                            // Item ID
                                            Text(item.itemId)
                                                .font(.system(.body, design: .monospaced))
                                                .fontWeight(.medium)
                                                .frame(width: 130, alignment: .leading)
                                            
                                            // Amount
                                            Text(formatAmount(item.amount))
                                                .font(.system(.body, design: .monospaced))
                                                .frame(width: 110, alignment: .trailing)
                                            
                                            Spacer().frame(width: 15)
                                            
                                            // Message
                                            Text(item.message)
                                                .font(.subheadline)
                                                .foregroundColor(item.status == "Failed" ? .red : (item.status == "Warning" ? .orange : .secondary))
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .lineLimit(2)
                                        }
                                        .padding(.vertical, 8)
                                        .padding(.horizontal, 10)
                                        
                                        Divider()
                                    }
                                }
                                .cornerRadius(6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "clock.arrow.2.circlepath")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary)
                    Text("Select a Run")
                        .font(.title)
                        .bold()
                    Text("Select a run from the sidebar to inspect its parameters and chart data.")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    // Stats card helper view
    private func statCard(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(.title2, design: .rounded))
                .fontWeight(.bold)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.2))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
    }
    
    // Filter helper
    private func getFilteredResults(from results: [ProcessedItemResult]) -> [ProcessedItemResult] {
        results.filter { item in
            // Search filter
            let matchesSearch = searchText.isEmpty ||
                item.itemId.localizedCaseInsensitiveContains(searchText) ||
                item.message.localizedCaseInsensitiveContains(searchText)
            
            // Status filter
            let matchesStatus = statusFilter == "All" || item.status == statusFilter
            
            return matchesSearch && matchesStatus
        }
    }
    
    // Status color helper
    private func statusColor(for status: String) -> Color {
        switch status {
        case "Success":
            return .green
        case "Warning":
            return .orange
        default:
            return .red
        }
    }
    
    // Chart item model and chart data generator
    struct ChartDataPoint: Identifiable {
        let id = UUID()
        let status: String
        let count: Int
        let color: Color
    }
    
    private func getChartData(for batch: ProcessingBatchResult) -> [ChartDataPoint] {
        let successCount = batch.successCount
        let warningCount = batch.results.filter { $0.status == "Warning" }.count
        let failedCount = batch.failedCount
        
        return [
            ChartDataPoint(status: "Success", count: successCount, color: .green),
            ChartDataPoint(status: "Warning", count: warningCount, color: .orange),
            ChartDataPoint(status: "Failed", count: failedCount, color: .red)
        ]
    }
}
