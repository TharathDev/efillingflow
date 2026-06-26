import SwiftUI

enum ActiveView: String, Hashable, CaseIterable {
    case invoices = "Invoice Processor"
    case salary = "Salary Processor"
    case history = "History"
    
    var iconName: String {
        switch self {
        case .invoices: return "doc.text.fill"
        case .salary: return "slider.horizontal.3"
        case .history: return "clock"
        }
    }
}

@main
struct EFillingBotApp: App {
    @State private var activeSelection: ActiveView? = .invoices
    
    var body: some Scene {
        WindowGroup {
            NavigationSplitView {
                VStack(spacing: 0) {
                    List(ActiveView.allCases, id: \.self, selection: $activeSelection) { viewOption in
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.blue.opacity(0.15))
                                    .frame(width: 28, height: 28)
                                Image(systemName: viewOption.iconName)
                                    .foregroundColor(.blue)
                                    .imageScale(.medium)
                            }
                            Text(viewOption.rawValue)
                                .font(.body)
                                .fontWeight(.medium)
                        }
                        .padding(.vertical, 4)
                        .tag(viewOption)
                    }
                    .listStyle(.sidebar)
                    
                    Spacer()
                    
                    Divider()
                        .padding(.horizontal, 12)
                    
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text("Ready")
                            .font(.body)
                            .foregroundColor(.primary)
                        Spacer()
                        Text("v1.0.0")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 280)
            } detail: {
                if let selection = activeSelection {
                    switch selection {
                    case .invoices:
                        InvoiceProcessorView()
                            .navigationTitle("")
                    case .salary:
                        SalaryProcessorView()
                            .navigationTitle("")
                    case .history:
                        HistoryView()
                            .navigationTitle("")
                    }
                } else {
                    Text("Select an option from the sidebar")
                        .foregroundColor(.secondary)
                        .font(.title)
                }
            }
            .frame(minWidth: 1100, minHeight: 700)
        }
        .windowStyle(.titleBar)
    }
}
