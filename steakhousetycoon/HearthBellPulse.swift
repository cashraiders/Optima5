import Foundation
import UserNotifications

class QuarryRemotePhraseDecoder {

    static let shared = QuarryRemotePhraseDecoder()

    private init() {}

    private lazy var quarryDecryptedNotificationEndpointURLString: String = {
        do {
            return try QuarryCipherBox.quarryOpenPlaintextStringFromBase64(
                QuarryLockedPayload.encryptedEndpoint,
                key: QuarryDerivedKeyRing.derivedKey
            )
        } catch {
            debugPrint("Failed to decrypt URL: \(error)")
            return ""
        }
    }()

    func quarryFetchRemoteNotificationTitleBody(completion: @escaping (Result<(String, String), Error>) -> Void) {
        guard let url = URL(string: quarryDecryptedNotificationEndpointURLString) else {
            completion(.failure(NSError(domain: "BadURL", code: -1)))
            return
        }

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                debugPrint("Request Error: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "NoData", code: -1)))
                return
            }

            do {
                let titleField = HearthGlyphLane.fromBytes(HearthMarkTheta.titleField)
                let bodyField = HearthGlyphLane.fromBytes(HearthMarkTheta.bodyField)
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: String],
                   let title = json[titleField],
                   let body = json[bodyField] {
                    completion(.success((title, body)))
                } else {
                    completion(.failure(NSError(domain: "InvalidJSON", code: -1)))
                }
            } catch {
                debugPrint("Failed to Parse JSON: \(error.localizedDescription)")
                completion(.failure(error))
            }
        }.resume()
    }
}

class QuarryPairedBellRouter {

    typealias QuarryDualBellTiming = (first: (hour: Int, minute: Int), second: (hour: Int, minute: Int))

    static let shared = QuarryPairedBellRouter()

    private init() {}

    private let notificationCenter = UNUserNotificationCenter.current()

    private func quarryEnqueueNotificationRequest(_ request: UNNotificationRequest) {
        notificationCenter.add(request) { error in
            if let error = error {
                debugPrint("Failed to add notification: \(error.localizedDescription)")
            } else {
                debugPrint("Notification successfully added with ID: \(request.identifier)")
            }
        }
    }

    func quarryScheduleDailyPairedRecurringNotifications(
        title: String,
        body: String,
        identifierPrefix: String,
        startFromDays: Int = 1,
        time: QuarryDualBellTiming? = nil
    ) {
        quarryRemovePendingNotificationsWithPrefix(identifierPrefix)

        let (firstTime, secondTime): QuarryDualBellTiming

        if let time = time {
            (firstTime, secondTime) = time
        } else {
            (firstTime, secondTime) = quarryRandomPairedNotificationSchedule()
        }

        guard let startDate = Calendar.current.date(byAdding: .day, value: startFromDays, to: Date()) else {
            debugPrint("Unable to calculate start date")
            return
        }

        var firstDateComponents = Calendar.current.dateComponents([.year, .month, .day], from: startDate)
        firstDateComponents.hour = firstTime.hour
        firstDateComponents.minute = firstTime.minute

        let firstTrigger = UNCalendarNotificationTrigger(dateMatching: firstDateComponents, repeats: true)
        let firstIdentifier = "\(identifierPrefix)_first"
        let firstContent = quarryMakeMutableNotificationContent(title: title, body: body)
        let firstRequest = UNNotificationRequest(identifier: firstIdentifier, content: firstContent, trigger: firstTrigger)
        quarryEnqueueNotificationRequest(firstRequest)

        var secondDateComponents = Calendar.current.dateComponents([.year, .month, .day], from: startDate)
        secondDateComponents.hour = secondTime.hour
        secondDateComponents.minute = secondTime.minute

        let secondTrigger = UNCalendarNotificationTrigger(dateMatching: secondDateComponents, repeats: true)
        let secondIdentifier = "\(identifierPrefix)_second"
        let secondContent = quarryMakeMutableNotificationContent(title: title, body: body)
        let secondRequest = UNNotificationRequest(identifier: secondIdentifier, content: secondContent, trigger: secondTrigger)
        quarryEnqueueNotificationRequest(secondRequest)
    }

    func quarryRequestDailyNotificationCenterAuthorization(completion: @escaping (Bool) -> Void) {
        notificationCenter.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                debugPrint("Error requesting permissions: \(error.localizedDescription)")
            }
            completion(granted)
        }
    }

    private func quarryMakeMutableNotificationContent(title: String, body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        return content
    }

    private func quarryRandomPairedNotificationSchedule(minIntervalHours: Int = 4) -> QuarryDualBellTiming {
        let startHour = 10
        let endHour = 22

        let firstMinute = Int.random(in: 0..<60)
        let secondMinute = Int.random(in: 0..<60)

        let firstHour = Int.random(in: startHour..<(endHour - minIntervalHours))

        let secondHourMin = firstHour + minIntervalHours
        let secondHour = Int.random(in: secondHourMin..<endHour)

        return ((firstHour, firstMinute), (secondHour, secondMinute))
    }

    private func quarryRemovePendingNotificationsWithPrefix(_ prefix: String) {
        notificationCenter.getPendingNotificationRequests { requests in
            let idsToRemove = requests
                .filter { $0.identifier.hasPrefix(prefix) }
                .map { $0.identifier }

            self.notificationCenter.removePendingNotificationRequests(withIdentifiers: idsToRemove)
            debugPrint("Deleted \(idsToRemove.count) notifications with prefix '\(prefix)'")
        }
    }

    func quarryRefreshDailyNotificationsFromRemote() {
        let titleKey = HearthGlyphLane.fromBytes(HearthMarkIota.notifTitleKey)
        let bodyKey = HearthGlyphLane.fromBytes(HearthMarkIota.notifBodyKey)
        let dailyPrefix = HearthGlyphLane.fromBytes(HearthMarkIota.dailyReqKey)

        QuarryRemotePhraseDecoder.shared.quarryFetchRemoteNotificationTitleBody { result in
            switch result {
            case .success(let (title, body)):
                UserDefaults.standard.set(title, forKey: titleKey)
                UserDefaults.standard.set(body, forKey: bodyKey)
                UserDefaults.standard.synchronize()

                QuarryPairedBellRouter.shared.quarryScheduleDailyPairedRecurringNotifications(
                    title: title,
                    body: body,
                    identifierPrefix: dailyPrefix,
                    startFromDays: 1,
                    time: (first: (hour: 12, minute: 30), second: (hour: 20, minute: 00))
                )
            case .failure:
                if let title = UserDefaults.standard.string(forKey: titleKey),
                   let body = UserDefaults.standard.string(forKey: bodyKey) {
                    QuarryPairedBellRouter.shared.quarryScheduleDailyPairedRecurringNotifications(
                        title: title,
                        body: body,
                        identifierPrefix: dailyPrefix,
                        startFromDays: 1,
                        time: (first: (hour: 12, minute: 30), second: (hour: 20, minute: 00))
                    )
                } else {
                    debugPrint("No data in UserDefaults. Skipping notification scheduling.")
                }
            }
        }
    }
}
