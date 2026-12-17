//
//  ResolutionView.swift
//  Swiss Knife
//
//  Screen resolution editor for the hotd0g exploit engine.
//  The editor stays inactive until hotd0g is started from the main screen
//  with "Запустить эксплойт" (Run exploit).
//

import SwiftUI
import UIKit

struct ResolutionView: View {
    @ObservedObject var mgr: SwissKnifeManager

    @State private var widthText = "\(Int(UIScreen.main.nativeBounds.width))"
    @State private var heightText = "\(Int(UIScreen.main.nativeBounds.height))"
    @State private var currentOverride: (width: Int, height: Int)?
    @State private var message: String?
    @State private var showingPresets = false
    @State private var showingAbout = false
    @State private var lockedRatio: Double?
    @State private var showResetConfirmation = false
    @State private var isConnected = Hotd0gEngine.isStarted
    @State private var isBusy = false

    private var nativeSize: String {
        "\(Int(UIScreen.main.nativeBounds.width)) × \(Int(UIScreen.main.nativeBounds.height))"
    }

    private var model: String {
        var info = utsname()
        uname(&info)
        let machine = withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        let matches = Display.catalog.filter { $0.models.contains { $0.ids.contains(machine) } }
        let row = matches.first { $0.id == nativeSize } ?? matches.first
        return row?.models.first { $0.ids.contains(machine) }?.name.components(separatedBy: " (").first ?? UIDevice.current.model
    }

    private var native: Display {
        let size = UIScreen.main.nativeBounds
        return Display(width: Int(size.width), height: Int(size.height))
    }

    private var dimensions: Display? {
        guard !isSavingInvalid, let w = Int(widthText), let h = Int(heightText) else { return nil }
        return Display(width: w, height: h)
    }

    private var presetLabel: String {
        guard let row = dimensions else { return L("Другое") }
        if row.id == native.id { return L("Нативный") }
        return Display.catalog.contains { $0.id == row.id } ? row.id : L("Другое")
    }

    private var changed: Bool {
        dimensions?.width != (currentOverride?.width ?? native.width) ||
        dimensions?.height != (currentOverride?.height ?? native.height)
    }

    var body: some View {
        Form {
            displaySection
            pixelsSection
            actionsSection
        }
        .navigationTitle(L("Разрешение экрана"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPresets) {
            DisplayPicker(native: native, selectedID: dimensions?.id) { row in
                guard let row else { lockedRatio = nil; return }
                widthText = String(row.width)
                heightText = String(row.height)
                if lockedRatio != nil { lockedRatio = row.ratio }
            }
        }
        .sheet(isPresented: $showingAbout) {
            aboutSheet
        }
        .onAppear {
            refresh(applyLockedRatio: true)
        }
        .resolutionScrollDismissesKeyboard()
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { showingAbout = true } label: {
                    Label(L("О программе"), systemImage: "info.circle")
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(L("Готово")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    refresh()
                } label: {
                    Label(L("Обновить"), systemImage: "arrow.clockwise")
                }
            }
        }
        .confirmationDialog(L("Сбросить разрешение?"), isPresented: $showResetConfirmation, titleVisibility: .visible) {
            Button(L("Сбросить до нативного"), role: .destructive) {
                resetResolution()
            }
            Button(L("Отмена"), role: .cancel) { }
        } message: {
            Text(L("Сохранённые размеры холста будут удалены."))
        }
        .alert(L("Разрешение экрана"), isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(message ?? "")
        }
    }

    // MARK: - Sections

    private var displaySection: some View {
        Section {
            infoRow(L("Устройство"), value: model)
            infoRow(L("Нативный"), value: nativeSize)
            infoRow(L("Сохранённое"), value: currentOverride.map { "\($0.width) × \($0.height)" } ?? "—")
            infoRow("hotd0g", value: isConnected ? L("Подключён") : L("Не подключён"))
        } header: {
            Text(L("Дисплей"))
        } footer: {
            if !isConnected {
                Text(L("Нажмите «Запустить эксплойт» на главном экране, чтобы включить hotd0g."))
            }
        }
    }

