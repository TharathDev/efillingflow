import Foundation

struct API_URLS {
    static let SALARY_INFO = "https://efiling.tax.gov.kh/gdtefilingweb/salary/gettaxpayerinfo-api"
    static let COMPANY_INFO = "https://efiling.tax.gov.kh/gdtefilingweb/company/info"
    static let NON_TAXPAYER = "https://efiling.tax.gov.kh/gdtefilingweb/api/nontaxpayer"
}

struct ExtractedRequestData {
    let url: URL
    let xsrfToken: String
    let cookie: String
    let bodyTemplate: [String: Any]
}

struct ProcessedItemResult: Identifiable, Codable {
    var id: String { itemId }
    let itemId: String
    let date: String
    let amount: Double
    let status: String // "Success", "Warning", "Failed"
    let message: String
}

struct ProcessingBatchResult: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let type: String // "Invoice" or "Salary"
    let results: [ProcessedItemResult]
    let successCount: Int
    let failedCount: Int
    
    init(type: String, results: [ProcessedItemResult], successCount: Int, failedCount: Int) {
        self.id = UUID()
        self.timestamp = Date()
        self.type = type
        self.results = results
        self.successCount = successCount
        self.failedCount = failedCount
    }
}

class HistoryManager: ObservableObject {
    static let shared = HistoryManager()
    @Published var batches: [ProcessingBatchResult] = []
    
    private init() {
        loadHistory()
    }
    
    func addBatch(_ batch: ProcessingBatchResult) {
        DispatchQueue.main.async {
            self.batches.append(batch)
            self.saveHistory()
        }
    }
    
    func clear() {
        DispatchQueue.main.async {
            self.batches.removeAll()
            self.saveHistory()
        }
    }
    
    private var fileURL: URL {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let appSupportDir = paths[0].appendingPathComponent("EFillingBot", isDirectory: true)
        try? FileManager.default.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
        return appSupportDir.appendingPathComponent("history.json")
    }
    
    func saveHistory() {
        if let data = try? JSONEncoder().encode(batches) {
            try? data.write(to: fileURL)
        }
    }
    
    func loadHistory() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([ProcessingBatchResult].self, from: data) {
            self.batches = decoded
        }
    }
}

enum LogType {
    case info
    case processing
    case success
    case error
}

struct LogLine: Identifiable {
    let id = UUID()
    let timestamp = Date()
    let message: String
    let type: LogType
}

enum InputValidationResult {
    case empty
    case valid(message: String)
    case invalid(reason: String)
}
