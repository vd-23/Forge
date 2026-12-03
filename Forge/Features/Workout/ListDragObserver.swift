import SwiftUI
import UIKit

/// Tells SwiftUI when the enclosing `List` starts and stops dragging a row.
/// SwiftUI has no callback for the start of a drag, so this finds the list's
/// collection view and listens to the long-press recogniser that lifts a row.
/// It only adds a listener — the list's own gestures are untouched.
struct ListDragObserver: UIViewRepresentable {
    let onChange: (Bool) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.onChange = onChange
        DispatchQueue.main.async { context.coordinator.attach(from: view) }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor
    final class Coordinator: NSObject {
        var onChange: (Bool) -> Void = { _ in }
        private weak var attached: UICollectionView?
        private var isDragging = false

        func attach(from view: UIView) {
            var candidate = view.superview
            while let current = candidate, !(current is UICollectionView) { candidate = current.superview }
            guard let collection = candidate as? UICollectionView, collection !== attached else { return }
            attached = collection
            // Listening to every recogniser is cheap and avoids depending on
            // UIKit's private class names; the state is read from the public
            // `hasActiveDrag`.
            for recognizer in collection.gestureRecognizers ?? [] {
                recognizer.addTarget(self, action: #selector(recognizerChanged))
            }
        }

        @objc private func recognizerChanged() {
            check()
            // The drop finishes after the last gesture callback; look again.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in self?.check() }
        }

        private func check() {
            let dragging = attached?.hasActiveDrag ?? false
            guard dragging != isDragging else { return }
            isDragging = dragging
            onChange(dragging)
        }
    }
}
