import Foundation

class ProcessingEngine {
    static let shared = ProcessingEngine()
    
    private init() {}
    
    // Parse metadata to extract request info
    func extractRequestData(from fetchString: String) throws -> ExtractedRequestData {
        let cleanInput = fetchString.trimmingCharacters(in: .whitespacesAndNewlines)
        print("[DEBUG] Parsing Meta Data String (length: \(cleanInput.count) characters)")
        
        let startSample = String(cleanInput.prefix(120)).replacingOccurrences(of: "\n", with: " ")
        let endSample = String(cleanInput.suffix(120)).replacingOccurrences(of: "\n", with: " ")
        
        let isCurl = cleanInput.lowercased().contains("curl ")
        
        let url: URL
        let xsrfToken: String
        let cookie: String
        let bodyTemplate: [String: Any]
        
        if isCurl {
            print("[DEBUG] Parsing as cURL command")
            
            // Extract URL (allow optional single/double/escaped quotes around it)
            let urlPattern = #"https?://[^\s'",\\]+"#
            guard let urlRegex = try? NSRegularExpression(pattern: urlPattern),
                  let urlMatch = urlRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let urlRange = Range(urlMatch.range(at: 0), in: cleanInput),
                  let parsedUrl = URL(string: String(cleanInput[urlRange])) else {
                let errMsg = "Failed to parse URL from cURL command"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 1, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            url = parsedUrl
            print("[DEBUG] Parsed URL: \(url)")
            
            // Extract x-xsrf-token: case-insensitive, optional quotes (OPTIONAL)
            var parsedToken = ""
            let xsrfPattern = #"(?i)x-xsrf-token(?:\\?"|')?\s*:\s*(?:\\?"|')?([^"'\n\r\\]+)"#
            if let xsrfRegex = try? NSRegularExpression(pattern: xsrfPattern),
               let xsrfMatch = xsrfRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
               let tokenRange = Range(xsrfMatch.range(at: 1), in: cleanInput) {
                parsedToken = String(cleanInput[tokenRange]).trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "'", with: "").replacingOccurrences(of: "\"", with: "")
                print("[DEBUG] Parsed x-xsrf-token: \(parsedToken)")
            } else {
                print("[DEBUG] x-xsrf-token not found in cURL headers. Proceeding without it.")
            }
            xsrfToken = parsedToken
            
            // Extract cookie: case-insensitive, optional quotes (supporting -b or --cookie flags)
            let cookiePattern = #"(?i)(?:-b|--cookie)\s+(?:\$?'|")?([^'"]+)"#
            guard let cookieRegex = try? NSRegularExpression(pattern: cookiePattern),
                  let cookieMatch = cookieRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let cookieRange = Range(cookieMatch.range(at: 1), in: cleanInput) else {
                let errMsg = "Failed to parse cookie from cURL command. Make sure the cURL command includes the -b or --cookie parameter."
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 3, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            cookie = String(cleanInput[cookieRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            print("[DEBUG] Parsed cookie length: \(cookie.count)")
            
            // Extract body JSON object {...}
            let bodyPattern = #"(?i)--data(?:-raw|-binary|-ascii)?\s*(?:'|")?\\?\s*(\{.*?\})\s*\\?(?:'|")?"#
            guard let bodyRegex = try? NSRegularExpression(pattern: bodyPattern, options: [.dotMatchesLineSeparators]),
                  let bodyMatch = bodyRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let bodyRange = Range(bodyMatch.range(at: 1), in: cleanInput) else {
                let errMsg = "Failed to parse body JSON from cURL command. Make sure request has a payload."
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 4, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            let rawBody = String(cleanInput[bodyRange])
            
            // Clean and unescape JSON quotes
            var cleanedBody = rawBody
            cleanedBody = cleanedBody
                .replacingOccurrences(of: #"\\\""#, with: #"\""#)
                .replacingOccurrences(of: #"\""#, with: #"""#)
                .replacingOccurrences(of: #"\n"#, with: "\n")
                .replacingOccurrences(of: #"\r"#, with: "\r")
                .replacingOccurrences(of: #"\t"#, with: "\t")
                .replacingOccurrences(of: #"\\"#, with: #"\"#)
            
            guard let data = cleanedBody.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                let errMsg = "Failed to parse body JSON from cURL body template as valid JSON"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 5, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            bodyTemplate = json
            print("[DEBUG] Parsed cURL body JSON successfully")
            
        } else {
            print("[DEBUG] Parsing as fetch syntax")
            
            // Check if token exists in the text at all
            let lowercasedInput = cleanInput.lowercased()
            if !lowercasedInput.contains("x-xsrf-token") {
                let errMsg = "Failed to parse x-xsrf-token: The key 'x-xsrf-token' is NOT present in the pasted text. \n\n💡 TIP: Chrome often strips cookies and tokens from 'Copy as fetch' for security. Try copying the request using 'Copy as cURL' instead, then paste that cURL command here. It contains all headers!"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 2, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            
            // Extract URL (allow optional escaped backslashes or quotes around it)
            let urlPattern = #"https?://[^\s",\\]+"#
            guard let urlRegex = try? NSRegularExpression(pattern: urlPattern),
                  let urlMatch = urlRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let urlRange = Range(urlMatch.range(at: 0), in: cleanInput),
                  let parsedUrl = URL(string: String(cleanInput[urlRange])) else {
                let errMsg = "Failed to parse URL. Pasted input must be the full Fetch Code starting with fetch(\"https://...\"). Your input starts with: '\(startSample)...'"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 1, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            url = parsedUrl
            print("[DEBUG] Successfully parsed URL: \(url)")
            
            // Extract x-xsrf-token: case-insensitive, optional escaped quotes
            let xsrfPattern = #"(?i)x-xsrf-token(?:\\?"|')?\s*:\s*(?:\\?"|')?([^"'\\]+)"#
            guard let xsrfRegex = try? NSRegularExpression(pattern: xsrfPattern),
                  let xsrfMatch = xsrfRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let tokenRange = Range(xsrfMatch.range(at: 1), in: cleanInput) else {
                let errMsg = "Failed to parse x-xsrf-token. Make sure you copy and paste the FULL Fetch Code (including headers), not just the request body payload. Your input starts with: '\(startSample)...' and ends with: '...\(endSample)'"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 2, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            xsrfToken = String(cleanInput[tokenRange])
            print("[DEBUG] Successfully parsed x-xsrf-token: \(xsrfToken)")
            
            // Extract cookie: case-insensitive, optional escaped quotes
            let cookiePattern = #"(?i)cookie(?:\\?"|')?\s*:\s*(?:\\?"|')?((?:[^"'\\]|\\.)+)"#
            guard let cookieRegex = try? NSRegularExpression(pattern: cookiePattern),
                  let cookieMatch = cookieRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let cookieRange = Range(cookieMatch.range(at: 1), in: cleanInput) else {
                let errMsg = "Failed to parse cookie header. Your input starts with: '\(startSample)...' and ends with: '...\(endSample)'"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 3, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            cookie = String(cleanInput[cookieRange])
            print("[DEBUG] Successfully parsed cookie (length: \(cookie.count))")
            
            // Extract body: case-insensitive, optional escaped quotes
            let bodyPattern = #"(?i)body(?:\\?"|')?\s*:\s*(?:\\?"|')?(.*?[^\\])(?:\\?"|')"#
            guard let bodyRegex = try? NSRegularExpression(pattern: bodyPattern, options: [.dotMatchesLineSeparators]),
                  let bodyMatch = bodyRegex.firstMatch(in: cleanInput, range: NSRange(cleanInput.startIndex..., in: cleanInput)),
                  let bodyRange = Range(bodyMatch.range(at: 1), in: cleanInput) else {
                let errMsg = "Failed to parse body JSON from Meta Data. Your input starts with: '\(startSample)...' and ends with: '...\(endSample)'"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 4, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            let rawBody = String(cleanInput[bodyRange])
            print("[DEBUG] Successfully parsed raw body (length: \(rawBody.count))")
            
            // Clean and unescape JSON quotes
            var cleanedBody = rawBody
            if cleanedBody.hasPrefix(#"\""#) && cleanedBody.hasSuffix(#"\""#) {
                cleanedBody = String(cleanedBody.dropFirst(2).dropLast(2))
            }
            cleanedBody = cleanedBody
                .replacingOccurrences(of: #"\\\""#, with: #"\""#)
                .replacingOccurrences(of: #"\""#, with: #"""#)
                .replacingOccurrences(of: #"\n"#, with: "\n")
                .replacingOccurrences(of: #"\r"#, with: "\r")
                .replacingOccurrences(of: #"\t"#, with: "\t")
                .replacingOccurrences(of: #"\\"#, with: #"\"#)
            
            guard let data = cleanedBody.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                let errMsg = "Failed to parse Meta Data body as valid JSON object. Your input starts with: '\(startSample)...'"
                print("[ERROR] \(errMsg)")
                throw NSError(domain: "ProcessingEngine", code: 5, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            bodyTemplate = json
            print("[DEBUG] Successfully parsed body JSON object")
        }
        
        return ExtractedRequestData(url: url, xsrfToken: xsrfToken, cookie: cookie, bodyTemplate: bodyTemplate)
    }
    
    // Fetch Company Info (TIN)
    private func fetchCompanyInfo(tin: String, headers: [String: String]) async throws -> (id: String, taxpayerType: Int) {
        let isBranch = tin.contains("-")
        let urlString = isBranch ? API_URLS.COMPANY_INFO : API_URLS.NON_TAXPAYER
        guard let url = URL(string: urlString) else {
            throw NSError(domain: "ProcessingEngine", code: 6, userInfo: [NSLocalizedDescriptionKey: "Invalid Company Info URL"])
        }
        
        let type = isBranch ? 1 : 2
        let bodyDict: [String: Any] = isBranch ? ["TIN": tin, "TYPE": type] : ["TIN": tin]
        let bodyData = try JSONSerialization.data(withJSONObject: bodyDict)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = bodyData
        for (key, val) in headers {
            request.setValue(val, forHTTPHeaderField: key)
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NSError(domain: "ProcessingEngine", code: 7, userInfo: [NSLocalizedDescriptionKey: "HTTP error fetching company info"])
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataObj = json["DATA"] as? [String: Any] else {
            throw NSError(domain: "ProcessingEngine", code: 8, userInfo: [NSLocalizedDescriptionKey: "Invalid response format for company info"])
        }
        
        let idStr: String
        if let idInt = dataObj["ID"] as? Int {
            idStr = String(idInt)
        } else if let idVal = dataObj["ID"] as? String {
            idStr = idVal
        } else {
            throw NSError(domain: "ProcessingEngine", code: 9, userInfo: [NSLocalizedDescriptionKey: "ID not found in company info"])
        }
        
        return (idStr, type)
    }
    
    // Fetch Employee Info (TIN)
    private func fetchEmployeeInfo(tin: String, headers: [String: String]) async throws -> String {
        guard let url = URL(string: API_URLS.SALARY_INFO) else {
            throw NSError(domain: "ProcessingEngine", code: 10, userInfo: [NSLocalizedDescriptionKey: "Invalid Salary Info URL"])
        }
        
        let bodyDict: [String: Any] = ["TIN": tin, "RESIDENCE_TYPE": 1]
        let bodyData = try JSONSerialization.data(withJSONObject: bodyDict)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = bodyData
        for (key, val) in headers {
            request.setValue(val, forHTTPHeaderField: key)
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NSError(domain: "ProcessingEngine", code: 11, userInfo: [NSLocalizedDescriptionKey: "HTTP error fetching employee info"])
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataObj = json["DATA"] as? [String: Any] else {
            throw NSError(domain: "ProcessingEngine", code: 12, userInfo: [NSLocalizedDescriptionKey: "Invalid response format for employee info"])
        }
        
        let idStr: String
        if let idInt = dataObj["ID"] as? Int {
            idStr = String(idInt)
        } else if let idVal = dataObj["ID"] as? String {
            idStr = idVal
        } else {
            throw NSError(domain: "ProcessingEngine", code: 13, userInfo: [NSLocalizedDescriptionKey: "ID not found in employee info"])
        }
        
        return idStr
    }
    
    // Process Invoices
    func processInvoices(textJsContent: String, jsonData: [[String: Any]], progressCallback: @escaping (String, LogType) -> Void) async throws -> ProcessingBatchResult {
        let printCallback: (String, LogType) -> Void = { msg, type in
            print("[InvoiceProcessor] \(msg)")
            progressCallback(msg, type)
        }
        
        printCallback("\n=== Start Processing Invoices ===\n", .info)
        
        // Parse metadata
        let metadata: ExtractedRequestData
        do {
            metadata = try extractRequestData(from: textJsContent)
        } catch {
            printCallback("Failed to parse Meta Data: \(error.localizedDescription)", .error)
            throw error
        }
        
        var headers: [String: String] = [
            "accept": "application/json, text/plain, */*",
            "accept-language": "en-US,en;q=0.9",
            "content-type": "application/json;charset=UTF-8",
            "sec-fetch-dest": "empty",
            "sec-fetch-mode": "cors",
            "sec-fetch-site": "same-origin",
            "x-requested-with": "XMLHttpRequest",
            "cookie": metadata.cookie,
            "referrer": "https://efiling.tax.gov.kh/gdtefilingweb/entry/purchase-sale/PZXAr702MNle"
        ]
        if !metadata.xsrfToken.isEmpty {
            headers["x-xsrf-token"] = metadata.xsrfToken
        }
        
        var successful: [ProcessedItemResult] = []
        var failedCount = 0
        var successCount = 0
        
        // Validate date format and consistency
        let dateRegex = try NSRegularExpression(pattern: #"^\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$"#)
        var baseYearMonth: String? = nil
        
        for invoice in jsonData {
            let invNo = (invoice["INV_NO"] as? String) ?? "Unknown"
            let invDate = (invoice["INV_DATE"] as? String) ?? ""
            let totalAmtStr = (invoice["TOTAL_AMT"] as? String) ?? "0"
            let totalAmt = Double(totalAmtStr.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0.0
            
            // Check date format
            let range = NSRange(invDate.startIndex..., in: invDate)
            if dateRegex.firstMatch(in: invDate, range: range) == nil {
                printCallback("Processing INV_NO \(invNo): Failed - Invalid date format (\(invDate))", .error)
                successful.append(ProcessedItemResult(itemId: invNo, date: invDate, amount: totalAmt, status: "Failed", message: "Invalid date format"))
                failedCount += 1
                continue
            }
            
            let currentYearMonth = String(invDate.prefix(7)) // YYYY-MM
            if baseYearMonth == nil {
                baseYearMonth = currentYearMonth
            }
            
            if currentYearMonth != baseYearMonth {
                printCallback("Processing INV_NO \(invNo): Failed - Mismatched month/year (\(invDate))", .error)
                successful.append(ProcessedItemResult(itemId: invNo, date: invDate, amount: totalAmt, status: "Failed", message: "Mismatched month/year"))
                failedCount += 1
                continue
            }
            
            // Clone invoice so we can edit fields
            var processedInvoice = invoice
            var taxpayerType = metadata.bodyTemplate["TAXPAYER_TYPE"] as? Int ?? 2
            
            // Fetch company info if ITEM_ID exists
            if let itemId = invoice["ITEM_ID"] as? String, !itemId.isEmpty {
                print("[InvoiceProcessor] Fetching company info for \(itemId)...")
                do {
                    let companyInfo = try await fetchCompanyInfo(tin: itemId, headers: headers)
                    processedInvoice["ITEM_ID"] = companyInfo.id
                    taxpayerType = companyInfo.taxpayerType
                    print("[InvoiceProcessor] Fetched company info: ID = \(companyInfo.id), TYPE = \(companyInfo.taxpayerType)")
                } catch {
                    printCallback("Processing INV_NO \(invNo): Failed - Unable to fetch company info for ITEM_ID \(itemId): \(error.localizedDescription)", .error)
                    successful.append(ProcessedItemResult(itemId: invNo, date: invDate, amount: totalAmt, status: "Failed", message: "Fetch company info failed"))
                    failedCount += 1
                    continue
                }
            }
            
            // Prepare body
            var requestBody = metadata.bodyTemplate
            requestBody["TAXPAYER_TYPE"] = taxpayerType
            
            // Merge invoice fields into requestBody
            for (key, val) in processedInvoice {
                if key == "TOTAL_AMT" || key == "ACCOM_AMT" {
                    if let strVal = val as? String {
                        let cleaned = strVal.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                        requestBody[key] = Double(cleaned) ?? 0.0
                    } else if let numVal = val as? Double {
                        requestBody[key] = numVal
                    } else if let intVal = val as? Int {
                        requestBody[key] = Double(intVal)
                    }
                } else if let strVal = val as? String {
                    requestBody[key] = strVal.trimmingCharacters(in: .whitespacesAndNewlines)
                } else {
                    requestBody[key] = val
                }
            }
            
            // Send request
            do {
                var request = URLRequest(url: metadata.url)
                request.httpMethod = "POST"
                request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
                for (key, val) in headers {
                    request.setValue(val, forHTTPHeaderField: key)
                }
                
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    throw NSError(domain: "ProcessingEngine", code: 14, userInfo: [NSLocalizedDescriptionKey: "Server returned non-200 status code"])
                }
                
                let responseJson = (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
                let resultMsg = (responseJson["RSLT_MSG"] as? String) ?? "OK"
                
                printCallback("Processing INV_NO \(invNo): Status - \(resultMsg)", .success)
                successful.append(ProcessedItemResult(itemId: invNo, date: invDate, amount: totalAmt, status: resultMsg == "OK" ? "Success" : "Warning", message: resultMsg))
                successCount += 1
            } catch {
                printCallback("Processing INV_NO \(invNo): Failed - \(error.localizedDescription)", .error)
                successful.append(ProcessedItemResult(itemId: invNo, date: invDate, amount: totalAmt, status: "Failed", message: error.localizedDescription))
                failedCount += 1
            }
        }
        
        printCallback("\n=== Processing Summary ===\n", .info)
        printCallback("✅ Successfully Processed: \(successCount)", .success)
        printCallback("❌ Failed Invoices: \(failedCount)", .error)
        printCallback("\n=== End of Processing ===", .info)
        
        let batchResult = ProcessingBatchResult(type: "Invoice", results: successful, successCount: successCount, failedCount: failedCount)
        HistoryManager.shared.addBatch(batchResult)
        return batchResult
    }
    
    // Process Salaries
    func processSalary(textJsContent: String, jsonData: [[String: Any]], progressCallback: @escaping (String, LogType) -> Void) async throws -> ProcessingBatchResult {
        let printCallback: (String, LogType) -> Void = { msg, type in
            print("[SalaryProcessor] \(msg)")
            progressCallback(msg, type)
        }
        
        printCallback("\n=== Start Processing Salaries ===\n", .info)
        
        // Parse metadata
        let metadata: ExtractedRequestData
        do {
            metadata = try extractRequestData(from: textJsContent)
        } catch {
            printCallback("Failed to parse Meta Data: \(error.localizedDescription)", .error)
            throw error
        }
        
        var headers: [String: String] = [
            "accept": "application/json, text/plain, */*",
            "content-type": "application/json;charset=UTF-8",
            "x-requested-with": "XMLHttpRequest",
            "cookie": metadata.cookie
        ]
        if !metadata.xsrfToken.isEmpty {
            headers["x-xsrf-token"] = metadata.xsrfToken
        }
        
        var successful: [ProcessedItemResult] = []
        var failedCount = 0
        var successCount = 0
        
        let month = (metadata.bodyTemplate["MONTH"] as? String) ?? ""
        let year = (metadata.bodyTemplate["YEAR"] as? String) ?? ""
        let batchDate = month.isEmpty ? "Salary Run" : "\(month)/\(year)"
        
        for salary in jsonData {
            let empId = (salary["EMP_ID"] as? String) ?? "Unknown"
            let salaryAmtStr = (salary["SALARY_AMT"] as? String) ?? "0"
            let salaryAmt = Double(salaryAmtStr.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0.0
            var processedSalary = salary
            
            // Fetch employee info if EMP_ID exists
            if !empId.isEmpty && empId != "Unknown" {
                print("[SalaryProcessor] Fetching employee info for \(empId)...")
                do {
                    let newEmpId = try await fetchEmployeeInfo(tin: empId, headers: headers)
                    processedSalary["EMP_ID"] = newEmpId
                    print("[SalaryProcessor] Fetched employee info: ID = \(newEmpId)")
                } catch {
                    printCallback("Processing EMP_ID \(empId): Failed - Fetch employee info failed: \(error.localizedDescription)", .error)
                    successful.append(ProcessedItemResult(itemId: empId, date: batchDate, amount: salaryAmt, status: "Failed", message: "Fetch employee info failed"))
                    failedCount += 1
                    continue
                }
            }
            
            // Prepare body
            var requestBody = metadata.bodyTemplate
            
            // Merge salary fields into requestBody
            for (key, val) in processedSalary {
                if key == "SALARY_AMT" {
                    if let strVal = val as? String {
                        let cleaned = strVal.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                        requestBody[key] = Double(cleaned) ?? 0.0
                    } else if let numVal = val as? Double {
                        requestBody[key] = numVal
                    } else if let intVal = val as? Int {
                        requestBody[key] = Double(intVal)
                    }
                } else if let strVal = val as? String {
                    requestBody[key] = strVal.trimmingCharacters(in: .whitespacesAndNewlines)
                } else {
                    requestBody[key] = val
                }
            }
            
            // Send request
            do {
                var request = URLRequest(url: metadata.url)
                request.httpMethod = "POST"
                request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
                for (key, val) in headers {
                    request.setValue(val, forHTTPHeaderField: key)
                }
                
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    throw NSError(domain: "ProcessingEngine", code: 15, userInfo: [NSLocalizedDescriptionKey: "Server returned non-200 status code"])
                }
                
                let responseJson = (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
                let resultMsg = (responseJson["RSLT_MSG"] as? String) ?? "OK"
                
                printCallback("Processing EMP_ID \(empId): Status - \(resultMsg)", .success)
                successful.append(ProcessedItemResult(itemId: empId, date: batchDate, amount: salaryAmt, status: resultMsg == "OK" ? "Success" : "Warning", message: resultMsg))
                successCount += 1
            } catch {
                printCallback("Processing EMP_ID \(empId): Failed - \(error.localizedDescription)", .error)
                successful.append(ProcessedItemResult(itemId: empId, date: batchDate, amount: salaryAmt, status: "Failed", message: error.localizedDescription))
                failedCount += 1
            }
        }
        
        printCallback("\n=== Processing Summary ===\n", .info)
        printCallback("✅ Successfully Processed: \(successCount)", .success)
        printCallback("❌ Failed Salaries: \(failedCount)", .error)
        printCallback("\n=== End of Processing ===", .info)
        
        let batchResult = ProcessingBatchResult(type: "Salary", results: successful, successCount: successCount, failedCount: failedCount)
        HistoryManager.shared.addBatch(batchResult)
        return batchResult
    }
}
