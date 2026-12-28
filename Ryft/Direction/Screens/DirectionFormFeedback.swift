import SwiftUI

private enum FormAnchor { case issue }

extension View {
    func directionDiscardChanges(_ presented: Binding<Bool>, discard: @escaping () -> Void) -> some View {
        alert(Text("profile_unsaved", tableName: "Direction"), isPresented: presented) {
            Button(role: .cancel) {} label: { Text("profile_keep_editing", tableName: "Direction") }
            Button(role: .destructive, action: discard) { Text("profile_discard_edits", tableName: "Direction") }
        }
    }

    func directionIssueAnchor() -> some View { id(FormAnchor.issue) }

    /// The form can be longer than the viewport, particularly at accessibility sizes.
    /// Only reveal a new problem. Keep the current position when editing resumes.
    func directionRevealIssue(_ message: String?) -> some View {
        ScrollViewReader { reader in
            self.task(id: message) { @MainActor in
                guard let value = message, !value.isEmpty else { return }
                // The issue can be inserted in the same update. Wait for its scroll target.
                await Task.yield()
                guard !Task.isCancelled else { return }
                reader.scrollTo(FormAnchor.issue, anchor: .center)
                AccessibilityNotification.Announcement(value).post()
            }
        }
    }
}
