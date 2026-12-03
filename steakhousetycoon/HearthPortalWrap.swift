import SwiftUI

public struct QuarryPortalShell<Content: View, Loader: View>: View {
    private let loader: Loader
    private let content: Content
    @StateObject private var viewModel = QuarryFlowDirector()
    @Environment(\.scenePhase) private var scenePhase
    @State private var isAnimating = false

    public init(loader: Loader, @ViewBuilder content: () -> Content) {
        self.loader = loader
        self.content = content()
    }

    public init() where Content == EmptyView, Loader == EmptyView {
        self.loader = EmptyView()
        self.content = EmptyView()
    }

    public var body: some View {
        ZStack {
            if viewModel.activeSurface == .quarryLocalLane {
                content
            } else if viewModel.activeSurface == .quarryExternalLane {
                externalLaneChrome
            } else if viewModel.activeSurface == .quarryWarmupLane {
                loader
            }
        }
        .onAppear(perform: quarryRefreshInAppReviewEligibilityIfNeeded)
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                quarryRefreshInAppReviewEligibilityIfNeeded()
            }
        }
    }

    private var externalLaneChrome: some View {
        VStack {
            consentActionBar
            externalLaneBody
        }
    }

    @ViewBuilder
    private var consentActionBar: some View {
        if viewModel.isConsentVisible {
            Button(HearthGlyphLane.fromBytes(HearthMarkTheta.agreeLabel)) {
                withAnimation {
                    viewModel.activeSurface = .quarryLocalLane
                    quarryRefreshInAppReviewEligibilityIfNeeded()
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
            .background(.black)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding()
        }
    }

    @ViewBuilder
    private var externalLaneBody: some View {
        if let url = viewModel.externalLaneURLString {
            QuarryViewportBridge(url: url, viewModel: viewModel)
        }
    }

    private func quarryRefreshInAppReviewEligibilityIfNeeded() {
        QuarryStoreScoreBroker.shared.quarryRequestInAppReviewAfterEligibilityDelay()
    }
}
