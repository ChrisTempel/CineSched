// BreakdownSheetView.swift
// The Breakdown Browser: a wide, single-screen breakdown sheet (no long scroll).
// Header fields across the top, every breakdown element in a grid, synopsis and
// notes alongside. Edits are saved when moving between scenes, just like the
// regular scene editor.

import SwiftUI

struct BreakdownSheetView: View {
    @Binding var scene: Scene
    @Binding var isPresented: Bool
    let onSave:   () -> Void
    let onDelete: () -> Void

    var canGoPrevious: Bool          = false
    var canGoNext:     Bool          = false
    var onPrevious:    (() -> Void)? = nil
    var onNext:        (() -> Void)? = nil
    var positionLabel: String?       = nil
    var knownLocations: [String]     = []
    var title: String                = "Breakdown Sheet"
    /// Delete closes the sheet for a normal scene edit, but not in the Breakdown Browser
    /// (so you aren't kicked out halfway through a script).
    var closeAfterDelete: Bool       = false

    // Header fields
    @State private var editSceneNumber:   String       = ""
    @State private var editTitle:         String       = ""
    @State private var editRealLocation:  String       = ""
    @State private var editDuration:      String       = ""
    @State private var editEstimatedTime: String       = ""
    @State private var editDayNightType:  DayNightType = .day
    @State private var editSummary:       String       = ""
    @State private var editBreakdownNotes: String      = ""

    // Elements
    @State private var editCastText:         String = ""
    @State private var editExtras:           String = ""
    @State private var editWardrobe:         String = ""
    @State private var editMakeupHair:       String = ""
    @State private var editProps:            String = ""
    @State private var editSetDressing:      String = ""
    @State private var editVehicles:         String = ""
    @State private var editSpecialEquipment: String = ""
    @State private var editStunts:           String = ""
    @State private var editSFX:              String = ""
    @State private var editVFX:              String = ""

    @State private var durationIsValid:      Bool = true
    @State private var estimatedTimeIsValid: Bool = true
    @State private var focusDurationTrigger: Bool = false

