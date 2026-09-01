//
//  APIService.swift
//  Hervive_APP
//

import Foundation

public enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int, message: String)
    case decodingError(Error)
    case serverError(String)
    
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "無效的伺服器網址"
        case .invalidResponse:
            return "伺服器回應異常"
        case .httpError(let statusCode, let message):
            return "HTTP 錯誤 (\(statusCode)): \(message)"
        case .decodingError(let error):
            return "資料解析失敗: \(error.localizedDescription)"
        case .serverError(let message):
            return message
        }
    }
}

public struct EmptyData: Codable {}

public struct DeviceTokenData: Codable {
    public let registered: Bool?
    public let device_token: String?
}

public struct APIStandardResponse<T: Codable>: Codable {
    public let success: Bool?
    public let message: String?
    public let error: String?
    public let data: T?
}

public final class APIService {
    public static let shared = APIService()
    
    private var session: URLSession
    
    private init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 40
        self.session = URLSession(configuration: configuration)
    }
    
    /// 取得目前儲存的 Token
    public var authToken: String? {
        get {
            return UserDefaults.standard.string(forKey: AppConfig.StorageKeys.adminToken)
        }
        set {
            if let token = newValue {
                UserDefaults.standard.set(token, forKey: AppConfig.StorageKeys.adminToken)
            } else {
                UserDefaults.standard.removeObject(forKey: AppConfig.StorageKeys.adminToken)
            }
        }
    }
    
    /// 上傳 Apple APNs Device Token 至後端伺服器
    public func uploadDeviceToken(_ token: String, environment: String = "sandbox") async {
        guard authToken != nil else {
            print("⚠️ 尚未登入，暫存 Device Token 待登入後上傳: \(token)")
            return
        }
        let body: [String: String] = [
            "device_token": token,
            "platform": "ios",
            "environment": environment
        ]
        do {
            let res: APIStandardResponse<DeviceTokenData> = try await request(
                path: "/api/admin/device-token",
                method: "POST",
                body: body
            )
            print("✅ 成功綁定 Apple APNs Device Token 至後端: \(res.data?.device_token ?? token)")
        } catch {
            print("❌ 上傳 Device Token 失敗:", error.localizedDescription)
        }
    }
    
    /// 通用 HTTP 請求
    public func request<T: Codable>(
        path: String,
        method: String = "GET",
        queryParams: [String: String]? = nil,
        body: (any Encodable)? = nil,
        customHeaders: [String: String]? = nil
    ) async throws -> T {
        var baseURLString = AppConfig.currentBaseURL
        if !baseURLString.hasPrefix("http://") && !baseURLString.hasPrefix("https://") {
            baseURLString = "https://" + baseURLString
        }
        
        guard var urlComponents = URLComponents(string: baseURLString + path) else {
            throw APIError.invalidURL
        }
        
        if let queryParams = queryParams, !queryParams.isEmpty {
            urlComponents.queryItems = queryParams.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        
        guard let url = urlComponents.url else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        if let token = authToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        if let customHeaders = customHeaders {
            for (k, v) in customHeaders {
                request.setValue(v, forHTTPHeaderField: k)
            }
        }
        
        if let body = body {
            let encoder = JSONEncoder()
            request.httpBody = try encoder.encode(body)
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        if httpResponse.statusCode < 200 || httpResponse.statusCode >= 300 {
            // 嘗試解析錯誤訊息
            if let errObj = try? JSONDecoder().decode(APIStandardResponse<[String: String]>.self, from: data),
               let msg = errObj.error ?? errObj.message {
                throw APIError.serverError(msg)
            }
            let rawStr = String(data: data, encoding: .utf8) ?? "未知錯誤"
            throw APIError.httpError(statusCode: httpResponse.statusCode, message: rawStr)
        }
        
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            // 嘗試解讀為標準包裝的 Response
            throw APIError.decodingError(error)
        }
    }
}
