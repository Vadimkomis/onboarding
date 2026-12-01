import AVKit
import SwiftUI
import UIKit

public struct OnboardingFlow: View {
    private let pageIDs: [String]
    private let pages: [OnboardingPage]
    private let renderCustomPage: ((Int, Bool) -> AnyView)?
    private let backTitle: String?
    private let remainingSteps: Int
    private let initialPage: Int
    private let theme: OnboardingTheme
    private let continueTitle: String
    private let completeTitle: String
    private let skipTitle: String
    private let allowsSkipping: Bool
    private let progressAccessibilityLabel: (Int, Int) -> String
    private let onComplete: () -> Void

    @State private var state: OnboardingFlowState

    public init(
        pages: [OnboardingPage],
        theme: OnboardingTheme = .standard,
        continueTitle: String = "Continue",
        completeTitle: String = "Get Started",
        skipTitle: String = "Skip",
        allowsSkipping: Bool = true,
        progressAccessibilityLabel: @escaping (Int, Int) -> String = OnboardingFlow.defaultProgressAccessibilityLabel,
        onComplete: @escaping () -> Void
    ) {
        pageIDs = pages.map(\.id)
        self.pages = pages
        renderCustomPage = nil
        backTitle = nil
        remainingSteps = 0
        initialPage = 0
        self.theme = theme
        self.continueTitle = continueTitle
        self.completeTitle = completeTitle
        self.skipTitle = skipTitle
        self.allowsSkipping = allowsSkipping
        self.progressAccessibilityLabel = progressAccessibilityLabel
        self.onComplete = onComplete
        _state = State(initialValue: OnboardingFlowState(pageCount: pages.count))
    }

    /// Hosts app-rendered pages with a progress rail and back/continue controls.
    /// Page indices are zero-based. Remaining steps can represent a follow-up screen owned by the app.
    public init<Content: View>(
        pageIDs: [String],
        initialPage: Int = 0,
        remainingSteps: Int = 0,
        backTitle: String = "Back",
        theme: OnboardingTheme = .standard,
        continueTitle: String = "Continue",
        completeTitle: String = "Get Started",
        progressAccessibilityLabel: @escaping (Int, Int) -> String = OnboardingFlow.defaultProgressAccessibilityLabel,
        onComplete: @escaping () -> Void,
        @ViewBuilder pageContent: @escaping (_ index: Int, _ isActive: Bool) -> Content
    ) {
        self.pageIDs = pageIDs
        pages = []
        renderCustomPage = { index, isActive in AnyView(pageContent(index, isActive)) }
        self.backTitle = backTitle
        self.remainingSteps = max(0, remainingSteps)
        self.initialPage = initialPage
        self.theme = theme
        self.continueTitle = continueTitle
        self.completeTitle = completeTitle
        skipTitle = ""
        allowsSkipping = false
        self.progressAccessibilityLabel = progressAccessibilityLabel
        self.onComplete = onComplete
        _state = State(initialValue: OnboardingFlowState(pageCount: pageIDs.count, selectedIndex: initialPage))
    }

    /// English description of the current page, starting at 1, and the page count.
    public static func defaultProgressAccessibilityLabel(_ currentPage: Int, _ pageCount: Int) -> String {
        pageCount == 0 ? "No onboarding pages" : "Page \(currentPage) of \(pageCount)"
    }

    var currentProgressAccessibilityLabel: String {
        let currentPage = min(state.selectedIndex + 1, pageIDs.count)
        return progressAccessibilityLabel(currentPage, stepCount)
    }

    public var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                if let backTitle {
                    linearNavigation(backTitle: backTitle)
                } else {
                    progressIndicator
                }

                pageContent

