import Foundation
import SwiftUI
import VisionKit

struct FoodLookup {
    enum LookupError: LocalizedError {
        case invalidBarcode, notFound, unavailable, rateLimit
        var errorDescription: String? {
            switch self {
            case .invalidBarcode: "Enter a UPC or EAN barcode."
            case .notFound: "No match. Try the product name or enter label values."
            case .unavailable: "Food lookup is temporarily unavailable."
            case .rateLimit: "Food lookup is receiving too many requests. Try again shortly."
            }
        }
    }
    private struct ProductResult: Decodable { var product: CatalogProduct? }
    private struct SearchResult: Decodable { var products: [CatalogProduct] }
    private let fields = "code,product_name,brands,serving_quantity,serving_quantity_unit,product_quantity_unit,nutriments"
    func barcode(_ input: String) async throws -> [Food] {
        let code = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard [8, 12, 13, 14].contains(code.count), code.utf8.allSatisfy({ (48...57).contains($0) }) else {
            throw LookupError.invalidBarcode
        }
        let payload: ProductResult = try await fetch(path: "/api/v2/product/" + code + ".json", query: [
            .init(name: "fields", value: fields)
        ])
        guard let food = payload.product?.food else { throw LookupError.notFound }
        return [food]
    }
    func search(_ name: String) async throws -> [Food] {
        let payload: SearchResult = try await fetch(path: "/cgi/search.pl", query: [
            .init(name: "search_terms", value: name), .init(name: "search_simple", value: "1"),
            .init(name: "action", value: "process"), .init(name: "json", value: "1"),
            .init(name: "page_size", value: "16"), .init(name: "fields", value: fields)
        ])
        var seen = Set<String>()
        return payload.products.compactMap(\.food).filter { seen.insert($0.id).inserted }
    }
    private func fetch<T: Decodable>(path: String, query: [URLQueryItem]) async throws -> T {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "world.openfoodfacts.org"
        components.path = path
        components.queryItems = query
        guard let url = components.url else { throw LookupError.unavailable }
        var request = URLRequest(url: url, timeoutInterval: 20)
        let contact = Bundle.main.object(forInfoDictionaryKey: "CatalogContact") as? String ?? ""
        request.setValue(contact.contains("@") ? "GymApp/0.1 (\(contact))" : "GymApp/0.1", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode
        if status == 429 { throw LookupError.rateLimit }
        if status == 404 { throw LookupError.notFound }
        guard status == 200 else { throw LookupError.unavailable }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

struct BarcodeCamera: UIViewControllerRepresentable {
    var onCode: (String) -> Void
    var onError: (String) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let camera = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean8, .ean13, .upce])],
                                               qualityLevel: .balanced, recognizesMultipleItems: false,
                                               isGuidanceEnabled: true, isHighlightingEnabled: true)
        camera.delegate = context.coordinator
        Task { @MainActor in
            do { try camera.startScanning() }
            catch { onError("Camera unavailable. Enter the barcode or search by name.") }
        }
        return camera
    }
    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator: Coordinator) {
        controller.stopScanning()
    }
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var parent: BarcodeCamera
        private var recognized = false
        init(_ parent: BarcodeCamera) { self.parent = parent }
        func dataScanner(_ scanner: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !recognized else { return }
            for item in items {
                if case let .barcode(barcode) = item, let code = barcode.payloadStringValue {
                    recognized = true
                    scanner.stopScanning()
                    parent.onCode(code)
                    return
                }
            }
        }
    }
}