    // Same category colors the Breakdown PDF uses
    private static let castColor     = Color(red: 0.88, green: 0.12, blue: 0.12)
    private static let extrasColor   = Color(red: 0.00, green: 0.65, blue: 0.15)
    private static let wardrobeColor = Color(red: 0.58, green: 0.28, blue: 0.08)
    private static let hairColor     = Color(red: 0.05, green: 0.40, blue: 0.90)
    private static let propsColor    = Color(red: 0.55, green: 0.15, blue: 0.75)
    private static let dressColor    = Color(red: 0.80, green: 0.55, blue: 0.00)
    private static let vehicleColor  = Color(red: 0.48, green: 0.12, blue: 0.52)
    private static let equipColor    = Color(red: 0.27, green: 0.35, blue: 0.39)
    private static let stuntColor    = Color(red: 0.78, green: 0.16, blue: 0.16)
    private static let fxColor       = Color(red: 0.00, green: 0.55, blue: 0.65)

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            headerBand
            VStack(alignment: .leading, spacing: 14) {
                topFields
                locationRow
                synopsisAndNotes
                elementsSection
            }
            .padding(16)
            Divider()
            footer
        }
        .frame(minWidth: 980, idealWidth: 1040, minHeight: 640)
        .onAppear {
            populateFields()
            focusDurationField()
        }
        .onChange(of: scene.id) { _, _ in
            populateFields()
            focusDurationField()
        }
    }

    // MARK: - Pieces

    private var toolbar: some View {
        HStack(spacing: 10) {
            Button { navigate(onPrevious) } label: {
                Image(systemName: "chevron.left").frame(width: 16, height: 16)
            }
            .buttonStyle(.bordered)
            .disabled(!canGoPrevious || !isValidInput())
            .keyboardShortcut("[", modifiers: .command)
            .help("Previous Scene (⌘[)")

            Button { navigate(onNext) } label: {
                Image(systemName: "chevron.right").frame(width: 16, height: 16)
            }
            .buttonStyle(.bordered)
            .disabled(!canGoNext || !isValidInput())
            .keyboardShortcut("]", modifiers: .command)
            .help("Next Scene (⌘])")

            Text(title).font(.headline)

            Spacer()

            if let positionLabel {
                Text(positionLabel).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
    }

    private var headerBand: some View {
        HStack {
            Text(bandTitle)
                .font(.system(size: 13, weight: .bold))
                .lineLimit(1)
            Spacer()
            Text(editDayNightType == .custom ? "CUSTOM" : editDayNightType.displayName.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .opacity(0.8)
        }
        .foregroundColor(scene.stripTextColor)
        .padding(.horizontal, 16).padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(scene.stripColor)
    }

    private var bandTitle: String {
        let num = editSceneNumber.trimmingCharacters(in: .whitespaces)
        let title = editTitle.strippingLeadingEmoji()
        return num.isEmpty ? title : "\(num)  \(title)"
    }

    private var topFields: some View {
        HStack(alignment: .top, spacing: 12) {
            labeled("Scene #") {
                TextField("#", text: $editSceneNumber)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
            }
            labeled("Scene Title / Set") {
                TextField("Scene Title", text: $editTitle)
                    .textFieldStyle(.roundedBorder)
            }
            labeled("Type") {
                Picker("", selection: $editDayNightType) {
                    ForEach(DayNightType.allCases, id: \.self) { type in
                        Text(type == .custom ? "Custom" : type.displayName).tag(type)
                    }
                }
                .labelsHidden()
                .frame(width: 130)
            }
            labeled("Pages") {
                SelectAllTextField(
                    placeholder: FractionParser.placeholderText,
                    text: $editDuration,
                    focusTrigger: $focusDurationTrigger
                )
                .frame(width: 90, height: 22)
                .border(durationIsValid ? Color.clear : Color.red, width: 1)
                .onChange(of: editDuration) { _, _ in validateDuration() }
            }
            labeled("Est. Time") {
                TextField(TimeParser.placeholderText, text: $editEstimatedTime)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 90)
                    .border(estimatedTimeIsValid ? Color.clear : Color.red, width: 1)
                    .onChange(of: editEstimatedTime) { _, _ in validateEstimatedTime() }
            }
        }
    }

    private var locationRow: some View {
        LocationAutocompleteField(
            title: "Real Location",
            placeholder: "e.g. Playa de la Concha, Airport Hangar",
            text: $editRealLocation,
            suggestions: knownLocations
        )
    }

    private var synopsisAndNotes: some View {
        HStack(alignment: .top, spacing: 12) {
            labeled("Synopsis") { textArea($editSummary) }
            labeled("Breakdown Notes") { textArea($editBreakdownNotes) }
        }
    }

    private var elementsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Elements").font(.headline)
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: 4),
                alignment: .leading,
                spacing: 10
            ) {
                element("Cast",              $editCastText,         Self.castColor)
                element("Extras / Background", $editExtras,         Self.extrasColor)
                element("Wardrobe",          $editWardrobe,         Self.wardrobeColor)
                element("Hair & Makeup",     $editMakeupHair,       Self.hairColor)
                element("Props",             $editProps,            Self.propsColor)
                element("Set Dressing",      $editSetDressing,      Self.dressColor)
                element("Vehicles",          $editVehicles,         Self.vehicleColor)
                element("Special Equipment", $editSpecialEquipment, Self.equipColor)
                element("Stunts",            $editStunts,           Self.stuntColor)
                element("SFX",               $editSFX,              Self.fxColor)
                element("VFX",               $editVFX,              Self.fxColor)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button("Delete Scene") {
                onDelete()
                if closeAfterDelete { isPresented = false }
            }
                .foregroundColor(.red)
                .buttonStyle(.bordered)

            if !durationIsValid || !estimatedTimeIsValid {
                Text("Check the highlighted fields").font(.caption).foregroundColor(.red)
            }

            Spacer()

            Button("Cancel") { isPresented = false }
                .buttonStyle(.bordered)

            Button("Save & Close") {
                saveChanges()
                onSave()
                isPresented = false
            }
            .buttonStyle(.borderedProminent)
            .disabled(!isValidInput())
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    // MARK: - Builders

    private func labeled<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 11, weight: .semibold)).foregroundColor(.secondary)
            content()
        }
    }

    private func textArea(_ text: Binding<String>) -> some View {
        TextEditor(text: text)
            .font(.system(size: 12))
            .frame(height: 64)
            .padding(4)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gray.opacity(0.3), lineWidth: 1))
    }

    private func element(_ label: String, _ text: Binding<String>, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(label).font(.system(size: 11, weight: .bold)).foregroundColor(color)
            }
            TextField("Comma-separated", text: text, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
        }
    }

    // MARK: - Logic

    private func focusDurationField() {
        DispatchQueue.main.async { focusDurationTrigger = true }
    }

    private func navigate(_ direction: (() -> Void)?) {
        guard let direction, isValidInput() else { return }
        saveChanges()
        onSave()
        direction()
    }

    private func populateFields() {
        var temp = scene
        temp.autoExtractSceneNumberIfNeeded()
        editSceneNumber      = temp.sceneNumber
        editTitle            = temp.title
        editRealLocation     = scene.realLocation
        editDuration         = scene.duration > 0 ? FractionParser.formatEighths(scene.duration) : ""
        editEstimatedTime    = scene.estimatedTime > 0 ? formatMinutes(scene.estimatedTime) : ""
        editDayNightType     = scene.dayNightType
        editSummary          = scene.summary
        editBreakdownNotes   = scene.breakdownNotes
        editCastText         = scene.cast.joined(separator: ", ")
        editExtras           = scene.extras.joined(separator: ", ")
        editWardrobe         = scene.wardrobe.joined(separator: ", ")
        editMakeupHair       = scene.makeupHair.joined(separator: ", ")
        editProps            = scene.props.joined(separator: ", ")
        editSetDressing      = scene.setDressing.joined(separator: ", ")
        editVehicles         = scene.vehicles.joined(separator: ", ")
        editSpecialEquipment = scene.specialEquipment.joined(separator: ", ")
        editStunts           = scene.stunts.joined(separator: ", ")
        editSFX              = scene.sfx.joined(separator: ", ")
        editVFX              = scene.vfx.joined(separator: ", ")
        validateDuration()
        validateEstimatedTime()
    }

    private func formatMinutes(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        if h > 0 && m > 0 { return "\(h):\(String(format: "%02d", m))" }
        if h > 0 { return "\(h)" }
        return "\(m)"
    }

    private func validateDuration() {
        durationIsValid = FractionParser.parseToEighths(editDuration) != nil || editDuration.isEmpty
    }

    private func validateEstimatedTime() {
        estimatedTimeIsValid = TimeParser.parseToMinutes(editEstimatedTime) != nil || editEstimatedTime.isEmpty
    }

    private func isValidInput() -> Bool {
        !editTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && durationIsValid && estimatedTimeIsValid
    }

    private func list(_ text: String) -> [String] {
        text.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private func saveChanges() {
        scene.sceneNumber  = editSceneNumber.trimmingCharacters(in: .whitespaces)
        scene.title        = editTitle
        scene.realLocation = editRealLocation.trimmingCharacters(in: .whitespaces)
        scene.dayNightType = editDayNightType
        scene.summary      = editSummary
        if let d = FractionParser.parseToEighths(editDuration) { scene.duration = d }
        else if editDayNightType == .custom                     { scene.duration = 0 }
        if let t = TimeParser.parseToMinutes(editEstimatedTime) { scene.estimatedTime = t }
        else if editDayNightType == .custom                     { scene.estimatedTime = 0 }

        scene.cast             = list(editCastText)
        scene.extras           = list(editExtras)
        scene.wardrobe         = list(editWardrobe)
        scene.makeupHair       = list(editMakeupHair)
        scene.props            = list(editProps)
        scene.setDressing      = list(editSetDressing)
        scene.vehicles         = list(editVehicles)
        scene.specialEquipment = list(editSpecialEquipment)
        scene.stunts           = list(editStunts)
        scene.sfx              = list(editSFX)
        scene.vfx              = list(editVFX)
        scene.breakdownNotes   = editBreakdownNotes
    }
}
