import SwiftUI

struct MoreView: View {
    @Environment(GardenModel.self) private var garden
    @State private var showImport = false
    @State private var logging = false
    @AppStorage(Notifications.nudgesEnabledKey) private var nudges = true
    @State private var confirmClear = false
    @State private var confirmClearAgain = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 10) {
                        Eyebrow(text: "More").reveal(0)
                        PageTitle(title: "Everything", accent: "else").reveal(1)
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 28)

                    section("Pages", index: 2) {
                        NavigationLink { StudyPlanView(showsDone: false) } label: {
                            row("Study plan", "graduationcap", "NBEO subjects, goals and test date")
                        }
                        divider
                        NavigationLink { PlaceholderScreen.todo } label: {
                            row("To-Do", "checkmark.square", "Today’s intentions")
                        }
                        divider
                        NavigationLink { PlaceholderScreen.schedule } label: {
                            row("Schedule", "calendar", "The shape of the week")
                        }
                        divider
                        NavigationLink { PlaceholderScreen.links } label: {
                            row("Links", "link", "Favourite corners of the web")
                        }
                    }

                    section("Reminders", index: 3) {
                        Toggle(isOn: $nudges) {
                            HStack(spacing: 14) {
                                Image(systemName: "bell")
                                    .font(.system(size: 17))
                                    .foregroundStyle(Theme.rose)
                                    .frame(width: 36, height: 36)
                                    .background(Theme.rose.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Come-back reminders").font(.system(size: 16, weight: .medium)).foregroundStyle(Theme.ink)
                                    Text("Every 8 hours away · none overnight").font(.system(size: 13)).foregroundStyle(Theme.ink3)
                                }
                            }
                        }
                        .tint(Theme.rose)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .onChange(of: nudges) { _, on in
                            if on { Notifications.requestAuthorizationIfNeeded() } else { Notifications.cancelNudges() }
                        }
                    }
                    .padding(.top, 22)

                    section("Garden data", index: 4) {
                        Button { logging = true } label: {
                            row("Log a past session", "square.and.pencil", "Studied without the timer? Add it here")
                        }
                        divider
                        Button { showImport = true } label: {
                            row("Import from website", "square.and.arrow.down", "Bring over trees grown on the site")
                        }
                        divider
                        ShareLink(item: garden.exportForestJSON(), preview: SharePreview("Forest backup")) {
                            row("Export forest", "square.and.arrow.up", "\(garden.forest.count) trees as JSON")
                        }
                        divider
                        Button { confirmClear = true } label: {
                            row("Clear all data", "trash", "Delete every tree and stat on this phone")
                        }
                        .disabled(garden.forest.isEmpty)
                    }
                    .padding(.top, 22)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .background(WineBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showImport) { ImportForestSheet() }
        .sheet(isPresented: $logging) { ManualLogSheet() }
        .confirmationDialog("Delete all \(garden.forest.count) trees?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Delete all trees and stats", role: .destructive) { confirmClearAgain = true }
        } message: {
            Text("Every tree, and all the stats made from them, will be removed from this phone. Export the forest first if you might want it back. Your study plan is kept.")
        }
        .alert("This can’t be undone", isPresented: $confirmClearAgain) {
            Button("Delete everything", role: .destructive) {
                garden.clearAllTrees()
                Haptics.warning()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete all trees?")
        }
    }

    private var divider: some View {
        Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 64)
    }

    private func section<Content: View>(_ title: String, index: Int, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(text: title).padding(.leading, 4)
            Card {
                VStack(spacing: 0) { content() }
            }
        }
        .reveal(index)
    }

    private func row(_ title: String, _ icon: String, _ subtitle: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17))
                .foregroundStyle(Theme.rose)
                .frame(width: 36, height: 36)
                .background(Theme.rose.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .medium)).foregroundStyle(Theme.ink)
                Text(subtitle).font(.system(size: 13)).foregroundStyle(Theme.ink3)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.ink3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Placeholder pages (they're placeholders on the website too)

struct PlaceholderScreen: View {
    let eyebrow: String
    let title: String
    let accent: String
    let lede: String
    let icon: String
    let emptyTitle: String
    let emptyText: String

    static let todo = PlaceholderScreen(
        eyebrow: "To-Do", title: "Today’s", accent: "intentions",
        lede: "A quiet list of what matters today — nothing more.", icon: "checkmark.square",
        emptyTitle: "A clear slate", emptyText: "Your to-do list is coming soon. For now, enjoy the empty space."
    )
    static let schedule = PlaceholderScreen(
        eyebrow: "Schedule", title: "The shape of", accent: "the week",
        lede: "Classes, clinic hours and everything in between, in one calm view.", icon: "calendar",
        emptyTitle: "Nothing scheduled yet", emptyText: "Your calendar will live here soon."
    )
    static let links = PlaceholderScreen(
        eyebrow: "Links", title: "Favourite", accent: "corners of the web",
        lede: "Bookmarks worth keeping close.", icon: "link",
        emptyTitle: "No links saved yet", emptyText: "Saved links will appear here soon."
    )

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: eyebrow).reveal(0)
                PageTitle(title: title, accent: accent).padding(.top, 10).reveal(1)
                Text(lede)
                    .font(.system(size: 16, weight: .light))
                    .foregroundStyle(Theme.ink2)
                    .lineSpacing(4)
                    .padding(.top, 14)
                    .reveal(2)

                Card {
                    VStack(spacing: 14) {
                        Image(systemName: icon)
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.rose)
                            .frame(width: 56, height: 56)
                            .background(Theme.rose.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        Text(emptyTitle).font(.display(22)).foregroundStyle(Theme.ink)
                        Text(emptyText)
                            .font(.system(size: 15, weight: .light))
                            .foregroundStyle(Theme.ink2)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal, 28)
                    .frame(maxWidth: .infinity)
                }
                .padding(.top, 36)
                .reveal(3)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(WineBackground())
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Import

private struct ImportForestSheet: View {
    @Environment(GardenModel.self) private var garden
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var result: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Trees grown on the website are stored in that browser. To bring them over:")
                        .foregroundStyle(Theme.ink2)
                    VStack(alignment: .leading, spacing: 10) {
                        step(1, "Open the website on a computer, go to Garden, and open the browser console (⌥⌘J in Chrome, ⌥⌘C in Safari).")
                        step(2, "Run  copy(localStorage.garden_forest)  — this copies your forest.")
                        step(3, "Send it to your phone (Notes, Messages, AirDrop) and paste it below.")
                    }
                    TextEditor(text: $text)
                        .font(.system(size: 13, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .foregroundStyle(Theme.ink)
                        .padding(10)
                        .frame(minHeight: 160)
                        .background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line))
                    if let result {
                        Text(result).font(.system(size: 14)).foregroundStyle(Theme.rose)
                    }
                }
                .font(.system(size: 15))
                .padding(20)
            }
            .background(Theme.wine1)
            .navigationTitle("Import forest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        let added = garden.importForest(json: text)
                        if added < 0 {
                            result = "That doesn’t look like a forest. Make sure you pasted the whole text, starting with [ and ending with ]."
                            Haptics.error()
                        } else {
                            result = added == 0 ? "Those trees are already in your forest." : "Added \(added) tree\(added == 1 ? "" : "s") to your forest."
                            Haptics.success()
                        }
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.wine1)
                .frame(width: 20, height: 20)
                .background(Theme.rose, in: Circle())
            Text(text).foregroundStyle(Theme.ink)
        }
    }
}
