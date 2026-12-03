import Foundation
import Network
import Combine

enum QuarryLaneState: Equatable {
    case quarryLocalLane
    case quarryExternalLane
    case quarryWarmupLane
}

@MainActor
final class QuarryFlowDirector: ObservableObject {
    @Published var activeSurface: QuarryLaneState = .quarryWarmupLane
    @Published var connectivityWarning = false
    @Published var externalLaneURLString: String?
    @Published var isConsentVisible = false

    private let logger = NWPathMonitor()
    private let flow: DispatchQueue

    private var didResolveRemote: Bool = false

    init() {
        flow = DispatchQueue(label: HearthGlyphLane.joinBits([
            HearthMarkZeta.queueBitsHead,
            HearthMarkEta.queueBitsTail
        ]))
        quarryObserveRemoteFlowNetworkPath()
        quarryBeginRemoteFlowSurfaceResolution()
    }

    private func quarryBeginRemoteFlowSurfaceResolution() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self else { return }

            if !self.didResolveRemote {
                self.activeSurface = .quarryLocalLane
            }
        }
        Task { await quarryResolveRemoteFlowSurface() }
    }

    private func quarryResolveRemoteFlowSurface() async {
        if let url = await quarryFetchConfiguredRemoteBrowseURL() {
            didResolveRemote = true
            externalLaneURLString = url.absoluteString
            activeSurface = .quarryExternalLane
        } else {
            activeSurface = .quarryLocalLane
        }
        QuarryPrefsRegistry.shared.isFirstLaunch = false
    }

    private func quarryObserveRemoteFlowNetworkPath() {
        logger.pathUpdateHandler = { [weak self] path in
            guard path.status == .unsatisfied else { return }
            DispatchQueue.main.async {
                self?.connectivityWarning = true
                self?.activeSurface = .quarryLocalLane
            }
        }
        logger.start(queue: flow)
    }

    func quarryFetchConfiguredRemoteBrowseURL() async -> URL? {
        do {
            guard let configUrl = URL(string: try QuarryCipherBox.quarryOpenPlaintextStringFromBase64(
                QuarryLockedPayload.encryptedEndpoint,
                key: QuarryDerivedKeyRing.derivedKey
            )) else {
                quarryFallbackRemoteFlowToContentSurface()
                return nil
            }

            var request = URLRequest(url: configUrl)
            request.timeoutInterval = TimeInterval.random(in: 9...12)

            let (data, _) = try await URLSession.shared.data(for: request)

            let urlField = HearthGlyphLane.fromBytes(HearthMarkTheta.urlField)
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
                  let urlString = json[urlField],
                  let url = URL(string: urlString) else {
                quarryFallbackRemoteFlowToContentSurface()
                return nil
            }

            var tempRequest = URLRequest(url: url)
            let (_, response) = try await URLSession.shared.data(for: tempRequest)
            if let finalURL = response.url,
               finalURL.absoluteString == QuarryTrustPins.userTrust {
                quarryFallbackRemoteFlowToContentSurface()
                return nil
            }

            return url
        } catch {
            quarryFallbackRemoteFlowToContentSurface()
            return nil
        }
    }

    private func quarryFallbackRemoteFlowToContentSurface() {
        activeSurface = .quarryLocalLane
    }

    deinit {
        logger.cancel()
    }
}
