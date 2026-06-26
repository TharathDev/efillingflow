import SwiftUI

struct TerminalOutputView: View {
    let logs: [LogLine]
    let onClear: () -> Void
    
    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "terminal")
                        .foregroundColor(.secondary)
                    Text("Terminal Output")
                        .font(.headline)
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    Button(action: onClear) {
                        Text("Clear")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.secondary.opacity(0.15))
                            .cornerRadius(4)
                    }
                    .buttonStyle(.plain)
                    .help("Clear Terminal Logs")
                    
                    Button(action: {}) {
                        Image(systemName: "arrow.up.left.and.down.right")
                            .font(.caption)
                            .padding(4)
                            .background(Color.secondary.opacity(0.15))
                            .cornerRadius(4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(red: 0.08, green: 0.10, blue: 0.13))
            
            Divider()
            
            // Console area
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        if logs.isEmpty {
                            HStack(alignment: .top, spacing: 6) {
                                Text("[\(formattedTime(Date()))] Ready to process...")
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundColor(.green)
                            }
                            .padding(.vertical, 4)
                        } else {
                            ForEach(logs) { log in
                                HStack(alignment: .top, spacing: 6) {
                                    Text("[\(formattedTime(log.timestamp))]")
                                        .font(.system(.body, design: .monospaced))
                                        .foregroundColor(.secondary.opacity(0.7))
                                    
                                    Text(log.message)
                                        .font(.system(.body, design: .monospaced))
                                        .foregroundColor(textColor(for: log.type))
                                }
                                .id(log.id)
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Color(red: 0.05, green: 0.07, blue: 0.09))
                .onChange(of: logs.count) { _ in
                    if let lastLog = logs.last {
                        withAnimation {
                            proxy.scrollTo(lastLog.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .frame(minHeight: 180, maxHeight: .infinity)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
        )
    }
    
    private func textColor(for type: LogType) -> Color {
        switch type {
        case .info:
            return .white
        case .processing:
            return .yellow
        case .success:
            return .green
        case .error:
            return .red
        }
    }
}
