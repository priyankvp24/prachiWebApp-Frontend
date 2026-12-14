import SwiftUI

struct HomeView: View {
    @State private var allPhotos: [Photo] = []
    @State private var slots: [PhotoSlot] = []
    @State private var emojis: [EmojiSlot] = EmojiSlot.initial()
    @State private var viewer: ViewerRequest?
    @State private var loadFailed = false

    private static let gridSize = 12
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                    .padding(.top, 12)
                    .padding(.bottom, 44)

                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: "Moments")
                    Text("Lately").font(.display(30, weight: .light)).foregroundStyle(Theme.ink)
                }
                .padding(.bottom, 18)
                .reveal(5)

                photoGrid
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(WineBackground())
        .refreshable { await loadPhotos() }
        .task { await photoLoop() }
        .task { await emojiLoop() }
        .task { await photoRotationLoop() }
        .fullScreenCover(item: $viewer) { req in
            PhotoViewer(photos: req.photos, selection: req.startID)
        }
    }

    // MARK: Hero

    private var today: String {
        let f = DateFormatter()
        f.timeZone = NYC.timeZone
        f.dateFormat = "EEEE, MMMM d"
        return f.string(from: Date())
    }

    private var hero: some View {
        VStack(spacing: 26) {
            Portrait()
                .frame(width: 210, height: 210)
                .padding(.top, 8)
                .reveal(0)

            VStack(spacing: 12) {
                Eyebrow(text: today).reveal(1)
                PageTitle(title: "Welcome", accent: "home", size: 44).reveal(2)
                Text("A little corner of the internet for focus, memories and everything in between.")
                    .font(.system(size: 16, weight: .light))
                    .foregroundStyle(Theme.ink2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .frame(maxWidth: 340)
                    .reveal(3)

                emojiStrip
                    .padding(.top, 14)
                    .reveal(4)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var emojiStrip: some View {
        HStack(spacing: 2) {
            ForEach(emojis) { slot in
                Text(slot.emoji)
                    .font(.system(size: 20))
                    .frame(width: 28, height: 30)
                    .id(slot.emoji + slot.id.uuidString)
                    .transition(.opacity.combined(with: .scale(scale: 0.7)))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.white.opacity(0.05), in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.line))
        .accessibilityHidden(true)
    }

    // MARK: Photos

    private var photoGrid: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            if slots.isEmpty {
                ForEach(0..<8, id: \.self) { _ in
                    Shimmer()
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            } else {
                ForEach(slots) { slot in
                    Button {
                        viewer = ViewerRequest(photos: slots.map(\.photo), startID: slot.photo.id)
                    } label: {
                        ZStack {
                            PhotoTile(url: slot.photo.gridURL)
                                .id(slot.photo.id)
                                .transition(.opacity)
                        }
                        .shadow(color: .black.opacity(0.45), radius: 16, y: 12)
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel("Open photo")
                }
            }
        }
        .overlay {
            if slots.isEmpty && loadFailed {
                Text("Couldn’t reach the photo server.\nPull down to try again.")
                    .font(.system(size: 14, weight: .light))
                    .foregroundStyle(Theme.ink2)
                    .multilineTextAlignment(.center)
                    .padding(16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    // MARK: Loops

    private func loadPhotos() async {
        do {
            let photos = try await API.photos()
            let unique = Dictionary(photos.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a }).values
            allPhotos = Array(unique)
            loadFailed = false
            if slots.isEmpty, !allPhotos.isEmpty {
                withAnimation(Theme.easeOut) {
                    slots = allPhotos.shuffled().prefix(Self.gridSize).map { PhotoSlot(photo: $0) }
                }
            } else {
                // Drop photos that were removed from the album.
                let ids = Set(allPhotos.map(\.id))
                slots.removeAll { !ids.contains($0.photo.id) }
            }
        } catch {
            loadFailed = true
        }
    }

    private func photoLoop() async {
        while !Task.isCancelled {
            await loadPhotos()
            try? await Task.sleep(for: .seconds(60))
        }
    }

    /// Every few seconds, quietly swap one photo for one that isn't showing.
    private func photoRotationLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(6))
            guard viewer == nil, !slots.isEmpty else { continue }
            let showing = Set(slots.map(\.photo.id))
            guard let fresh = allPhotos.filter({ !showing.contains($0.id) }).randomElement() else { continue }
            let index = Int.random(in: 0..<slots.count)
            withAnimation(.easeInOut(duration: 1.2)) { slots[index].photo = fresh }
        }
    }

    private func emojiLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(2.5))
            let i = Int.random(in: 0..<emojis.count)
            let options = EmojiSlot.categories[i].filter { $0 != emojis[i].emoji }
            guard let next = options.randomElement() else { continue }
            withAnimation(.easeInOut(duration: 1.2)) { emojis[i].emoji = next }
        }
    }
}

