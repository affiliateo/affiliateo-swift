#if os(iOS)
import UIKit
import XCTest
@testable import Affiliateo

/// 4.20.0, on the bubble itself: words beside the icon, the green dot beside
/// the red number, and the see-through gaps around both.
@MainActor
final class ChatBubbleLabelTests: XCTestCase {
    private let appId = "label-tests"

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: ChatRules.positionKey("label-tests"))
    }

    private func bubble(_ label: String? = "Chat with us", glass: Bool = false, rightToLeft: Bool = false) -> ChatBubbleView {
        ChatBubbleView(appId: appId, size: 56, glass: glass, label: label, rightToLeft: rightToLeft, room: 390) {}
    }

    private func onWindow(_ view: ChatBubbleView) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.addSubview(view)
        return window
    }

    private func words(_ view: UIView) -> UILabel? {
        for sub in view.subviews {
            if let label = sub as? UILabel, label.text == "Chat with us" { return label }
            if let label = words(sub) { return label }
        }
        return nil
    }

    func testTheCircleIsWhatItWas() {
        let view = bubble(nil)
        XCTAssertEqual(view.bounds.size, CGSize(width: 56, height: 56))
        XCTAssertNil(words(view))
    }

    func testWordsMakeItWiderNotTaller() throws {
        for glass in [false, true] {
            let view = bubble(glass: glass)
            XCTAssertEqual(view.bounds.height, 56)
            let label = try XCTUnwrap(words(view))
            XCTAssertEqual(label.frame.minX, 0.89 * 56, accuracy: 0.01)
            XCTAssertGreaterThanOrEqual(label.frame.width, label.intrinsicContentSize.width - 0.01)
            XCTAssertEqual(view.bounds.width, label.frame.maxX + 0.36 * 56, accuracy: 0.01)
            XCTAssertEqual(view.accessibilityLabel, "Chat with us")
        }
    }

    func testArabicIsMirrored() throws {
        let label = try XCTUnwrap(words(bubble(rightToLeft: true)))
        XCTAssertEqual(label.frame.minX, 0.36 * 56, accuracy: 0.01)
        XCTAssertEqual(label.textAlignment, .right)
    }

    func testItGrowsAwayFromItsCorner() {
        let right = bubble()
        let window = onWindow(right)
        right.position = "bottom-right"
        right.place()
        XCTAssertEqual(right.frame.maxX, 370, accuracy: 0.01)
        XCTAssertEqual(right.frame.width, right.width, accuracy: 0.01)
        let left = bubble()
        window.addSubview(left)
        left.position = "bottom-left"
        left.place()
        XCTAssertEqual(left.frame.minX, 20, accuracy: 0.01)
    }

    func testItOpensOnTheCircleThePersonLeft() {
        // Left at 300 from the right edge: the circle starts at 34.
        UserDefaults.standard.set(#"{"x":300,"y":200}"#, forKey: ChatRules.positionKey(appId))
        defer { UserDefaults.standard.removeObject(forKey: ChatRules.positionKey(appId)) }
        let circle = bubble(nil)
        let window = onWindow(circle)
        circle.place()
        XCTAssertEqual(circle.frame.minX, 34, accuracy: 0.01)
        let wide = bubble()
        window.addSubview(wide)
        wide.place()
        XCTAssertEqual(wide.frame.minX, 34, accuracy: 0.01)
        XCTAssertEqual(wide.frame.maxY, circle.frame.maxY, accuracy: 0.01)
    }

    func testTheDotShowsBesideTheNumberWithAGapAroundBoth() {
        let view = bubble(nil)
        view.update(unread: 0, online: false)
        XCTAssertEqual(view.gaps, [])
        view.update(unread: 0, online: true)
        XCTAssertEqual(view.gaps, [CGRect(x: -2, y: -2, width: 16, height: 16)])
        view.update(unread: 1, online: true)
        XCTAssertEqual(view.gaps, [CGRect(x: 40, y: -4, width: 20, height: 20), CGRect(x: -2, y: -2, width: 16, height: 16)])
        // At the far end of a bubble with words.
        let wide = bubble()
        wide.update(unread: 1, online: false)
        XCTAssertEqual(wide.gaps.first?.maxX ?? 0, wide.width + 4, accuracy: 0.01)
        // The X takes the dot's corner, gap and all.
        view.startHideMode(reduceMotion: true)
        XCTAssertEqual(view.gaps.count, 1)
        view.endHideMode()
        XCTAssertEqual(view.gaps.count, 2)
    }

    func testTheGapsAreCutOutOfTheBubble() throws {
        let view = bubble(nil)
        view.update(unread: 1, online: true)
        let face = try XCTUnwrap(view.layer.sublayers?.first { $0 is CAGradientLayer })
        let mask = try XCTUnwrap(face.mask as? CAShapeLayer)
        XCTAssertEqual(mask.fillRule, .evenOdd)
        let path = try XCTUnwrap(mask.path)
        // The middle stays; the number's and the dot's places are gone.
        XCTAssertTrue(path.contains(CGPoint(x: 28, y: 28), using: .evenOdd))
        XCTAssertFalse(path.contains(CGPoint(x: 50, y: 6), using: .evenOdd))
        XCTAssertFalse(path.contains(CGPoint(x: 6, y: 6), using: .evenOdd))
        view.update(unread: 0, online: false)
        XCTAssertNil(face.mask)
    }

    func testNoWhiteRings() {
        let view = bubble(nil)
        view.update(unread: 1, online: true)
        for sub in view.subviews where sub !== view.hideBadge { XCTAssertEqual(sub.layer.borderWidth, 0) }
        // The X keeps its white edge.
        XCTAssertEqual(view.hideBadge.layer.borderWidth, 2)
    }

    func testAWideBubbleTurnsLess() throws {
        let view = bubble()
        view.wiggle(now: 100)
        let group = try XCTUnwrap(view.layer.animation(forKey: ChatBubbleView.wiggleKey) as? CAAnimationGroup)
        let turn = try XCTUnwrap(group.animations?.compactMap { $0 as? CAKeyframeAnimation }.first { $0.keyPath == "transform.rotation.z" })
        let largest = (try XCTUnwrap(turn.values as? [Double]).map { abs($0) }.max() ?? 0) * 180 / Double.pi
        XCTAssertLessThan(largest, 15 * 56 / Double(view.width))
        XCTAssertGreaterThan(largest, 13 * 56 / Double(view.width))
    }
}
#endif
