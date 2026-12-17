// swift-tools-version: 5.9
//
// SDK version: 4.21.1
// Swift Package Manager resolves the actual version from git tags, not
// from this file. The marker above documents the current source state
// so casual readers don't have to cross-reference the latest tag.
// 4.21.1: the red X that hides the bubble (hold it) is a circle, not a
//   rounded square.
// 4.21.0: the words stay on the chat bubble.
//   - "Chat with us", in the person's language or in the owner's own words,
//     is on the bubble all the time. 4.20.0 took it away once the chat had
//     been opened on the phone, and the bubble was a plain circle again.
//   - setChatBubbleLabel("") follows the dashboard, as nil does: there is no
//     bubble without words any more.
//   - The red number and the green dot are bigger and sit right on the
//     bubble's edge, with no ring and no gap around them. On a glass bubble
//     they are glass too, and the bubble has no white edge any more.
// 4.20.0: the chat opens at once, and the bubble can say "Chat with us".
//   - Once the bubble has been on screen for a second and a half, the chat
//     page is loaded ahead, out of sight, and the same page is kept after the
//     chat closes (30 minutes at most; never past a sign-out, a switch of
//     person or a change of the owner's words). Not in Low Power Mode, and not
//     while opted out. openChat() goes by the answer at hand and asks the
//     server behind it. Until the page is ready a spinner shows, and a page
//     that could not load is tried again while the chat is open.
//   - Words on the bubble, from the dashboard (config `bubble.label` and
//     `bubble.labels` per language) or the app's own code
//     (Affiliateo.setChatBubbleLabel(_:)), until the person opens the chat
//     once on this phone (affiliateo_chat_opened_<appId>); then the circle.
//   - The green dot also shows beside the red number, and both sit in a
//     see-through gap cut out of the bubble instead of a white ring.
//   - The phone tells the server once that the bubble was seen (POST
//     /api/live-chat/reach: app, device id, visitor id), for the count in the
//     dashboard's Live Chat settings. Not while opted out.
// 4.19.0: hold to hide the chat bubble.
//   - Held still for a second, the bubble does not open the chat: it rocks
//     like the Affiliateo app's cards in edit mode (2.5 degrees, 0.13 s a
//     swing; none with Reduce Motion) and a red X shows on its top-left
//     corner. A tap on the X hides it; a tap anywhere else, or five seconds,
//     ends it. A quick tap still opens the chat and a moving finger still
//     drags it. VoiceOver: the bubble's "Hide chat bubble" action.
//   - The phone remembers the hide (affiliateo_chat_hidden_<appId>):
//     showChatBubble() shows nothing until Affiliateo.restoreChatBubble().
//     Affiliateo.isChatBubbleHiddenByUser says whether it is hidden, and
//     Affiliateo.onChatBubbleHidden { } runs the app's code after each hide
//     (to turn its own switch off). hideChatBubble() and logout() leave the
//     person's hide alone.
// 4.18.0: affiliate codes, and a Mac says it is a Mac.
//   - Affiliateo.setAffiliateCode(_:) puts an affiliate's code on this device:
//     a coupon code without the coupon. The buyer types the code in a box the
//     app shows, and that affiliate gets the sale, with no discount, no store
//     involved and no match by IP address (POST /api/v1/mobile/affiliate-code:
//     campaign_id, device_id, code). It answers matched + refCode, or a
//     reason: notFound, invalid, off (the owner's switch), notReady (no
//     identify yet, or opted out), failed. A typed code beats a link match.
//     On RevenueCat apps the affiliateo_ref attribute is refreshed with it.
//   - A Mac app reports os "macOS" and model "Mac" (it said "iOS" and
//     "Unknown"), and a new Mac's device id starts "mac-".
// 4.17.0: Live Chat replies arrive as notifications, like messages, and the
//   chat bubble can wiggle.
//   - The wiggle: every so many seconds the bubble does one short wiggle
//     (0.9 s: the whole bubble turns left and right, three swings that die
//     down, and grows a touch) and rests. The seconds come from the new
//     Wiggle setting
//     in the dashboard's Live Chat settings (config `bubble.wiggle_seconds`,
//     0 = off; a server without the field never wiggles), or from the app's
//     own code: Affiliateo.setChatBubbleWiggle(seconds:) (3 at least, 0 or
//     nil = off). Only while the bubble is on screen, the chat is closed, the
//     app is in front and nobody drags it; never with Reduce Motion.
//   - Push: Affiliateo.setChatPushToken(_:) takes the APNs token from the
//     app delegate and registers the phone for this app's chat
//     (POST /api/live-chat/push-devices: bundle id, sandbox or production
//     from how the build was signed, device id, language), once each launch
//     and when the token, app, language or signed-in user changes. Not while
//     the chat is off for the app or the person opted out. logout() has the
//     server forget the phone until the next person starts a chat.
//   - Affiliateo.chatNotificationPresentation(for:) for `willPresent`: nil
//     for the app's own notifications, empty while the chat is open on
//     screen, otherwise banner + list + sound.
//   - Affiliateo.handleChatNotification(_:) for `didReceive`: true for a
//     chat notification; the chat opens over whatever is on screen, also
//     after a cold start.
//   - While the app is in front with the chat closed, a reply on a phone
//     WITHOUT a registered push token shows as a notification the SDK posts
//     itself, with the same look.
//   - Affiliateo.chatNotificationsAllowed(): a greeting nobody on the phone
//     has seen arrives as ONE notification once notifications are allowed.
//   - Opening the chat clears its notifications from the list.
//   The SDK never asks for the notification permission itself.
// 4.16.3: setChatBubblePadding(bottom:) takes any height (400 points at
//   most before), so an app can lift the bubble up beside its content, for
//   example between the steps of a paywall. The bubble still never goes
//   above the top of the safe area, and dragging it still stops at the
//   padding. No API changes.
// 4.16.2: tracked events wait instead of being lost. When the server is busy
//   or out of reach (no answer, a time out, 404, 408, 429 or 5xx) the queue
//   keeps the events and tries again after 5 seconds, then 10, 20 and so on
//   up to about 5 minutes, never sooner than the server's Retry-After asks.
//   They used to be dropped after three tries 5 seconds apart. Only a request
//   the server refuses (another 4xx) is dropped, with one line in the debug
//   log, and only the queue's size cap drops a waiting event. The events
//   still waiting are sent as the app goes to the background, inside a
//   background task, and a request with no answer is given up after 20
//   seconds. No API changes.
// 4.16.1: tracked events reach the server in fewer requests. A flush (about
//   every 5 seconds, or at 10 queued) sends the queued page(_:), track(_:)
//   and session events of one app and device as ONE request to
//   /api/v1/mobile/event, up to 100 events and 60,000 bytes a request, instead
//   of one request per event. No new delay and no new timer. Each event keeps
//   its own event_id and timestamp, so a resend after a lost answer is still
//   counted once. Purchases and ad ids still go one request each, in order
//   with the events, and Live Chat is unchanged. No API changes.
// 4.16.0: while the app shows the chat bubble and is in front,
//   the app's own live channel (/api/live-chat/app-stream) brings the owner's
//   on/off switch and the team's Online switches at once. Switched off, the
//   bubble goes and an open chat closes; otherwise the new look, corner,
//   size, screens, greeting and green dot apply as a fresh config read does.
// 4.15.4: the chat sheet opens a link in the browser (or Mail, or Phone)
//   only when the person taps it, never for a script or a redirect. It loads
//   only this app's own chat page: another app's chat page can no longer load
//   in it or hand over a key that replaces the person's. Frames inside the
//   page stay on Affiliateo's own address. The thread key moved from
//   UserDefaults to the Keychain, on this phone only and after its first
//   unlock, so it is never in a backup or on another phone; a key an older
//   version kept moves over once. Deleting the app still starts a new thread.
// 4.15.3: the chat bubble shows on the app's pages again on iOS 26 and
//   later. There the app's pages sit in a container of the window, not right
//   in it, and 4.15.2 put the bubble under that container, out of sight. It
//   now sits just above the container and below whatever is presented.
// 4.15.2: the chat bubble is for the app's pages: anything presented over
//   them (a sheet, a full-screen cover, an alert) covers it, also after the
//   app comes back to the front or page(_:) is sent (it used to jump on top).
//   A chat that fails to present (the screen on top was busy) no longer
//   leaves the bubble hidden. VoiceOver says the bubble in the phone's
//   language (16 languages) with the unread count. The live socket sends the
//   thread key in its Authorization header, not in its address. Builds with
//   an Xcode older than 26 again (Liquid Glass only with the iOS 26 SDK).
// 4.15.1: Live Chat privacy on shared phones. identify(_:) with a different
//   user (no logout() in between) forgets the last person's chat first, as
//   logout() does; signing in from anonymous keeps the person's own thread.
//   A thread key the open chat hands over after a sign-out is no longer
//   saved again. The chat page runs in a private web data store, and
//   logout() removes whatever an older version left in web storage for
//   Affiliateo's host, so no key or transcript copy stays on the phone.
// 4.15.0: Live Chat opens as a sheet that slides up over the app (with its
//   handle; pulled down or the page's close button closes it), and the
//   owner's new "Glass" bubble style: Liquid Glass on iOS 26 and later,
//   frosted glass before. setChatBubblePadding(bottom:) keeps the bubble
//   above the app's own tab bar or floating button. The bubble shows at once
//   on launch from the last answer the phone kept, then checks the server.
//   setChatBubbleLook(...) sets the app's own colors, style, corner, size and
//   send color over the dashboard's, and setChatPlaceholder(_:) the message
//   box text in the app's own words and language. The green dot also shows
//   while the affiliate who brought this person is online.
// 4.14.2: logout() forgets the person's chat, so the next person on the
//   phone starts a new thread; the speech bubble fills 60% of the circle.
// 4.14.1: Live Chat's "auto" bubble size: small on an iPhone, medium on an
//   iPad, the size a new app starts with. The red number and the green dot
//   now scale with the bubble, so a small bubble keeps the same look.
// 4.14.0: Live Chat. Affiliateo.showChatBubble() draws a draggable chat
//   bubble over the app's screens and Affiliateo.openChat() opens the chat
//   from the app's own button; the business answers from the Live Chat inbox
//   in its dashboard. The chat screen is Affiliateo's hosted chat page in a
//   web view, full screen. Nothing shows until the app calls one of them, nor
//   while the business has the chat off for the app. The bubble shows unread
//   replies and whether the team is online; chatAvailable() answers whether
//   the chat is on, hideChatBubble() takes the bubble away. The owner picks,
//   per app in the dashboard, the corner it starts in, its size, a greeting
//   that counts as one unread message until the chat is first opened, and the
//   screens it shows on (matched against the names sent with page(_:)). The
//   red number is live while the app is open (a socket on the thread). iOS
//   only.
// 4.13.0: the App Store's own price for the app's products. Once a day, in
//   the background, a phone on the US App Store reads the products
//   Affiliateo asks about (StoreKit 2, the product's own price, never an
//   intro offer) and reports them, so the app's product cards on Affiliateo
//   show the store's exact price without any App Store key. Nothing about
//   the person is sent, nothing to call, never blocks or throws, and
//   nothing while opted out.
// 4.12.0: free access for apps that sell without RevenueCat (StoreKit,
//   Google Play Billing, Adapty, Stripe). identify(_:email:) takes the
//   signed-in person's email and sends only its SHA-256 (trimmed and
//   lowercased first), never the address. New Affiliateo.freeAccess() asks
//   whether the app owner gave that person free access and answers
//   { active, productId, expiresAt }; it never throws, saves each answer on
//   the phone, and when offline uses the saved one while its end is ahead and
//   it is at most 7 days old. logout() forgets it. First test target.
// 4.11.0: sign-in and sign-out follow Affiliateo's customers (one person per
//   app, the RevenueCat model). New logout() for sign-out: the device starts
//   over as anonymous and tracking carries on with the same device id,
//   visitor id and appAccountToken. reset() is now the same as logout() (it
//   used to clear appAccountToken until the app relaunched). identify(_:)
//   does nothing while opted out, skips placeholder ids ("null", "guest",
//   "0", $RCAnonymousID:...), stores the id and re-sends it once per launch,
//   and retries a sign-in that raced ahead of the launch's first identify.
//   A different user signing in on the same device now switches it.
// 4.10.0: every user gets the purchase tag (the Affiliateo visitor id), so
//   sales from people who did not come through an affiliate are tied to their
//   phone too. state.appAccountToken is now the visitor id for every device
//   (it was only set for affiliate matches, from a per-affiliate token the SDK
//   minted and registered). Same name, no code changes in the app.
// 4.9.0: app sales to the ad networks. Affiliateo.purchase(...) reports a
//   purchase from the paywall (plus a StoreKit 2 overload), and identify now
//   carries the advertising ids the person allowed: the IDFA only after
//   "Allow" on the app's own tracking prompt (the SDK never prompts), the
//   tracking answer itself, the Meta SDK's anonymous id when the app ships
//   it, and the bundle id. A changed tracking answer is sent when the app
//   comes back to the front. Additive, no API changes.
// 4.8.0: a dedup key on every event, so a retry cannot double-count.
// 4.7.0: the SDK now READS the RevenueCat App User ID itself (on identify and
//   on foreground) instead of waiting for the host app to call
//   setRevenueCatUser. That call remains for apps that want to control the
//   timing. Powers the owner-granted free-access switch in the dashboard.
// 4.6.0: setRevenueCatUser(_:) added — report the RevenueCat App User ID so an
//   app owner can grant an affiliate complimentary access.
// 4.5.0: campaigns are now apps — init(appId:) is the documented spelling,
//   init(campaignId:) still works (deprecated).
// 4.4.1: RevenueCat attributes now include affiliateo_visitor_id on every
//        identify (not just affiliate-matched), so purchases link back to the
//        tracked visitor (per-buyer spend, funnels, ad ROAS).
// 4.4.0: version alignment — every Affiliateo SDK (web, React Native,
// Swift, Kotlin, Flutter) now ships the same version number. Identical
// source to 3.2.0.
// 3.2.0: Apple Search Ads attribution — the SDK grabs the AdServices
// token once per install (iOS 14.3+, no ATT prompt) and hands it to the
// backend, which redeems it with Apple for campaign/ad-group/keyword
// attribution. Additive, no API changes.

import PackageDescription

let package = Package(
    name: "Affiliateo",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "Affiliateo",
            targets: ["Affiliateo"]
        ),
    ],
    targets: [
        .target(
            name: "Affiliateo",
            path: "Sources/Affiliateo"
        ),
        .testTarget(
            name: "AffiliateoTests",
            dependencies: ["Affiliateo"],
            path: "Tests/AffiliateoTests"
        ),
    ]
)
