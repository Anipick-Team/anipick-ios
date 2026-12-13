import Analytics
import Foundation
import Testing

@testable import AnalyticsLive

/// Firebase를 켜지 않은 상태(테스트 번들엔 GoogleService-Info.plist가 없다)에서만 시험한다.
@Suite("FirebaseAnalyticsTracker")
struct FirebaseAnalyticsTrackerTests {
    @Test("파라미터 값을 레거시와 같은 Swift 타입으로 바꾼다 (Int·Double·String)")
    func convertsParameters() {
        let converted = FirebaseAnalyticsTracker.firebaseParameters([
            "anime_id": .int(7),
            "rating": .double(4.5),
            "anime_title": .string("A"),
        ])

        #expect(converted.count == 3)
        #expect(converted["anime_id"] as? Int == 7)
        #expect(converted["rating"] as? Double == 4.5)
        #expect(converted["anime_title"] as? String == "A")
        // Int가 Double로 바뀌면 Firebase에 다른 타입으로 전송된다
        #expect(type(of: converted["anime_id"]!) == Int.self)
        #expect(type(of: converted["rating"]!) == Double.self)
    }

    @Test(
        "plist가 없으면 Firebase를 켜지 않고, 트래커 호출도 건너뛰어 멈추지 않는다 (CI 빌드)",
        .enabled(if: Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") == nil)
    )
    func skipsCallsWhenNotConfigured() {
        AnalyticsLive.configure()
        #expect(AnalyticsLive.isConfigured == false)

        let tracker = FirebaseAnalyticsTracker()
        tracker.log(.screenView(name: "home"))
        tracker.markScreen("home")
        tracker.setUser(id: "1", loginMethod: "email")
        tracker.recordNonFatal(NSError(domain: "Test", code: 0), breadcrumb: "test")
    }
}
