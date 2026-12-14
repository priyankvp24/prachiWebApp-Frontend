import SwiftUI

struct GalleryView: View {
    @State private var album: AlbumInfo?
    @State private var photos: [Photo] = []
    @State private var urlField = ""
    @State private var saving = false
    @State private var refreshing = false
    @State private var message: Message?
    @State private var confirmClear = false
    @State private var viewer: ViewerRequest?
    @State private var loaded = false

    private struct Message: Equatable {
        let text: String
        let isError: Bool
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)
    private var configured: Bool { album?.configured ?? false }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Eyebrow(text: "Gallery").reveal(0)
                    PageTitle(title: "Shared", accent: "album").reveal(1)
                    Text("Photos from an iCloud Shared Album with “Public Website” turned on.")
                        .font(.system(size: 16, weight: .light))
                        .foregroundStyle(Theme.ink2)
                        .lineSpacing(4)
                        .reveal(2)
                }
                .padding(.top, 12)
                .padding(.bottom, 28)

                albumCard.reveal(3)

                if let message {
                    banner(message)
                        .padding(.top, 14)
                        .transition(.opacity.combined(with: .offset(y: -6)))
                }

                Text("Photos")
                    .font(.display(28, weight: .light))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 40)
                    .padding(.bottom, 16)

                grid
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
            .animation(Theme.easeOut, value: message)
            .animation(Theme.easeOut, value: configured)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(WineBackground())
        .refreshable { await load() }
        .task { if !loaded { await load() } }
        .fullScreenCover(item: $viewer) { req in
            PhotoViewer(photos: req.photos, selection: req.startID)
        }
        .confirmationDialog("Clear all iCloud data?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear album", role: .destructive) { Task { await clear() } }
        } message: {
            Text("This disconnects the album and removes its photos from the app and the website.")
        }
    }

    // MARK: Album card

    private var albumCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                if configured {
                    VStack(alignment: .leading, spacing: 6) {
                        Eyebrow(text: "Connected album")
                        Text(album?.albumURL ?? "")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.ink2)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if let last = ServerDate.parse(album?.lastFetched) {
                            Text("Last updated \(last.formatted(.relative(presentation: .named)))")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.ink3)
                        }
                    }
                    HStack(spacing: 10) {
                        Button {
                            Task { await refreshFromICloud() }
                        } label: {
                            HStack(spacing: 8) {
                                if refreshing { ProgressView().tint(Theme.wine1) }
                                Text(refreshing ? "Refreshing…" : "Refresh photos")
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(refreshing)

                        Button("Clear") { confirmClear = true }
                            .buttonStyle(DangerButtonStyle())
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Eyebrow(text: "iCloud shared album link")
                        TextField("", text: $urlField, prompt: Text("https://www.icloud.com/sharedalbum/#…").foregroundStyle(Theme.ink3))
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.go)
                            .onSubmit { Task { await save() } }
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 16)
                            .frame(height: 50)
                            .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line))
                    }
                    Button {
                        Task { await save() }
                    } label: {
                        HStack(spacing: 8) {
                            if saving { ProgressView().tint(Theme.wine1) }
                            Text(saving ? "Saving…" : "Save & fetch photos")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(saving)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func banner(_ m: Message) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: m.isError ? "exclamationmark.circle" : "checkmark.circle")
            Text(m.text).frame(maxWidth: .infinity, alignment: .leading)
            Button {
                message = nil
            } label: {
                Image(systemName: "xmark").font(.system(size: 12, weight: .semibold))
            }
            .accessibilityLabel("Dismiss")
        }
        .font(.system(size: 14))
        .foregroundStyle(m.isError ? Color(hex: 0xFFC9C9) : Color(hex: 0xC8F2D6))
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background((m.isError ? Color(hex: 0xFF6E6E) : Color(hex: 0x8CDCAA)).opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder((m.isError ? Color(hex: 0xFF8C8C) : Color(hex: 0x8CDCAA)).opacity(0.25)))
    }

    // MARK: Grid

    @ViewBuilder
    private var grid: some View {
        if photos.isEmpty {
            Text(!loaded ? "Loading…" : configured
                 ? "No photos yet. Tap “Refresh photos” to get them from the album."
                 : "Connect an album above to get started.")
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 48)
                .padding(.horizontal, 24)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                )
        } else {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(photos) { photo in
                    Button {
                        viewer = ViewerRequest(photos: photos, startID: photo.id)
                    } label: {
                        PhotoTile(url: photo.gridURL, cornerRadius: 12)
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel(photo.filename ?? "Photo")
                }
            }
        }
    }

    // MARK: Actions

    private func load() async {
        async let info = try? API.album()
        async let list = try? API.photos()
        let (a, p) = await (info, list)
        if let a { album = a }
        if let p { photos = p }
        if a == nil && p == nil {
            message = Message(text: "Couldn’t connect to the server. Pull down to try again.", isError: true)
        }
        loaded = true
    }

    private func save() async {
        let url = urlField.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !url.isEmpty else {
            message = Message(text: "Please enter an album URL.", isError: true)
            return
        }
        saving = true
        message = nil
        defer { saving = false }
        do {
            try await API.saveAlbum(url)
            urlField = ""
            message = Message(text: "Album saved.", isError: false)
            Haptics.success()
            album = try? await API.album()
            await refreshFromICloud()
        } catch {
            message = Message(text: error.localizedDescription, isError: true)
            Haptics.error()
        }
    }

    private func refreshFromICloud() async {
        refreshing = true
        defer { refreshing = false }
        do {
            let count = try await API.refreshAlbum()
            message = Message(text: "Fetched \(count) photo\(count == 1 ? "" : "s").", isError: false)
            Haptics.success()
            await load()
        } catch {
            message = Message(text: error.localizedDescription, isError: true)
            Haptics.error()
        }
    }

    private func clear() async {
        do {
            try await API.clearAlbum()
            album = nil
            photos = []
            message = Message(text: "All iCloud data cleared.", isError: false)
        } catch {
            message = Message(text: "Failed to clear data.", isError: true)
        }
    }
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Theme.wine1)
            .padding(.horizontal, 22)
            .frame(minHeight: 50)
            .background(configuration.isPressed ? Color.white : Theme.ink, in: Capsule())
            .opacity(isEnabled ? 1 : 0.6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct DangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color(hex: 0xFFB4B4))
            .padding(.horizontal, 22)
            .frame(minHeight: 50)
            .background(Color(hex: 0xFF7878, opacity: configuration.isPressed ? 0.18 : 0), in: Capsule())
            .overlay(Capsule().strokeBorder(Color(hex: 0xFF9696, opacity: 0.35)))
    }
}
