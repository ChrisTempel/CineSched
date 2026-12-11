// SceneEditSheet.swift
// Edit Scene now uses the same single-screen layout as the Breakdown Browser
// (see BreakdownSheetView). This wrapper keeps the original initializer so every
// existing call site (calendar, stripboard, Boneyard) works unchanged.

import SwiftUI

struct SceneEditSheet: View {
    @Binding var scene: Scene
    @Binding var isPresented: Bool
    let onSave:   () -> Void
    let onDelete: () -> Void

    var canGoPrevious: Bool          = false
    var canGoNext:     Bool          = false
    var onPrevious:    (() -> Void)? = nil
    var onNext:        (() -> Void)? = nil
    var positionLabel: String?       = nil
    /// Kept for source compatibility; the new layout always shows every element.
    var breakdownExpandedByDefault: Bool = true
    var closeAfterDelete: Bool = true
    var knownLocations: [String] = []

    var body: some View {
        BreakdownSheetView(
            scene: $scene,
            isPresented: $isPresented,
            onSave: onSave,
            onDelete: onDelete,
            canGoPrevious: canGoPrevious,
            canGoNext: canGoNext,
            onPrevious: onPrevious,
            onNext: onNext,
            positionLabel: positionLabel,
            knownLocations: knownLocations,
            title: "Edit Scene",
            closeAfterDelete: closeAfterDelete
        )
    }
}
