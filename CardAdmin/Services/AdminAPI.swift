import Foundation

/// 卡密管理 API 客户端
final class AdminAPI: ObservableObject {
    static let shared = AdminAPI()

    /// 服务器地址（可改）
    @Published var serverURL: String {
        didSet { UserDefaults.standard.set(serverURL, forKey: "card_server_url") }
    }
    /// 管理令牌
    @Published var token: String {
        didSet { UserDefaults.standard.set(token, forKey: "card_admin_token") }
    }
    /// 是否已登录
    @Published var isLoggedIn: Bool = false

    private init() {
        serverURL = UserDefaults.standard.string(forKey: "card_server_url") ?? "http://47.100.207.19/card"
        token = UserDefaults.standard.string(forKey: "card_admin_token") ?? ""
        isLoggedIn = !token.isEmpty
    }

    private func endpoint(_ path: String) -> URL {
        var s = serverURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if !path.hasPrefix("/") {
            s += "/"
        }
        s += path
        return URL(string: s)!
    }

    // MARK: - 登录

    func login(password: String) async throws -> Bool {
        var req = URLRequest(url: endpoint("/api/admin/login"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["password": password])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.badStatus
        }
        let result = try JSONDecoder().decode(LoginResult.self, from: data)
        if result.ok {
            token = result.token ?? ""
            isLoggedIn = true
            return true
        }
        return false
    }

    func logout() {
        token = ""
        isLoggedIn = false
        UserDefaults.standard.removeObject(forKey: "card_admin_token")
    }

    // MARK: - 卡密列表

    func fetchCards() async throws -> CardsResult {
        var req = URLRequest(url: endpoint("/api/admin/cards"))
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.unauthorized
        }
        return try JSONDecoder().decode(CardsResult.self, from: data)
    }

    // MARK: - 生成卡密

    func generate(plan: String, count: Int, note: String) async throws -> GenerateResult {
        var req = URLRequest(url: endpoint("/api/admin/generate"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        let body: [String: Any] = ["plan": plan, "count": count, "note": note]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await URLSession.shared.data(for: req)
        return try JSONDecoder().decode(GenerateResult.self, from: data)
    }

    // MARK: - 封禁 / 解封 / 删除

    func ban(cardKey: String) async throws {
        try await adminAction("/api/admin/ban", cardKey: cardKey)
    }

    func unban(cardKey: String) async throws {
        try await adminAction("/api/admin/unban", cardKey: cardKey)
    }

    func delete(cardKey: String) async throws {
        try await adminAction("/api/admin/delete", cardKey: cardKey)
    }

    private func adminAction(_ path: String, cardKey: String) async throws {
        var req = URLRequest(url: endpoint(path))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["cardKey": cardKey])
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.actionFailed
        }
    }

    // MARK: - App 配置

    func fetchConfig() async throws -> AppConfigInfo {
        var req = URLRequest(url: endpoint("/api/admin/config"))
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.unauthorized
        }
        let wrapper = try JSONDecoder().decode(ConfigWrapper.self, from: data)
        return wrapper.config
    }

    func saveConfig(_ config: [String: String]) async throws {
        var req = URLRequest(url: endpoint("/api/admin/config"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        req.httpBody = try JSONSerialization.data(withJSONObject: config)
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.actionFailed
        }
    }

    // MARK: - 版本管理

    func fetchVersions() async throws -> [AppVersionInfo] {
        var req = URLRequest(url: endpoint("/api/admin/versions"))
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.unauthorized
        }
        let result = try JSONDecoder().decode(VersionsResult.self, from: data)
        return result.versions
    }

    func saveVersion(_ version: String, enabled: Bool, forceUpdate: Bool, updateNote: String) async throws {
        var req = URLRequest(url: endpoint("/api/admin/version"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "version": version, "enabled": enabled,
            "forceUpdate": forceUpdate, "updateNote": updateNote
        ])
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.actionFailed
        }
    }

    func deleteVersion(_ version: String) async throws {
        var req = URLRequest(url: endpoint("/api/admin/version/delete"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(token, forHTTPHeaderField: "X-Admin-Token")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["version": version])
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.actionFailed
        }
    }
}

// MARK: - 配置/版本 数据模型

struct ConfigWrapper: Codable { let ok: Bool; let config: AppConfigInfo }

struct AppConfigInfo: Codable {
    let appName: String
    let noticeText: String
    let updateUrl: String
}

struct VersionsResult: Codable { let ok: Bool; let versions: [AppVersionInfo] }

struct AppVersionInfo: Codable, Identifiable {
    var id: String { version }
    let version: String
    let enabled: Bool
    let forceUpdate: Bool
    let updateNote: String
    let createdAt: Int?
}

// MARK: - 数据模型

struct LoginResult: Codable {
    let ok: Bool
    let token: String?
    let error: String?
}

struct CardInfo: Codable, Identifiable {
    var id: String { cardKey }
    let cardKey: String
    let plan: String
    let planLabel: String
    let durationDays: Int
    let deviceId: String
    let activatedAt: Int?
    let expiresAt: Int?
    let status: String
    let createdAt: Int?
    let note: String
    let daysLeft: Int?

    var statusText: String {
        switch status {
        case "active": return "已激活"
        case "unused": return "未使用"
        case "expired": return "已过期"
        case "banned": return "已封禁"
        default: return status
        }
    }
    var statusColor: String {
        switch status {
        case "active": return "green"
        case "unused": return "gray"
        case "expired": return "orange"
        case "banned": return "red"
        default: return "gray"
        }
    }
}

struct CardStats: Codable {
    let total: Int
    let active: Int
    let unused: Int
    let expired: Int
    let banned: Int
}

struct CardsResult: Codable {
    let ok: Bool
    let cards: [CardInfo]
    let stats: CardStats
}

struct GenerateResult: Codable {
    let ok: Bool
    let generated: [String]
    let count: Int
    let error: String?
}

enum APIError: Error, LocalizedError {
    case badStatus, unauthorized, actionFailed

    var errorDescription: String? {
        switch self {
        case .badStatus: return "服务器返回错误"
        case .unauthorized: return "未授权或登录已过期"
        case .actionFailed: return "操作失败"
        }
    }
}
