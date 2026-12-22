// BookmarksView.swift — the bookmark sheet: the saved locations with coordinates, zoom and precision level, saving the
// current view under a name, and open / rename / favorite / delete (feature 028 T-A03-305; FR-A03-304; clarification 3;
// checklist CHK002, CHK004).
import FractalExplorerCore
import SwiftUI
import VisualCorePersistence

struct BookmarksView: View {
    @Bindable var model: ExplorerModel
    @Environment(\.dismiss) private var dismiss
    @State private var naming = false
    @State private var name = ""
    @State private var renaming: UUID?
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let problems = Self.problemsText(count: model.bookmarks.problems.count) {
                    Label(problems, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal)
                        .padding(.top, 8)
                        .accessibilityIdentifier("fe.bookmarks.problems")
                }
                if model.bookmarks.entries.isEmpty {
                    Text("No bookmarks yet. Save the current view to come back to it later.")
                        .multilineTextAlignment(.center)
                        .padding()
                        .accessibilityIdentifier("fe.bookmarks.empty")
                } else {
                    List {
                        ForEach(Array(model.bookmarks.entries.enumerated()), id: \.element.id) { index, entry in
                            row(entry, index: index)
                        }
                    }
                    .accessibilityIdentifier("fe.bookmarks.list")
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .navigationTitle("Bookmarks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("fe.bookmarks.done")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { name = ""; naming = true } label: { Label("Save current view", systemImage: "bookmark") }
                        .accessibilityIdentifier("fe.bookmark.save")
                }
            }
            .alert("Save bookmark", isPresented: $naming) {
                TextField("Name", text: $name).accessibilityIdentifier("fe.bookmark.name")
                Button("Save") { model.saveBookmark(name: name) }.accessibilityIdentifier("fe.bookmark.confirm")
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The coordinates, zoom, settings and precision mode are kept.")
            }
            .alert("Rename bookmark", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Name", text: $newName).accessibilityIdentifier("fe.bookmark.newName")
                Button("Rename") { if let id = renaming { model.renameBookmark(id, to: newName) } }
                    .accessibilityIdentifier("fe.bookmark.renameConfirm")
                Button("Cancel", role: .cancel) {}
            }
            .alert("Bookmarks", isPresented: Binding(get: { model.bookmarkError != nil },
                                                     set: { if !$0 { model.bookmarkError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.bookmarkError ?? "")
            }
        }
        .onAppear { model.reloadBookmarks() }
    }

    /// The notice for files that could not be read (feature 028 T-A03-311; US2 AC3); nil when there are none.
    static func problemsText(count: Int) -> String? {
        switch count {
        case ..<1: nil
        case 1: "1 bookmark file could not be read and was left unchanged."
        default: "\(count) bookmark files could not be read and were left unchanged."
        }
    }

    /// "Name, −0.5 + 0i · zoom 1×[, Near precision limit][, favorite]".
    static func label(_ entry: BookmarkLibrary.Entry) -> String {
        var parts = [entry.name, entry.payload.summary]
        if let level = entry.payload.precision.level.displayText { parts.append(level) }
        if entry.favorite { parts.append("favorite") }
        return parts.joined(separator: ", ")
    }

    /// One bookmark row: the open button with its accessibility actions, the swipe actions and the context menu.
    /// Split into parts so the type checker handles each expression in reasonable time (R03-G09-10: the single
    /// chained expression timed out in the app's test build).
    private func row(_ entry: BookmarkLibrary.Entry, index: Int) -> some View {
        rowButton(entry, index: index)
            .swipeActions(edge: .trailing) { trailingSwipeActions(entry) }
            .swipeActions(edge: .leading) { leadingSwipeActions(entry) }
            .contextMenu { contextMenuActions(entry) }
    }

    /// The row's open button: its content, labels, hint, identifier and the three named accessibility actions.
    private func rowButton(_ entry: BookmarkLibrary.Entry, index: Int) -> some View {
        let favoriteAction: String = entry.favorite ? "Remove favorite" : "Mark favorite"
        let identifier: String = "fe.bookmark.row.\(index)"
        return Button {
            model.open(entry.id)
            dismiss()
        } label: {
            rowContent(entry)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.label(entry))
        .accessibilityHint("Opens this location")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(identifier)
        .accessibilityAction(named: "Rename") { startRenaming(entry) }
        .accessibilityAction(named: favoriteAction) { toggleFavorite(entry) }
        .accessibilityAction(named: "Delete") { model.deleteBookmark(entry.id) }
    }

    /// The visible text of a row: the name (with a star when favorite), the summary and the precision note.
    private func rowContent(_ entry: BookmarkLibrary.Entry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if entry.favorite { Image(systemName: "star.fill").accessibilityHidden(true) }
                Text(entry.name).font(.headline)
            }
            Text(entry.payload.summary).font(.subheadline)
            if let level = entry.payload.precision.level.displayText {
                Text(level).font(.footnote)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())   // the whole row opens the bookmark, not only its text
    }

    /// Trailing swipe: Delete, then Rename.
    @ViewBuilder private func trailingSwipeActions(_ entry: BookmarkLibrary.Entry) -> some View {
        Button(role: .destructive) { model.deleteBookmark(entry.id) } label: { Label("Delete", systemImage: "trash") }
        Button { startRenaming(entry) } label: { Label("Rename", systemImage: "pencil") }
    }

    /// Leading swipe: favorite or remove favorite.
    @ViewBuilder private func leadingSwipeActions(_ entry: BookmarkLibrary.Entry) -> some View {
        let title: String = entry.favorite ? "Remove favorite" : "Favorite"
        let symbol: String = entry.favorite ? "star.slash" : "star"
        Button { toggleFavorite(entry) } label: { Label(title, systemImage: symbol) }
    }

    /// Context menu: Rename, Mark or Remove favorite, Delete, each with its identifier.
    @ViewBuilder private func contextMenuActions(_ entry: BookmarkLibrary.Entry) -> some View {
        let favoriteTitle: String = entry.favorite ? "Remove favorite" : "Mark favorite"
        Button { startRenaming(entry) } label: { Label("Rename", systemImage: "pencil") }
            .accessibilityIdentifier("fe.bookmark.rename")
        Button { toggleFavorite(entry) } label: { Label(favoriteTitle, systemImage: "star") }
            .accessibilityIdentifier("fe.bookmark.favorite")
        Button(role: .destructive) { model.deleteBookmark(entry.id) } label: { Label("Delete", systemImage: "trash") }
            .accessibilityIdentifier("fe.bookmark.delete")
    }

    /// Opens the rename prompt for `entry`.
    private func startRenaming(_ entry: BookmarkLibrary.Entry) {
        newName = entry.name
        renaming = entry.id
    }

    /// Flips `entry`'s favorite mark.
    private func toggleFavorite(_ entry: BookmarkLibrary.Entry) {
        model.setFavorite(entry.id, !entry.favorite)
    }
}
