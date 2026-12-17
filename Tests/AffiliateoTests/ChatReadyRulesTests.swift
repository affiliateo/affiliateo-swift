import Foundation
import XCTest
@testable import Affiliateo

/// 4.20.0, the rules: words on the bubble, where it hangs, when a chat page
/// loaded ahead still serves, and who is counted as having seen the bubble.
final class ChatReadyRulesTests: XCTestCase {
    // MARK: The words

    private func bubble(_ json: String) -> ChatRules.Bubble {
        ChatRules.parseConfig(Data("{\"enabled\":true,\"bubble\":\(json)}".utf8)).bubble
    }

    func testTheWordsComeWithTheConfig() {
        let b = bubble(##"{"label":" Chat  with us ","labels":{"es":"Habla con nosotros","pt-BR":"Fale com a gente","de":"  ","fr":7}}"##)
        XCTAssertEqual(b.label, "Chat with us")
        XCTAssertEqual(b.labels, ["es": "Habla con nosotros", "pt": "Fale com a gente"])
        // A server from before them, or an owner who has them off.
        XCTAssertNil(bubble("{}").label)
        XCTAssertNil(bubble(##"{"label":null,"labels":{}}"##).label)
        XCTAssertEqual(bubble(##"{"label":null}"##), ChatRules.Bubble.standard)
    }

    func testThePersonsLanguageThenTheMainWords() {
        let b = bubble(##"{"label":"Chat with us","labels":{"es":"Habla con nosotros"}}"##)
        XCTAssertEqual(ChatRules.bubbleLabel(own: nil, bubble: b, language: "es-MX", opened: false), "Habla con nosotros")
        XCTAssertEqual(ChatRules.bubbleLabel(own: nil, bubble: b, language: "sv", opened: false), "Chat with us")
    }

    func testTheAppsOwnWordsWinAndEmptyMeansNone() {
        let b = bubble(##"{"label":"Chat with us"}"##)
        XCTAssertEqual(ChatRules.bubbleLabel(own: " Ask\n us ", bubble: b, language: "en", opened: false), "Ask us")
        XCTAssertNil(ChatRules.bubbleLabel(own: "", bubble: b, language: "en", opened: false))
        XCTAssertNil(ChatRules.bubbleLabel(own: "   ", bubble: b, language: "en", opened: false))
    }

    func testNoWordsOnceTheChatWasOpened() {
        let b = bubble(##"{"label":"Chat with us"}"##)
        XCTAssertNil(ChatRules.bubbleLabel(own: nil, bubble: b, language: "en", opened: true))
        XCTAssertNil(ChatRules.bubbleLabel(own: "Ask us", bubble: b, language: "en", opened: true))
    }

    func testLongWordsAreCutAt24Characters() {
        XCTAssertEqual(ChatRules.labelText(String(repeating: "a", count: 40))?.count, 24)
        // Cut at a space: no space left at the end.
        XCTAssertEqual(ChatRules.labelText("Posez votre question ici svp"), "Posez votre question ici")
        // Characters as people count them.
        XCTAssertEqual(ChatRules.labelText(String(repeating: "👩‍👧", count: 30))?.count, 24)
    }

    // MARK: Width and place

    func testTheWidthFollowsTheWordsUpToTheWindow() {
        // 0.29 + 0.46 + 0.14 + 0.36 of 56 = 70 around the words.
        XCTAssertEqual(ChatRules.labelMetrics(size: 56).around, 70, accuracy: 0.0001)
        XCTAssertEqual(ChatRules.labelWidth(size: 56, text: 94, window: 390), 164)
        XCTAssertEqual(ChatRules.labelWidth(size: 56, text: 900, window: 390), 350)
        XCTAssertEqual(ChatRules.labelWidth(size: 56, text: 0, window: 10), 56)
    }

    func testItHangsOnTheSideItsCircleIsOn() {
        XCTAssertTrue(ChatRules.hangsRight(x: 20, size: 56, window: 390))
        XCTAssertFalse(ChatRules.hangsRight(x: 314, size: 56, window: 390))
        // The very middle counts as right.
        XCTAssertTrue(ChatRules.hangsRight(x: 167, size: 56, window: 390))
    }

    func testTheWholeBubbleStaysInTheWindow() {
        let insets = (left: 0.0, right: 0.0)
        // On the right: its left end stops 8 points from the window's left edge.
        XCTAssertEqual(ChatRules.clampedX(-30, size: 56, width: 164, window: 390, insets: insets, hangsRight: true), 8)
        XCTAssertEqual(ChatRules.clampedX(380, size: 56, width: 164, window: 390, insets: insets, hangsRight: true), 390 - 164 - 8)
        // On the left: its right end stops 8 points from the window's right edge.
        XCTAssertEqual(ChatRules.clampedX(0, size: 56, width: 164, window: 390, insets: insets, hangsRight: false), 8 + 108)
        XCTAssertEqual(ChatRules.clampedX(380, size: 56, width: 164, window: 390, insets: insets, hangsRight: false), 390 - 56 - 8)
        // The circle as before.
        XCTAssertEqual(ChatRules.clampedX(380, size: 56, width: 56, window: 390, insets: (left: 10, right: 0), hangsRight: true), 390 - 56 - 18)
    }

    func testLettingGoPicksTheSideByTheMiddleAndMovesNothing() {
        // Hung on the right, dragged far left: left edge 20, so it hangs on
        // the left from now on, its circle at that end.
        let dragged = 390.0 - 20 - 164
        let settled = ChatRules.settledX(dragged, size: 56, width: 164, window: 390, hangsRight: true)
        XCTAssertEqual(390 - settled - 56, 20)
        XCTAssertFalse(ChatRules.hangsRight(x: settled, size: 56, window: 390))
        // And back.
        let back = ChatRules.settledX(390 - 56 - 200, size: 56, width: 164, window: 390, hangsRight: false)
        XCTAssertEqual(390 - back, 200 + 164)
        XCTAssertTrue(ChatRules.hangsRight(x: back, size: 56, window: 390))
        // Let go on the side it hangs on: the place is kept as it is.
        XCTAssertEqual(ChatRules.settledX(20, size: 56, width: 164, window: 390, hangsRight: true), 20)
        XCTAssertEqual(ChatRules.settledX(300, size: 56, width: 56, window: 390, hangsRight: true), 300)
    }

    func testAWideBubbleTurnsLess() {
        XCTAssertEqual(ChatRules.turnShare(size: 56, width: 56), 1)
        XCTAssertEqual(ChatRules.turnShare(size: 56, width: 168), 1.0 / 3, accuracy: 0.0001)
    }

    // MARK: The page

    private func env(optedOut: Bool = false, deviceId: String? = "dev-1", visitorId: String? = "v-1") -> ChatRules.Env {
        ChatRules.Env(appId: "my-app", apiUrl: "https://affiliateo.com", deviceId: deviceId, visitorId: visitorId, userId: nil, optedOut: optedOut, debug: false)
    }

    private func key(_ change: (inout ChatRules.PageKey) -> Void = { _ in }) -> ChatRules.PageKey {
        var key = ChatRules.PageKey(
            apiUrl: "https://affiliateo.com", appId: "my-app", deviceId: "dev-1", visitorId: "v-1", userId: nil, optedOut: false,
            signOuts: 0, dark: false, language: "en-US", sendColor: nil, placeholder: nil, facts: "{}"
        )
        change(&key)
        return key
    }

    private func keeps(_ wanted: ChatRules.PageKey, pageToken: String? = nil, storedToken: String? = nil, ready: Bool = true, age: TimeInterval = 60) -> Bool {
        ChatRules.keepsPage(made: key(), wanted: wanted, pageToken: pageToken, storedToken: storedToken, ready: ready, age: age)
    }

    func testAPageServesWhileNothingItWasMadeWithChanged() {
        XCTAssertTrue(keeps(key()))
        XCTAssertTrue(keeps(key(), pageToken: "lct_a", storedToken: "lct_a"))
    }

    func testEverythingAPageWasMadeWithThrowsItAwayWhenItChanges() {
        let changes: [(inout ChatRules.PageKey) -> Void] = [
            { $0.apiUrl = "https://example.com" }, { $0.appId = "other" }, { $0.deviceId = nil }, { $0.visitorId = "v-2" },
            { $0.userId = "u-1" }, { $0.optedOut = true }, { $0.signOuts = 1 }, { $0.dark = true }, { $0.language = "es" },
            { $0.sendColor = "#ff0000" }, { $0.placeholder = "Ask" }, { $0.facts = "{\"greeting\":\"Hi\"}" },
        ]
        for (index, change) in changes.enumerated() { XCTAssertFalse(keeps(key(change)), "change \(index)") }
        XCTAssertFalse(keeps(key(), pageToken: nil, storedToken: "lct_a"))
        XCTAssertFalse(keeps(key(), pageToken: "lct_a", storedToken: nil))
    }

    func testAnOldOrStuckPageIsMadeAgain() {
        XCTAssertTrue(keeps(key(), age: 29 * 60))
        XCTAssertFalse(keeps(key(), age: 30 * 60))
        XCTAssertFalse(keeps(key(), age: -5))
        XCTAssertTrue(keeps(key(), ready: false, age: 5))
        XCTAssertFalse(keeps(key(), ready: false, age: 21))
    }

    func testOnlyAServerInTroubleIsTriedAgain() {
        for status in [500, 502, 503, 520, 408, 429] { XCTAssertTrue(ChatRules.pageFailed(status: status), "\(status)") }
        for status in [200, 304, 403, 404] { XCTAssertFalse(ChatRules.pageFailed(status: status), "\(status)") }
    }

    func testWhoIsOnlineIsNoPartOfThePage() {
        let a = ChatRules.configFacts(Data(##"{"enabled":true,"online":true,"show_bubble":true,"greeting":"Hi"}"##.utf8))
        let b = ChatRules.configFacts(Data(##"{"greeting":"Hi","show_bubble":true,"online":false,"enabled":true}"##.utf8))
        let c = ChatRules.configFacts(Data(##"{"greeting":"Hello","enabled":true}"##.utf8))
        XCTAssertNotNil(a)
        XCTAssertEqual(a, b)
        XCTAssertNotEqual(a, c)
        XCTAssertNil(ChatRules.configFacts(nil))
        XCTAssertNil(ChatRules.configFacts(Data("nope".utf8)))
    }

    func testAPageLoadedAheadSaysSo() {
        func parts(_ warm: Bool) -> [Substring] {
            ChatRules.chatURL(env: env(), token: nil, platform: "ios", language: "en", theme: nil, warm: warm)?.fragment?.split(separator: "&") ?? []
        }
        XCTAssertTrue(parts(true).contains("warm=1"))
        XCTAssertFalse(parts(false).contains("warm=1"))
    }

    func testTheHostScriptIsThePagesOwn() {
        XCTAssertEqual(ChatRules.hostScript(open: true), "window.__affiliateoChatOpen=true;window.dispatchEvent(new Event('affiliateo-chat-host'))")
        XCTAssertEqual(ChatRules.hostScript(open: false), "window.__affiliateoChatOpen=false;window.dispatchEvent(new Event('affiliateo-chat-host'))")
    }

    // MARK: Who saw the bubble

    func testTheSeenCall() {
        XCTAssertEqual(ChatRules.reachURL(apiUrl: "https://affiliateo.com/")?.absoluteString, "https://affiliateo.com/api/live-chat/reach")
        let body = ChatRules.seenBody(env: env())
        XCTAssertEqual(body as? [String: String], ["app": "my-app", "step": "seen", "person": "dev-1", "platform": "ios", "visitor_id": "v-1"])
        XCTAssertNil(ChatRules.seenBody(env: env(visitorId: nil))?["visitor_id"])
        XCTAssertNil(ChatRules.seenBody(env: env(optedOut: true)))
        XCTAssertNil(ChatRules.seenBody(env: env(deviceId: nil)))
    }
}
