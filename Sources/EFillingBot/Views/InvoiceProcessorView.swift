import SwiftUI

struct InvoiceProcessorView: View {
    @State private var textJsContent: String = ""
    @State private var jsonData: String = ""
    @State private var isProcessing: Bool = false
    @State private var logs: [LogLine] = []
    
    var body: some View {
        GeometryReader { geometry in
            let isWide = geometry.size.width > 800
            
            if isWide {
                HStack(spacing: 0) {
                    ScrollView {
                        inputsForm
                            .padding(20)
                    }
                    .frame(width: geometry.size.width * 0.60)
                    
                    Divider()
                    
                    TerminalOutputView(logs: logs, onClear: { logs.removeAll() })
                        .padding(20)
                        .frame(width: geometry.size.width * 0.40)
                        .frame(maxHeight: .infinity)
                }
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        inputsForm
                        
                        Divider()
                        
                        TerminalOutputView(logs: logs, onClear: { logs.removeAll() })
                            .frame(height: 350)
                    }
                    .padding(15)
                }
            }
        }
    }
    
    private var inputsForm: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Invoice Processor")
                        .font(.system(.title, design: .rounded))
                        .fontWeight(.bold)
                    Text("Extract, validate and process invoice data")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button(action: {}) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.title3)
                        .padding(6)
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 5)
            
            // Card 1: Meta Data
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 24, height: 24)
                            Text("1")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }
                        
                        Image(systemName: "code.square.fill")
                            .foregroundColor(.blue)
                            .imageScale(.large)
                        
                        Text("Meta Data (Fetch Code)")
                            .font(.headline)
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 8) {
                        Button(action: {
                            if let pasted = NSPasteboard.general.string(forType: .string) {
                                textJsContent = pasted
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "doc.on.clipboard")
                                Text("Paste")
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.blue.opacity(0.8), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: { textJsContent = "" }) {
                            HStack(spacing: 4) {
                                Image(systemName: "trash")
                                Text("Clear")
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.red.opacity(0.8), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                HStack(alignment: .top, spacing: 0) {
                    VStack {
                        Text("1")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary.opacity(0.4))
                            .padding(.top, 8)
                    }
                    .frame(width: 30)
                    .background(Color.secondary.opacity(0.05))
                    
                    TextEditor(text: $textJsContent)
                        .font(.system(.body, design: .monospaced))
                        .frame(height: 180)
                }
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                )
                
                validationMessageView(for: metaDataValidation)
            }
            .padding(14)
            .background(Color(NSColor.controlBackgroundColor).opacity(0.3))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
            )
            
            // Card 2: JSON Data
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 24, height: 24)
                            Text("2")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }
                        
                        Image(systemName: "curlybraces.square.fill")
                            .foregroundColor(.blue)
                            .imageScale(.large)
                        
                        Text("JSON Data (Invoice Array)")
                            .font(.headline)
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 8) {
                        Button(action: {
                            if let pasted = NSPasteboard.general.string(forType: .string) {
                                if let formatted = formatJSON(pasted) {
                                    jsonData = formatted
                                } else {
                                    jsonData = pasted
                                }
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "doc.on.clipboard")
                                Text("Paste")
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.blue.opacity(0.8), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: { jsonData = "" }) {
                            HStack(spacing: 4) {
                                Image(systemName: "trash")
                                Text("Clear")
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.red.opacity(0.8), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                HStack(alignment: .top, spacing: 0) {
                    VStack {
                        Text("1")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary.opacity(0.4))
                            .padding(.top, 8)
                    }
                    .frame(width: 30)
                    .background(Color.secondary.opacity(0.05))
                    
                    TextEditor(text: $jsonData)
                        .font(.system(.body, design: .monospaced))
                        .frame(height: 220)
                }
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                )
                
                validationMessageView(for: jsonDataValidation)
            }
            .padding(14)
            .background(Color(NSColor.controlBackgroundColor).opacity(0.3))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
            )
            
            // Action Button
            VStack(spacing: 8) {
                Button(action: runInvoiceProcessor) {
                    HStack {
                        if isProcessing {
                            ProgressView()
                                .controlSize(.small)
                                .padding(.trailing, 5)
                        } else {
                            Image(systemName: "play.fill")
                                .imageScale(.medium)
                        }
                        Text(isProcessing ? "Processing..." : "Process Invoices")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundColor(.white)
                    .background(
                        LinearGradient(
                            colors: [Color.blue, Color(red: 0.1, green: 0.3, blue: 0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .disabled(isProcessing || !isInputsValid)
                
                Text("Validate and process invoice data based on the provided inputs.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 5)
        }
    }

    
    private var metaDataValidation: InputValidationResult {
        let clean = textJsContent.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            return .empty
        }
        do {
            let _ = try ProcessingEngine.shared.extractRequestData(from: clean)
            let type = clean.lowercased().contains("curl ") ? "cURL" : "Fetch"
            return .valid(message: "Valid \(type) command.")
        } catch {
            return .invalid(reason: error.localizedDescription)
        }
    }
    
    private var jsonDataValidation: InputValidationResult {
        let clean = jsonData.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            return .empty
        }
        
        let sanitizedJSON = clean
            .replacingOccurrences(of: "“", with: "\"")
            .replacingOccurrences(of: "”", with: "\"")
            .replacingOccurrences(of: "‘", with: "'")
            .replacingOccurrences(of: "’", with: "'")
            
        guard let data = sanitizedJSON.data(using: .utf8) else {
            return .invalid(reason: "Invalid text encoding. Must be UTF-8.")
        }
        
        do {
            let jsonObject = try JSONSerialization.jsonObject(with: data)
            if let array = jsonObject as? [[String: Any]] {
                return .valid(message: "Valid JSON array with \(array.count) item\(array.count == 1 ? "" : "s").")
            } else if let _ = jsonObject as? [String: Any] {
                return .invalid(reason: "Expected a JSON array (list of objects starting with '['), but got a single JSON object.")
            } else {
                return .invalid(reason: "Expected a JSON array (list of objects starting with '[').")
            }
        } catch {
            return .invalid(reason: error.localizedDescription)
        }
    }
    
    private var isInputsValid: Bool {
        if case .valid = metaDataValidation, case .valid = jsonDataValidation {
            return true
        }
        return false
    }
    
    @ViewBuilder
    private func validationMessageView(for result: InputValidationResult) -> some View {
        switch result {
        case .empty:
            EmptyView()
        case .valid(let message):
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .imageScale(.small)
                Text(message)
                    .font(.caption)
                    .foregroundColor(.green)
            }
            .padding(.horizontal, 4)
            .padding(.top, 2)
        case .invalid(let reason):
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                    .imageScale(.small)
                    .padding(.top, 1)
                Text(reason)
                    .font(.caption)
                    .foregroundColor(.red)
                    .lineLimit(nil)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 4)
            .padding(.top, 2)
        }
    }

    private func statusColor(for status: String) -> Color {
        switch status {
        case "Success":
            return .green
        case "Warning":
            return .yellow
        default:
            return .red
        }
    }
    
    private func formatJSON(_ raw: String) -> String? {
        guard let data = raw.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data),
              let prettyData = try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted]),
              let prettyString = String(data: prettyData, encoding: .utf8) else {
            return nil
        }
        return prettyString
    }
    
    private func runInvoiceProcessor() {
        // Clear terminal
        logs.removeAll()
        isProcessing = true
        
        // Parse invoices JSON
        // Parse invoices JSON and sanitize smart quotes
        let sanitizedJSON = jsonData
            .replacingOccurrences(of: "“", with: "\"")
            .replacingOccurrences(of: "”", with: "\"")
            .replacingOccurrences(of: "‘", with: "'")
            .replacingOccurrences(of: "’", with: "'")
        
        guard let data = sanitizedJSON.data(using: .utf8),
              let invoices = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            logs.append(LogLine(message: "Error: Invalid JSON Data. Expected a list of invoice objects.", type: .error))
            isProcessing = false
            return
        }
        
        Task {
            do {
                let _ = try await ProcessingEngine.shared.processInvoices(
                    textJsContent: textJsContent,
                    jsonData: invoices,
                    progressCallback: { msg, type in
                        DispatchQueue.main.async {
                            logs.append(LogLine(message: msg, type: type))
                        }
                    }
                )
                DispatchQueue.main.async {
                    isProcessing = false
                }
            } catch {
                DispatchQueue.main.async {
                    logs.append(LogLine(message: "Failed processing: \(error.localizedDescription)", type: .error))
                    isProcessing = false
                }
            }
        }
    }
}