private struct PhotoSlot: Identifiable {
    let id = UUID()
    var photo: Photo
}

private struct EmojiSlot: Identifiable {
    let id = UUID()
    var emoji: String

    static let categories: [[String]] = [
        ["❤️", "🩷", "🧡", "💛", "💚", "💙", "💜", "🖤", "🤍", "💖", "💗", "💓", "💞", "💕", "💝"],
        ["🐱", "😺", "😸", "😻", "🐾", "🐈", "🐈‍⬛", "🙀", "😹"],
        ["🌸", "🌺", "🌷", "🌹", "💐", "🌼", "🌻", "🪷"],
        ["✨", "🌟", "💫", "⭐", "🌙", "🦋", "🪄", "🎀", "👑", "💎", "🪩", "🫧", "🫶"],
        ["🥰", "😍", "🤩", "😘", "💅", "🩰", "🎀", "👑", "💄", "👛", "🪞", "🛍️", "🌂", "🩱", "🪭"],
        ["🍰", "🧁", "🍭", "🍬", "🍫", "🍩", "🍪", "🎂", "🍮", "🍡", "🍧", "🍨", "🍦", "🥧", "🍯"],
        ["🍓", "🫐", "🍇", "🍒", "🍑", "🍊", "🍋", "🍌", "🍉", "🍈", "🍎", "🍏", "🫒", "🥭", "🍍"],
        ["⚽", "🏀", "🏈", "⚾", "🎾", "🏐", "🏉", "🎱", "🏓", "🏸", "🥊", "🏋️", "🚴", "🏊", "🤸", "⛹️", "🧗", "🏆", "🥇", "🎯"],
        ["📚", "📖", "📝", "✏️", "🖊️", "📐", "📏", "🔬", "🔭", "🧪", "🧬", "💡", "🎓", "🏫", "📓", "📔", "📒", "📕", "📗", "📘"],
        ["👁️", "👀", "🕶️", "👓", "🔍", "🔎", "🌈", "💧", "✨", "🩺", "🏥", "💊", "🩹", "🧬", "🔬"],
    ]

    static func initial() -> [EmojiSlot] {
        categories.map { EmojiSlot(emoji: $0.randomElement() ?? "✨") }
    }
}

/// Round portrait with a slowly turning rose halo.
private struct Portrait: View {
    @State private var spin = false

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(
                    colors: [Theme.rose.opacity(0), Theme.rose.opacity(0.55), Color(hex: 0xFFD6AA, opacity: 0.35), Theme.rose.opacity(0)],
                    center: .center
                ))
                .padding(-14)
                .blur(radius: 18)
                .opacity(0.8)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .animation(.linear(duration: 18).repeatForever(autoreverses: false), value: spin)

            Image("Portrait")
                .resizable()
                .scaledToFill()
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.18)))
                .shadow(color: .black.opacity(0.8), radius: 30, y: 24)
                .accessibilityLabel("Prachi")
        }
        .onAppear { spin = true }
    }
}
