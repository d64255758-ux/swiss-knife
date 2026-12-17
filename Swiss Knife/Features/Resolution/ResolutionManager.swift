//
//  ResolutionManager.swift
//  Swiss Knife
//
//  Writes the SpringBoard rendering canvas size to
//  com.apple.iokit.IOMobileGraphicsFamily.plist through the hotd0g engine.
//  All operations require the hotd0g engine to be started explicitly.
//

import Foundation

struct ResolutionPreset: Identifiable {
    let id = UUID()
    let name: String
    let width: Int
    let height: Int
}

nonisolated enum ResolutionManagerError: LocalizedError {
    case engineNotStarted
    case invalidBounds
    case verificationFailed
    case invalidPlist(String)
    case ioFailed(String, String)

    var errorDescription: String? {
        switch self {
        case .engineNotStarted:
            return L("Движок hotd0g не запущен. Нажмите «Запустить эксплойт» на главном экране.")
        case .invalidBounds:
            return L("Разрешение вне безопасных границ (320×480 – 4096×4096).")
        case .verificationFailed:
            return L("Переопределение разрешения не удалось подтвердить после записи.")
        case .invalidPlist(let path):
            return L("Не удалось декодировать список свойств по пути «%@».", path)
        case .ioFailed(let path, let reason):
            return L("Ошибка ввода-вывода для «%@»: %@", path, reason)
        }
    }
}

nonisolated final class ResolutionManager {
    static let shared = ResolutionManager()
    static let plistPath = "/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist"

    private static let plistDirectory = "/private/var/mobile/Library/Preferences"
    private static let plistName = "com.apple.iokit.IOMobileGraphicsFamily.plist"

    static let presets: [ResolutionPreset] = [
        .init(name: "iPhone 16 / 15 / 14 Pro (1179×2556)", width: 1179, height: 2556),
        .init(name: "iPhone 16 Pro Max (1320×2868)", width: 1320, height: 2868),
        .init(name: "iPhone 15 Pro Max / 14 Pro Max (1290×2796)", width: 1290, height: 2796),
        .init(name: "iPhone 13 / 14 (1170×2532)", width: 1170, height: 2532),
        .init(name: "iPhone 13 mini (1080×2340)", width: 1080, height: 2340),
        .init(name: "iPhone SE / 8 (750×1334)", width: 750, height: 1334),
        .init(name: "iPad Pro 11\" Scaled (1668×2388)", width: 1668, height: 2388)
    ]

    /// Runs `body` with hotd0g access applied to the Preferences directory.
    /// Granting the directory (instead of the plist itself) keeps the first
    /// write working on devices where the plist does not exist yet.
    private func withPlistAccess<T>(requireWritable: Bool, _ body: (String) throws -> T) throws -> T {
        // Never let the resolution editor start hotd0g on its own: it must be
        // launched from the main screen with "Запустить эксплойт" first.
        guard Hotd0gEngine.isStarted else {
            throw ResolutionManagerError.engineNotStarted
        }
        return try Hotd0gEngine.withAccess(
            path: Self.plistDirectory,
            createDir: true,
            requireWritable: requireWritable
        ) { accessibleDir in
            try body((accessibleDir as NSString).appendingPathComponent(Self.plistName))
        }
    }

    func currentOverride() throws -> (width: Int, height: Int)? {
        let fm = FileManager.default
        return try withPlistAccess(requireWritable: false) { path in
            guard fm.fileExists(atPath: path) else { return nil }
            let dict = try readPlist(at: path)
            guard let w = dict["canvas_width"] as? Int,
                  let h = dict["canvas_height"] as? Int else { return nil }
            return (w, h)
        }
    }

    func setResolution(width: Int, height: Int) throws {
        guard width >= 320 && height >= 480 && width <= 4096 && height <= 4096 else {
            throw ResolutionManagerError.invalidBounds
        }
        try withPlistAccess(requireWritable: true) { path in
            var dict = try currentOverrideDictionary(at: path)
            dict["canvas_width"] = width
            dict["canvas_height"] = height
            let data: Data
            do {
                data = try PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0)
            } catch {
                throw ResolutionManagerError.ioFailed(path, error.localizedDescription)
            }
            do {
                try data.write(to: URL(fileURLWithPath: path), options: .atomic)
            } catch {
                // If atomic rename fails inside the granted scope, try a direct write.
                do {
                    try data.write(to: URL(fileURLWithPath: path), options: [])
                } catch let fallbackError {
                    throw ResolutionManagerError.ioFailed(path, fallbackError.localizedDescription)
                }
            }
            guard let saved = try? currentOverride(),
                  saved.width == width, saved.height == height else {
                throw ResolutionManagerError.verificationFailed
            }
        }
    }

    func resetResolution() throws {
        let fm = FileManager.default
        try withPlistAccess(requireWritable: true) { path in
            guard fm.fileExists(atPath: path) else { return }
            do {
                try fm.removeItem(atPath: path)
            } catch {
                throw ResolutionManagerError.ioFailed(path, error.localizedDescription)
            }
        }
    }

    private func currentOverrideDictionary(at path: String) throws -> [String: Any] {
        guard FileManager.default.fileExists(atPath: path) else { return [:] }
        return try readPlist(at: path)
    }

    private func readPlist(at path: String) throws -> [String: Any] {
        let data: Data
        do {
            data = try Data(contentsOf: URL(fileURLWithPath: path))
        } catch {
            throw ResolutionManagerError.ioFailed(path, error.localizedDescription)
        }
        guard let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = object as? [String: Any] else {
            throw ResolutionManagerError.invalidPlist(path)
        }
        return dict
    }
}
