import SwiftUI

/// Identifies which photo to open full screen.
struct ViewerRequest: Identifiable {
    let photos: [Photo]
    let startID: String
    var id: String { startID }
}

/// Full-screen pager: swipe between photos, pinch or double-tap to zoom,
/// swipe down to close.
struct PhotoViewer: View {
    let photos: [Photo]
    @State var selection: String
    @Environment(\.dismiss) private var dismiss
    @State private var dismissOffset: CGFloat = 0

    private var current: Photo? { photos.first { $0.id == selection } }

    var body: some View {
        ZStack {
            Color.black
                .opacity(0.94 - min(abs(dismissOffset) / 700, 0.5))
                .ignoresSafeArea()

            TabView(selection: $selection) {
                ForEach(photos) { photo in
                    ZoomableImage(
                        url: photo.largeURL,
                        onDismissDrag: { dismissOffset = $0 },
                        onDismiss: { dismiss() }
                    )
                    .tag(photo.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .offset(y: dismissOffset)
            .scaleEffect(1 - min(abs(dismissOffset) / 2000, 0.12))
            .ignoresSafeArea()

            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 38, height: 38)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.2)))
                    }
                    .accessibilityLabel("Close")
                }
                Spacer()
                if let photo = current, photo.filename != nil || photo.fetchedAt != nil {
                    VStack(spacing: 4) {
                        if let name = photo.filename {
                            Text(name).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                        }
                        if let date = ServerDate.parse(photo.fetchedAt) {
                            Text("Added \(date.formatted(date: .abbreviated, time: .shortened))")
                                .font(.system(size: 12)).foregroundStyle(Theme.ink3)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .opacity(dismissOffset == 0 ? 1 : 0)
            .animation(.easeOut(duration: 0.2), value: dismissOffset == 0)
        }
        .presentationBackground(.clear)
        .statusBarHidden()
    }
}

private struct ZoomableImage: View {
    let url: URL?
    var onDismissDrag: (CGFloat) -> Void
    var onDismiss: () -> Void

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.35))) { phase in
            switch phase {
            case let .success(image):
                image.resizable().scaledToFit()
            case .failure:
                Label("Couldn’t load this photo", systemImage: "photo")
                    .foregroundStyle(Theme.ink3)
            default:
                ProgressView().tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .scaleEffect(scale)
        .offset(offset)
        .contentShape(Rectangle())
        .gesture(
            MagnifyGesture()
                .onChanged { value in scale = min(max(lastScale * value.magnification, 1), 5) }
                .onEnded { _ in
                    lastScale = scale
                    if scale <= 1.01 { withAnimation(Theme.easeOut) { resetZoom() } }
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 12)
                .onChanged { value in
                    if scale > 1 {
                        offset = CGSize(width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height)
                    } else if abs(value.translation.height) > abs(value.translation.width) {
                        onDismissDrag(value.translation.height)
                    }
                }
                .onEnded { value in
                    if scale > 1 {
                        lastOffset = offset
                    } else if value.translation.height > 120 || value.predictedEndTranslation.height > 300 {
                        onDismiss()
                    } else {
                        withAnimation(Theme.easeOut) { onDismissDrag(0) }
                    }
                }
        )
        .onTapGesture(count: 2) {
            withAnimation(Theme.easeOut) {
                if scale > 1 { resetZoom() } else { scale = 2.5; lastScale = 2.5 }
            }
        }
    }

    private func resetZoom() {
        scale = 1; lastScale = 1
        offset = .zero; lastOffset = .zero
    }
}

/// Square photo cell for grids.
struct PhotoTile: View {
    let url: URL?
    var cornerRadius: CGFloat = 18

    var body: some View {
        Color.white.opacity(0.05)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.5))) { phase in
                    switch phase {
                    case let .success(image):
                        image.resizable().scaledToFill().transition(.opacity)
                    case .failure:
                        Image(systemName: "photo").foregroundStyle(Theme.ink3)
                    default:
                        Shimmer()
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// Loading placeholder that gently pulses.
struct Shimmer: View {
    @State private var on = false

    var body: some View {
        LinearGradient(
            colors: [.white.opacity(0.04), .white.opacity(0.10), .white.opacity(0.04)],
            startPoint: on ? UnitPoint(x: 1, y: 0.5) : UnitPoint(x: -1, y: 0.5),
            endPoint: on ? UnitPoint(x: 2, y: 0.5) : UnitPoint(x: 0, y: 0.5)
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: false)) { on = true }
        }
    }
}