                controls
            }
            .padding(.horizontal, backTitle == nil ? 20 : 16)
            .padding(.top, backTitle == nil ? 18 : 8)
            .padding(.bottom, 18)
        }
        .onAppear {
            OnboardingMediaPreloader.preload(pages.map(\.media))
        }
        .onChange(of: pageIDs) {
            guard renderCustomPage != nil else { return }
            state = OnboardingFlowState(pageCount: pageIDs.count, selectedIndex: initialPage)
        }
    }

    @ViewBuilder
    private var pageContent: some View {
        if pageIDs.isEmpty, backTitle != nil {
            Spacer()
        } else {
            #if os(iOS)
            TabView(selection: $state.selectedIndex) {
                ForEach(pageIDs.indices, id: \.self) { index in
                    renderPage(index, index == state.selectedIndex)
                        .id(pageIDs[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            #else
            if pageIDs.indices.contains(state.selectedIndex) {
                renderPage(state.selectedIndex, true).id(pageIDs[state.selectedIndex])
            } else {
                Spacer()
            }
            #endif
        }
    }

    @ViewBuilder
    private func renderPage(_ index: Int, _ isActive: Bool) -> some View {
        if let renderCustomPage {
            renderCustomPage(index, isActive)
        } else {
            OnboardingPageView(page: pages[index], theme: theme, isActive: isActive)
        }
    }

    private var stepCount: Int {
        pageIDs.isEmpty ? 0 : pageIDs.count + remainingSteps
    }

    private func linearNavigation(backTitle: String) -> some View {
        HStack(spacing: 14) {
            Button {
                withAnimation(.easeInOut(duration: 0.24)) { state.goBack() }
            } label: {
                Image(systemName: "chevron.backward")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.primaryTextColor)
                    .frame(width: 36, height: 36)
                    .background(theme.raisedColor, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(backTitle)
            .opacity(state.selectedIndex == 0 ? 0 : 1)
            .disabled(state.selectedIndex == 0)
            .accessibilityHidden(state.selectedIndex == 0)

            ProgressView(value: Double(min(state.selectedIndex + 1, pageIDs.count)), total: Double(max(1, stepCount)))
                .progressViewStyle(OnboardingRailStyle(theme: theme))
                .accessibilityLabel(currentProgressAccessibilityLabel)
                .accessibilityValue("")
        }
    }

    private var progressIndicator: some View {
        HStack(spacing: 8) {
            ForEach(pageIDs.indices, id: \.self) { index in
                Capsule()
                    .fill(index == state.selectedIndex ? theme.accentColor : theme.raisedColor)
                    .frame(width: index == state.selectedIndex ? 30 : 8, height: 8)
                    .animation(.easeInOut(duration: 0.2), value: state.selectedIndex)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(currentProgressAccessibilityLabel)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Button(action: advance) {
                Text(isLastPage ? completeTitle : continueTitle)
            }
            .buttonStyle(OnboardingPrimaryButtonStyle(theme: theme, pill: backTitle != nil))

            if allowsSkipping {
                Button(action: onComplete) {
                    Text(skipTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(theme.secondaryTextColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .opacity(isLastPage ? 0 : 1)
                .disabled(isLastPage)
            }
        }
    }

    private var isLastPage: Bool {
        state.isLastPage
    }

    private func advance() {
        guard !state.isLastPage else {
            if renderCustomPage == nil || state.requestCompletion() {
                onComplete()
            }
            return
        }

        withAnimation(.easeInOut(duration: 0.24)) {
            _ = state.advance()
        }
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage
    let theme: OnboardingTheme
    let isActive: Bool

    var body: some View {
        GeometryReader { proxy in
            let mediaSize = OnboardingMediaLayout.size(for: proxy.size)

            VStack(spacing: 28) {
                Spacer(minLength: 24)

                VStack(spacing: 18) {
                    OnboardingMediaView(
                        media: page.media,
                        theme: theme,
                        isActive: isActive,
                        mediaSize: mediaSize
                    )
                    .onboardingMediaAccessibility(label: page.mediaAccessibilityLabel)

                    Text(page.accentLabel.uppercased())
                        .font(.caption.weight(.bold))
                        .foregroundColor(theme.warningColor)
                }

                VStack(spacing: 12) {
                    Text(page.title)
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(theme.primaryTextColor)
                        .multilineTextAlignment(.center)
                        .lineLimit(nil)
                        .minimumScaleFactor(0.82)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(page.subtitle)
                        .font(.body)
                        .foregroundColor(theme.secondaryTextColor)
                        .multilineTextAlignment(.center)
                        .lineLimit(nil)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                }
                .layoutPriority(1)

                Spacer(minLength: 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct OnboardingMediaView: View {
    let media: OnboardingPageMedia
    let theme: OnboardingTheme
    let isActive: Bool
    let mediaSize: CGSize

    var body: some View {
        let visualSize = OnboardingMediaLayout.visualSize(for: mediaSize)

        switch media {
        case let .systemImage(systemImage):
            Image(systemName: systemImage)
                .font(.system(size: 64, weight: .semibold))
                .foregroundColor(theme.accentColor)

        case let .image(name):
            if let image = OnboardingMediaPreloader.image(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: visualSize.width, height: visualSize.height, alignment: .top)
                    .clipped()
                    .frame(width: mediaSize.width, height: mediaSize.height, alignment: .bottom)
            } else {
                Image(name)
                    .resizable()
                    .scaledToFill()
                    .frame(width: visualSize.width, height: visualSize.height, alignment: .top)
                    .clipped()
                    .frame(width: mediaSize.width, height: mediaSize.height, alignment: .bottom)
            }

        case let .video(url):
            OnboardingAutoplayVideoView(url: url, isActive: isActive)
                .frame(width: visualSize.width, height: visualSize.height)
                .clipped()
                .frame(width: mediaSize.width, height: mediaSize.height, alignment: .bottom)
        }
    }
}

private extension View {
    @ViewBuilder
    func onboardingMediaAccessibility(label: String?) -> some View {
        if let label, !label.isEmpty {
            accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
        } else {
            accessibilityHidden(true)
        }
    }
}

private enum OnboardingMediaLayout {
    static func size(for availableSize: CGSize) -> CGSize {
        let portraitAspectRatio: CGFloat = 0.62
        let reservedTextHeight: CGFloat = 300
        let height = min(540, max(220, availableSize.height - reservedTextHeight))
        let maxWidth = min(320, availableSize.width - 48)
        let width = min(maxWidth, max(220, height * portraitAspectRatio))

        return CGSize(width: width, height: height)
    }

    static func visualSize(for mediaSize: CGSize) -> CGSize {
        CGSize(width: mediaSize.width * 1.18, height: mediaSize.height * 1.14)
    }
}

@MainActor
private enum OnboardingMediaPreloader {
    private static var decodedImages: [String: UIImage] = [:]
    private static var videoAssets: [URL: AVURLAsset] = [:]
    private static var videoPosters: [URL: UIImage] = [:]

    static func preload(_ media: [OnboardingPageMedia]) {
        for item in media {
            switch item {
            case let .image(name):
                _ = image(named: name)

            case let .video(url):
                _ = videoAsset(for: url)
                _ = videoPoster(for: url)

            case .systemImage:
                break
            }
        }
    }

    static func image(named name: String) -> UIImage? {
        if let image = decodedImages[name] {
            return image
        }

        guard let image = UIImage(named: name) else {
            return nil
        }

        let decodedImage = decoded(image)
        decodedImages[name] = decodedImage
        return decodedImage
    }

    static func videoAsset(for url: URL) -> AVURLAsset {
        if let asset = videoAssets[url] {
            return asset
        }

        let asset = AVURLAsset(url: url)
        videoAssets[url] = asset
        Task {
            _ = try? await asset.load(.isPlayable)
            _ = try? await asset.load(.tracks)
        }
        return asset
    }

    static func videoPoster(for url: URL) -> UIImage? {
        if let image = videoPosters[url] {
            return image
        }

        let asset = videoAsset(for: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        guard let cgImage = try? generator.copyCGImage(at: .zero, actualTime: nil) else {
            return nil
        }

        let image = UIImage(cgImage: cgImage)
        videoPosters[url] = image
        return image
    }

    private static func decoded(_ image: UIImage) -> UIImage {
        guard image.size.width > 0, image.size.height > 0 else {
            return image
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false

        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}

private struct OnboardingAutoplayVideoView: View {
    let url: URL
    let isActive: Bool

    @StateObject private var controller: OnboardingVideoController

    init(url: URL, isActive: Bool) {
        self.url = url
        self.isActive = isActive
        _controller = StateObject(wrappedValue: OnboardingVideoController(url: url))
    }

    var body: some View {
        ZStack {
            if let posterImage = controller.posterImage {
                Image(uiImage: posterImage)
                    .resizable()
                    .scaledToFill()
            }

            OnboardingAspectFillVideoPlayer(player: controller.player)
        }
            .onAppear(perform: updatePlayback)
            .onChange(of: isActive) { updatePlayback() }
            .onDisappear(perform: pause)
            .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
                guard notification.object as? AVPlayerItem == controller.player.currentItem else {
                    return
                }

                controller.restart()
            }
    }

    private func updatePlayback() {
        if isActive {
            controller.play()
        } else {
            pause()
        }
    }

    private func pause() {
        controller.pause()
    }
}

@MainActor
private final class OnboardingVideoController: ObservableObject {
    let player: AVPlayer
    let posterImage: UIImage?

    init(url: URL) {
        let asset = OnboardingMediaPreloader.videoAsset(for: url)
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = 1

        posterImage = OnboardingMediaPreloader.videoPoster(for: url)
        player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.automaticallyWaitsToMinimizeStalling = false
    }

    func play() {
        player.play()
    }

    func pause() {
        player.pause()
    }

    func restart() {
        player.seek(to: .zero)
        player.play()
    }
}

private struct OnboardingAspectFillVideoPlayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> OnboardingPlayerView {
        let view = OnboardingPlayerView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.videoGravity = .resizeAspectFill
        view.playerLayer.backgroundColor = UIColor.clear.cgColor
        view.playerLayer.isOpaque = false
        view.player = player
        return view
    }

    func updateUIView(_ uiView: OnboardingPlayerView, context: Context) {
        uiView.videoGravity = .resizeAspectFill
        uiView.playerLayer.backgroundColor = UIColor.clear.cgColor
        uiView.playerLayer.isOpaque = false
        uiView.player = player
    }
}

private final class OnboardingPlayerView: UIView {
    override static var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        guard let playerLayer = layer as? AVPlayerLayer else {
            preconditionFailure("OnboardingPlayerView must be backed by AVPlayerLayer")
        }

        return playerLayer
    }

    var player: AVPlayer? {
        get { playerLayer.player }
        set { playerLayer.player = newValue }
    }

    var videoGravity: AVLayerVideoGravity {
        get { playerLayer.videoGravity }
        set { playerLayer.videoGravity = newValue }
    }
}

private struct OnboardingRailStyle: ProgressViewStyle {
    let theme: OnboardingTheme

    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.raisedColor)
                Capsule()
                    .fill(theme.accentColor)
                    .frame(width: geometry.size.width * (configuration.fractionCompleted ?? 0))
                    .animation(.easeInOut(duration: 0.24), value: configuration.fractionCompleted)
            }
        }
        .frame(height: 2)
    }
}

private struct OnboardingPrimaryButtonStyle: ButtonStyle {
    let theme: OnboardingTheme
    let pill: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: pill ? 30 : 14, style: .continuous)
        return configuration.label
            .font(.headline.weight(.semibold))
            .foregroundColor(theme.buttonTextColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, pill ? 18 : 16)
            .background(theme.buttonGradient)
            .clipShape(shape)
            .overlay(shape.stroke(theme.borderColor, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
    }
}
