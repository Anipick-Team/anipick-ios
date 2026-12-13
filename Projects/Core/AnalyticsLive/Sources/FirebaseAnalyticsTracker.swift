import Analytics
import FirebaseAnalytics
import FirebaseCore
import FirebaseCrashlytics
import Foundation

public enum AnalyticsLive {
    /// 앱 시작 시 1회. Firebase를 쓰는 어떤 호출보다 먼저 부른다.
    ///
    /// `GoogleService-Info.plist`는 커밋하지 않는다. plist가 없는 빌드(CI, plist를 받지 않은 클론)에서
    /// `FirebaseApp.configure()`는 예외로 앱을 멈추므로, 그때는 Firebase를 켜지 않는다.
    public static func configure() {
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            return
        }
        FirebaseApp.configure()
    }

    /// `configure()`가 Firebase를 켰는지. 켜지 않았으면 Firebase 호출을 건너뛴다
    /// (`configure()` 없이 Crashlytics를 부르면 크래시한다).
    static var isConfigured: Bool {
        FirebaseApp.app() != nil
    }
}

/// Firebase Analytics·Crashlytics로 보낸다.
///
/// 이 파일은 우리 `Analytics` 모듈과 `FirebaseAnalytics`를 함께 import하므로, 이름 `Analytics`가
/// Firebase 타입으로 해석된다. Firebase 쪽은 `FirebaseAnalytics.Analytics`로 한정해 쓴다.
public struct FirebaseAnalyticsTracker: AnalyticsTracking {
    public init() {}

    public func log(_ event: AnalyticsEvent) {
        guard AnalyticsLive.isConfigured else { return }
        FirebaseAnalytics.Analytics.logEvent(
            event.name,
            parameters: Self.firebaseParameters(event.parameters)
        )
    }

    public func recordNonFatal(_ error: any Error, breadcrumb: String) {
        guard AnalyticsLive.isConfigured else { return }
        let crashlytics = Crashlytics.crashlytics()
        crashlytics.log(breadcrumb)
        crashlytics.record(error: error)
    }

    public func setUser(id: String?, loginMethod: String?) {
        guard AnalyticsLive.isConfigured else { return }
        let crashlytics = Crashlytics.crashlytics()
        crashlytics.setUserID(id)
        crashlytics.setCustomValue(loginMethod, forKey: "login_method")
        FirebaseAnalytics.Analytics.setUserID(id)
        FirebaseAnalytics.Analytics.setUserProperty(loginMethod, forName: "login_method")
    }

    public func markScreen(_ name: String) {
        guard AnalyticsLive.isConfigured else { return }
        let crashlytics = Crashlytics.crashlytics()
        crashlytics.setCustomValue(name, forKey: "last_screen")
        crashlytics.log("[Screen] \(name)")
    }

    static func firebaseParameters(_ parameters: [String: AnalyticsValue]) -> [String: Any] {
        return parameters.mapValues { value -> Any in
            switch value {
            case .string(let string):
                return string
            case .int(let int):
                return int
            case .double(let double):
                return double
            }
        }
    }
}