    private var pixelsSection: some View {
        Section {
            Button { showingPresets = true } label: {
                HStack {
                    Text(L("Пресет")).foregroundColor(.primary)
                    Spacer()
                    Text(presetLabel).monospacedDigit().foregroundColor(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.footnote.bold())
                        .foregroundColor(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .disabled(!isConnected)
            dimensionField(L("Ширина"), text: input(width: true))
                .disabled(!isConnected)
            dimensionField(L("Высота"), text: input(width: false))
                .disabled(!isConnected)
            Toggle(L("Зафиксировать соотношение сторон"), isOn: Binding(
                get: { lockedRatio != nil },
                set: { lockedRatio = $0 ? dimensions?.ratio : nil }
            ))
            .disabled(!isConnected || (dimensions == nil && lockedRatio == nil))
            Button {
                saveResolution()
            } label: {
                Text(L("Сохранить разрешение"))
            }
            .disabled(!isConnected || isSavingInvalid || isBusy)
        } header: {
            HStack {
                Text(L("Пиксели"))
                Spacer()
                if changed { Text(L("Есть несохранённые изменения")).textCase(nil) }
            }
        } footer: {
            if let row = dimensions {
                if abs(row.ratio / native.ratio - 1) > 0.005 {
                    Text(L("Соотношение сторон отличается от дисплея устройства."))
                }
            } else {
                Text(L("Ширина 320–4096 px · Высота 480–4096 px"))
            }
        }
    }

    private var actionsSection: some View {
        Section {
            Button {
                mgr.respring()
            } label: {
                Label(L("Применить изменения"), systemImage: "arrow.clockwise")
            }
            .disabled(!isConnected)

            Button(role: .destructive) {
                showResetConfirmation = true
            } label: {
                Text(L("Сбросить до нативного разрешения"))
            }
            .disabled(!isConnected || currentOverride == nil || isBusy)
        } header: {
            Text(L("Действия"))
        } footer: {
            Text(L("Если после respring разрешение не изменилось, может потребоваться перезагрузка устройства."))
        }
    }

    private var aboutSheet: some View {
        NavigationView {
            Form {
                if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                    Section {
                        infoRow(L("Версия"), value: version)
                    } header: {
                        Text(L("О программе"))
                    }
                }
                Section {
                    Link("DeviceKit", destination: URL(string: "https://github.com/devicekit/DeviceKit")!)
                    Link("iOS Resolution", destination: URL(string: "https://www.ios-resolution.com/")!)
                } header: {
                    Text(L("Данные дисплеев"))
                }
            }
            .navigationTitle(L("О программе"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("Готово")) { showingAbout = false }
                }
            }
        }
        .navigationViewStyle(.stack)
        .resolutionPresentationDetents()
    }

    // MARK: - Helpers

    private func infoRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }

    private func input(width: Bool) -> Binding<String> {
        Binding(get: { width ? widthText : heightText }, set: { text in
            let digits = String(text.filter { $0.isASCII && $0.isNumber }.prefix(4))
            if width { widthText = digits } else { heightText = digits }
            guard let ratio = lockedRatio, let n = Double(digits), n > 0 else { return }
            if width { heightText = String(Int((n * ratio).rounded())) }
            else { widthText = String(Int((n / ratio).rounded())) }
        })
    }

    private var isSavingInvalid: Bool {
        guard let width = Int(widthText), let height = Int(heightText) else { return true }
        return width < 320 || height < 480 || width > 4096 || height > 4096
    }

    private func dimensionField(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, text: text)
                .keyboardType(.numberPad)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 80, maxWidth: 160)
                .monospacedDigit()
                .accessibilityLabel(title)
                .accessibilityValue(text.wrappedValue)
        }
    }

    // MARK: - hotd0g actions

    /// Only re-reads the engine state and the saved override. It never starts
    /// or connects hotd0g — that is done exclusively by "Запустить эксплойт".
    private func refresh(applyLockedRatio: Bool = false) {
        DispatchQueue.global(qos: .userInitiated).async {
            let started = Hotd0gEngine.isStarted
            var saved: (width: Int, height: Int)?
            if started {
                saved = try? ResolutionManager.shared.currentOverride()
            }
            DispatchQueue.main.async {
                isConnected = Hotd0gEngine.isStarted
                currentOverride = saved
                if let saved {
                    widthText = "\(saved.width)"
                    heightText = "\(saved.height)"
                }
                if applyLockedRatio {
                    lockedRatio = dimensions?.ratio
                }
            }
        }
    }

    private func saveResolution() {
        guard isConnected else {
            message = ResolutionManagerError.engineNotStarted.localizedDescription
            return
        }
        guard let width = Int(widthText), let height = Int(heightText), !isBusy else { return }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try ResolutionManager.shared.setResolution(width: width, height: height)
                let connected = Hotd0gEngine.isStarted
                DispatchQueue.main.async {
                    isBusy = false
                    isConnected = connected
                    currentOverride = (width: width, height: height)
                    message = L("Сохранено %@ × %@. Нажмите «Применить изменения», чтобы перезагрузить SpringBoard.", String(width), String(height))
                }
            } catch {
                let connected = Hotd0gEngine.isStarted
                DispatchQueue.main.async {
                    isBusy = false
                    isConnected = connected
                    message = error.localizedDescription
                }
            }
        }
    }

    private func resetResolution() {
        guard isConnected else {
            message = ResolutionManagerError.engineNotStarted.localizedDescription
            return
        }
        guard !isBusy else { return }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try ResolutionManager.shared.resetResolution()
                let connected = Hotd0gEngine.isStarted
                DispatchQueue.main.async {
                    isBusy = false
                    isConnected = connected
                    currentOverride = nil
                    widthText = "\(Int(UIScreen.main.nativeBounds.width))"
                    heightText = "\(Int(UIScreen.main.nativeBounds.height))"
                    if lockedRatio != nil { lockedRatio = native.ratio }
                    message = L("Переопределение разрешения удалено.")
                }
            } catch {
                let connected = Hotd0gEngine.isStarted
                DispatchQueue.main.async {
                    isBusy = false
                    isConnected = connected
                    message = error.localizedDescription
                }
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func resolutionScrollDismissesKeyboard() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }

    @ViewBuilder
    func resolutionPresentationDetents() -> some View {
        if #available(iOS 16.0, *) {
            self.presentationDetents([.medium, .large])
        } else {
            self
        }
    }
}
