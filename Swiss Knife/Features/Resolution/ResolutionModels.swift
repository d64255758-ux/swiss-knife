//
//  ResolutionModels.swift
//  Swiss Knife
//
//  Display catalogue and preset picker for the screen resolution editor.
//  Display identifiers come from DeviceKit, pixel dimensions from iOS Resolution.
//

import SwiftUI
import UIKit

nonisolated struct Display: Codable, Identifiable, Hashable {
    struct Model: Codable, Hashable { let name: String; let ids: [String] }
    let width: Int
    let height: Int
    var models: [Model] = []
    var id: String { "\(width) × \(height)" }
    var ratio: Double { Double(height) / Double(width) }
    var names: String { models.map(\.name).joined(separator: ", ") }
    static let catalog: [Display] = {
        guard let url = Bundle.main.url(forResource: "Displays", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rows = try? JSONDecoder().decode([Display].self, from: data) else { return [] }
        return rows.sorted { $0.width < $1.width }
    }()
}

struct DisplayPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var padsExpanded = false
    let native: Display
    let selectedID: String?
    let choose: (Display?) -> Void
    var body: some View {
        NavigationView {
            List {
                Group {
                    let current = Display.catalog.first { $0.id == native.id } ?? native
                    let others = Display.catalog.filter { $0.id != native.id && matches($0) }
                    let similar = others.filter { abs($0.ratio / native.ratio - 1) <= 0.005 }
                    let rest = others.filter { abs($0.ratio / native.ratio - 1) > 0.005 }
                    let pads = rest.filter { $0.names.hasPrefix("iPad") }
                    if matches(current) || searchMatchesThisDevice {
                        group(L("Это устройство"), [current])
                    } else if others.isEmpty {
                        Text(L("Ничего не найдено"))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    group(L("Похожее соотношение сторон"), similar)
                    group(L("Другие iPhone"), rest.filter { $0.names.hasPrefix("iPhone") })
                    if !pads.isEmpty {
                        if search.isEmpty {
                            DisclosureGroup(isExpanded: $padsExpanded) {
                                rows(pads)
                            } label: {
                                Text("iPads")
                            }
                        } else {
                            group("iPads", pads)
                        }
                    }
                    if search.isEmpty {
                        Button(L("Свои размеры")) { choose(nil); dismiss() }
                    }
                }
            }
            .searchable(text: $search, prompt: L("Поиск по модели или разрешению"))
            .navigationTitle(L("Пресеты"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("Готово")) { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
    private var searchMatchesThisDevice: Bool {
        "This Device Native".localizedCaseInsensitiveContains(search)
            || L("Это устройство").localizedCaseInsensitiveContains(search)
    }
    private func matches(_ row: Display) -> Bool {
        func normalize(_ s: String) -> String { s.lowercased().replacingOccurrences(of: "×", with: "x").replacingOccurrences(of: " ", with: "") }
        return search.isEmpty || normalize(row.names + " " + row.id).contains(normalize(search))
    }
    @ViewBuilder private func group(_ title: String, _ items: [Display]) -> some View {
        if !items.isEmpty { Section(header: Text(title)) { rows(items) } }
    }
    private func rows(_ items: [Display]) -> some View {
        ForEach(items) { row in
            let selected = row.id == selectedID
            Button {
                choose(row)
                UISelectionFeedbackGenerator().selectionChanged()
                dismiss()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.id).monospacedDigit()
                        if !row.names.isEmpty {
                            Text(row.names)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    if selected {
                        Image(systemName: "checkmark").foregroundColor(.accentColor)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }
}
