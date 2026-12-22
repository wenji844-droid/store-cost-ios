import Foundation
import SwiftUI

struct Product: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var barcode: String
    var cost: Double
    var image: String?
    var imageUrl: String?

    var imageURL: URL? {
        guard let path = image ?? imageUrl, !path.isEmpty else { return nil }
        if let absolute = URL(string: path), absolute.scheme != nil { return absolute }
        return URL(string: "http://103.236.96.203:666" + (path.hasPrefix("/") ? path : "/" + path))
    }
}

@MainActor
final class ProductStore: ObservableObject {
    static let base = URL(string: "http://103.236.96.203:666")!
    @Published private(set) var products: [Product] = []
    @Published var selected: [String: Int] = [:]
    @Published var message = "正在连接云端商品库…"
    @Published var isLoading = false
    @Published var authToken: String = UserDefaults.standard.string(forKey: "storeAuthToken") ?? ""
    @Published var loginRequired: Bool = UserDefaults.standard.string(forKey: "storeAuthToken") == nil

    var total: Double {
        products.reduce(0) { $0 + $1.cost * Double(selected[$1.id] ?? 0) }
    }

    func login(username: String, password: String) async throws {
        var request = URLRequest(url: Self.base.appendingPathComponent("api/login"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["username": username, "password": password])
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let body = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw APIError.message(body?.error ?? "登录失败")
        }
        let result = try JSONDecoder().decode(LoginResponse.self, from: data)
        authToken = result.token
        loginRequired = false
        UserDefaults.standard.set(result.token, forKey: "storeAuthToken")
        await refresh()
    }

    func logout() {
        authToken = ""
        loginRequired = true
        UserDefaults.standard.removeObject(forKey: "storeAuthToken")
        products = []
        selected = [:]
    }

    func refresh() async {
        guard !authToken.isEmpty else { loginRequired = true; return }
        isLoading = true
        defer { isLoading = false }
        do {
            var request = URLRequest(url: Self.base.appendingPathComponent("api/products"))
            request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 401 { logout(); message = "登录已过期，请重新登录"; return }
            guard status == 200 else { throw APIError.message("服务器返回异常") }
            products = try JSONDecoder().decode([Product].self, from: data)
            message = "云端商品 · \(products.count) 件"
        } catch { message = "云端加载失败：\(error.localizedDescription)" }
    }

    func addScanned(_ barcode: String) async -> Bool {
        if let item = products.first(where: { $0.barcode == barcode }) {
            selected[item.id, default: 0] += 1
            message = "已扫码并添加：\(item.name)"
            return true
        }
        do {
            var request = URLRequest(url: Self.base.appendingPathComponent("api/lookup/\(barcode)"))
            request.httpMethod = "GET"
            request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            if (response as? HTTPURLResponse)?.statusCode == 401 { logout(); message = "登录已过期，请重新登录"; return false }
            let result = try JSONDecoder().decode(LookupResponse.self, from: data)
            if let product = result.product {
                products.insert(product, at: 0)
                selected[product.id, default: 0] += 1
                message = "已扫码并添加：\(product.name)"
                return true
            }
        } catch { message = "识别到 \(barcode)，云端查询失败"; return false }
        message = "识别到 \(barcode)，商品库中还没有此商品"
        return false
    }

    func save(name: String, barcode: String, cost: Double, image: UIImage?, editing: Product?) async throws {
        var payload: [String: Any] = ["name": name, "barcode": barcode, "cost": cost]
        if let image, let data = compressedJPEG(image) {
            payload["image"] = "data:image/jpeg;base64," + data.base64EncodedString()
        } else {
            // Empty image preserves an existing server-side image on PUT.
            payload["image"] = ""
        }
        var request = URLRequest(url: Self.base.appendingPathComponent(editing == nil ? "api/products" : "api/products/\(editing!.id)"))
        request.httpMethod = editing == nil ? "POST" : "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let body = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw APIError.message(body?.error ?? "保存失败（\(status)）")
        }
        await refresh()
    }

    private func compressedJPEG(_ image: UIImage) -> Data? {
        let edge: CGFloat = 1600
        let scale = min(1, edge / max(image.size.width, image.size.height))
        let size = CGSize(width: max(1, image.size.width * scale), height: max(1, image.size.height * scale))
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.jpegData(withCompressionQuality: 0.78) { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func change(_ product: Product, by delta: Int) {
        let next = (selected[product.id] ?? 0) + delta
        if next <= 0 { selected.removeValue(forKey: product.id) }
        else { selected[product.id] = next }
    }

    func clear() { selected.removeAll() }
}

private struct LookupResponse: Decodable { var source: String; var product: Product? }
private struct LoginResponse: Decodable { var token: String; var username: String }
private struct ErrorResponse: Decodable { var error: String? }
private enum APIError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case .message(let value) = self { return value }; return nil }
}
