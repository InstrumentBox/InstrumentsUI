//
//  RootControllerTransitionTests.swift
//
//  Copyright © 2026 Aleksei Zaikin.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NON-INFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

#if canImport(UIKit) && !os(watchOS)

import InstrumentsUI
import Testing
import UIKit

private final class AppearanceProbe: UIViewController {
   enum Event: Equatable {
      case willAppear(Bool)
      case didAppear(Bool)
      case willDisappear(Bool)
      case didDisappear(Bool)
   }

   var events: [Event] = []

   override func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      events.append(.willAppear(animated))
   }

   override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      events.append(.didAppear(animated))
   }

   override func viewWillDisappear(_ animated: Bool) {
      super.viewWillDisappear(animated)
      events.append(.willDisappear(animated))
   }

   override func viewDidDisappear(_ animated: Bool) {
      super.viewDidDisappear(animated)
      events.append(.didDisappear(animated))
   }
}

@MainActor
private final class TransitionSpy: NSObject, RootController.Delegate, UIViewControllerAnimatedTransitioning {
   struct Request: Equatable {
      let root: RootController
      let operation: RootController.Operation
      let from: UIViewController?
      let to: UIViewController?
   }

   private(set) var requests: [Request] = []
   private(set) var context: (any UIViewControllerContextTransitioning)?
   private(set) var endings: [Bool] = []
   private(set) var shown: [UIViewController?] = []

   func rootController(_ rootController: RootController, didShow contentViewController: UIViewController?) {
      shown.append(contentViewController)
   }

   func rootController(
      _ rootController: RootController,
      animationControllerFor operation: RootController.Operation,
      from previous: UIViewController?,
      to current: UIViewController?
   ) -> (any UIViewControllerAnimatedTransitioning)? {
      requests.append(Request(root: rootController, operation: operation, from: previous, to: current))
      return self
   }

   func transitionDuration(
      using transitionContext: (any UIViewControllerContextTransitioning)?
   ) -> TimeInterval {
      0.25
   }

   func animateTransition(using transitionContext: any UIViewControllerContextTransitioning) {
      context = transitionContext
      if let view = transitionContext.view(forKey: .to) {
         transitionContext.containerView.addSubview(view)
         view.frame = transitionContext.containerView.bounds
      }
   }

   func animationEnded(_ transitionCompleted: Bool) {
      endings.append(transitionCompleted)
   }
}

@MainActor
@Suite("Root controller transitions")
struct RootControllerTransitionTests {
   private let first = AppearanceProbe()
   private let root: RootController
   private let spy = TransitionSpy()

   init() {
      root = RootController(contentViewController: first)
      root.delegate = spy
      root.view.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
      root.view.layoutIfNeeded()
   }

   private func showRoot() {
      root.beginAppearanceTransition(true, animated: false)
      root.endAppearanceTransition()
      #expect(first.events == [.willAppear(false), .didAppear(false)])
      first.events.removeAll()
   }

   @Test("Child appearance follows the custom animator through completion or cancellation", arguments: [true, false])
   func customAppearance(completed: Bool) throws {
      showRoot()
      let next = AppearanceProbe()
      var results: [Bool] = []
      root.setContentViewController(next, animated: true) { result in
         results.append(result)
         if completed {
            #expect(first.events == [.willDisappear(true), .didDisappear(true)])
            #expect(next.events == [.willAppear(true), .didAppear(true)])
         } else {
            #expect(first.events == [.willDisappear(true), .willAppear(true), .didAppear(true)])
            #expect(next.events == [.willAppear(true), .willDisappear(true), .didDisappear(true)])
         }
      }
      #expect(first.events == [.willDisappear(true)])
      #expect(next.events == [.willAppear(true)])
      let context = try #require(spy.context)
      context.completeTransition(completed)
      context.completeTransition(!completed)
      #expect(results == [completed])
   }

   @Test("Child appearance follows the default animation and respects disabled animations", arguments: [true, false])
   func defaultAppearance(animated: Bool) async {
      showRoot()
      root.delegate = nil
      let next = AppearanceProbe()
      let (outgoing, incoming) = await withCheckedContinuation { continuation in
         let replace = {
            root.setContentViewController(next, animated: true) { _ in
               continuation.resume(returning: (first.events, next.events))
            }
         }
         if animated {
            replace()
         } else {
            UIView.performWithoutAnimation(replace)
         }
      }
      #expect(outgoing == [.willDisappear(animated), .didDisappear(animated)])
      #expect(incoming == [.willAppear(animated), .didAppear(animated)])
   }

   @Test("An offscreen transition leaves appearance to the next presentation of the root")
   func offscreenAppearance() throws {
      let next = AppearanceProbe()
      root.setContentViewController(next, animated: true)
      let context = try #require(spy.context)
      context.completeTransition(true)
      #expect(first.events.isEmpty)
      #expect(next.events.isEmpty)
      root.beginAppearanceTransition(true, animated: true)
      root.endAppearanceTransition()
      root.beginAppearanceTransition(false, animated: false)
      root.endAppearanceTransition()
      #expect(next.events == [.willAppear(true), .didAppear(true), .willDisappear(false), .didDisappear(false)])
   }

   @Test("A replacement during root appearance waits for the root before reporting didAppear")
   func replaceWhileAppearing() throws {
      root.beginAppearanceTransition(true, animated: true)
      let next = AppearanceProbe()
      root.setContentViewController(next, animated: true)
      let context = try #require(spy.context)
      context.completeTransition(true)
      #expect(first.events == [.willAppear(true), .willDisappear(true), .didDisappear(true)])
      #expect(next.events == [.willAppear(true)])
      root.endAppearanceTransition()
      #expect(next.events == [.willAppear(true), .didAppear(true)])
   }

   @Test("Hiding the root during a cancelled transition finishes both children once", arguments: [true, false])
   func hideDuringCancellation(rootFinishesFirst: Bool) throws {
      showRoot()
      let next = AppearanceProbe()
      root.setContentViewController(next, animated: true)
      let context = try #require(spy.context)
      root.beginAppearanceTransition(false, animated: true)
      if rootFinishesFirst {
         root.endAppearanceTransition()
         context.completeTransition(false)
      } else {
         context.completeTransition(false)
         root.endAppearanceTransition()
      }
      #expect(first.events == [.willDisappear(true), .didDisappear(true)])
      #expect(next.events == [.willAppear(true), .willDisappear(true), .didDisappear(true)])
      first.events.removeAll()
      showRoot()
   }

   @Test("An animator can insert the destination and the root keeps it laid out after completion")
   func replacement() throws {
      let next = UIViewController()
      var completions: [Bool] = []
      root.setContentViewController(next, animated: true) { completions.append($0) }

      let context = try #require(spy.context)
      #expect(spy.requests == [.init(root: root, operation: .replace, from: first, to: next)])
      #expect(context.viewController(forKey: .from) === first)
      #expect(context.viewController(forKey: .to) === next)
      #expect(context.view(forKey: .from) === first.view)
      #expect(context.view(forKey: .to) === next.view)
      #expect(context.isAnimated && !context.isInteractive)
      #expect(context.presentationStyle == .none)
      #expect(context.initialFrame(for: first) == root.view.bounds)
      #expect(context.finalFrame(for: next) == root.view.bounds)
      #expect(context.initialFrame(for: next) == .zero)
      #expect(context.finalFrame(for: first) == .zero)
      #expect(next.view.superview === context.containerView)
      #expect(completions.isEmpty)

      context.completeTransition(true)
      context.completeTransition(false)
      #expect(completions == [true])
      #expect(!context.transitionWasCancelled)
      #expect(spy.shown == [next])
      #expect(spy.endings == [true])
      #expect(root.contentViewController === next)
      #expect(root.children == [next])
      #expect(first.view.superview == nil)

      root.view.frame.size = CGSize(width: 480, height: 320)
      root.view.layoutIfNeeded()
      #expect(next.view.isDescendant(of: root.view))
      #expect(next.view.frame == root.view.bounds)
   }

   @Test("Both children keep their size during a custom slide", arguments: [true, false])
   func slideLayout(completed: Bool) throws {
      func addLabel(to view: UIView) -> UILabel {
         let label = UILabel()
         label.text = "Sign In"
         view.addSubview(label)
         prepareForConstraints(label)
         activateConstraints {
            label.centerAnchor.constraints(equalTo: view.centerAnchor)
         }
         return label
      }

      let fromLabel = addLabel(to: first.view)
      root.view.layoutIfNeeded()
      let originalFrame = fromLabel.frame
      let next = UIViewController()
      next.view.translatesAutoresizingMaskIntoConstraints = false
      let toLabel = addLabel(to: next.view)

      root.setContentViewController(next, animated: true)
      let context = try #require(spy.context)
      let container = context.containerView
      let offset = CGAffineTransform(translationX: container.bounds.width / 2, y: 0)
      first.view.transform = offset.inverted()
      next.view.transform = offset
      container.layoutIfNeeded()

      #expect(first.view.bounds.size == container.bounds.size)
      #expect(next.view.bounds.size == container.bounds.size)
      #expect(first.view.frame.maxX == next.view.frame.minX)
      #expect(fromLabel.frame == originalFrame)
      #expect(toLabel.frame == originalFrame)

      next.view.transform = .identity
      context.completeTransition(completed)
      #expect(!first.view.translatesAutoresizingMaskIntoConstraints)
      #expect(!next.view.translatesAutoresizingMaskIntoConstraints)
      #expect(root.children == [completed ? next : first])
   }

   @Test("Cancelling a replacement restores the previous child and removes the destination")
   func cancellation() throws {
      let next = UIViewController()
      let container = try #require(first.view.superview)
      first.view.alpha = 0.75
      var completions: [Bool] = []
      root.setContentViewController(next, animated: true) { completions.append($0) }

      let context = try #require(spy.context)
      #expect(next.view.superview === container)
      first.view.alpha = 0
      first.view.transform = CGAffineTransform(translationX: 40, y: 0)
      first.view.removeFromSuperview()
      next.view.alpha = 0.25
      context.completeTransition(false)
      #expect(context.transitionWasCancelled)
      #expect(completions == [false])
      #expect(spy.endings == [false])
      #expect(spy.shown == [first])
      #expect(root.contentViewController === first)
#if os(iOS)
      #expect(root.childForStatusBarStyle === first)
#endif
      #expect(root.children == [first])
      #expect(first.parent === root)
      #expect(first.view.superview === container)
      #expect(first.view.alpha == 0.75)
      #expect(first.view.transform == .identity)
      #expect(first.view.frame == container.bounds)
      #expect(next.parent == nil)
      #expect(next.view.superview == nil)
      #expect(next.view.alpha == 1)
   }

   @Test("A nonanimated change skips the animator and completes after didShow")
   func nonanimatedChange() {
      let next = UIViewController()
      var completions: [Bool] = []
      root.setContentViewController(next, animated: false) { completed in
         #expect(spy.shown == [next])
         completions.append(completed)
      }
      #expect(spy.requests.isEmpty)
      #expect(completions == [true])
      #expect(root.children == [next])
   }

   @Test("Removing and inserting content pass nil for the missing child")
   func removalAndInsertion() throws {
      showRoot()
      var completions: [Bool] = []
      root.setContentViewController(nil, animated: true) { completions.append($0) }
      let removal = try #require(spy.context)
      #expect(spy.requests == [.init(root: root, operation: .remove, from: first, to: nil)])
      #expect(removal.viewController(forKey: .from) === first)
      #expect(removal.viewController(forKey: .to) == nil)
      #expect(removal.view(forKey: .to) == nil)
      #expect(first.events == [.willDisappear(true)])
      removal.completeTransition(true)
      #expect(first.events == [.willDisappear(true), .didDisappear(true)])
      first.events.removeAll()
      #expect(root.children.isEmpty)
      #expect(first.view.superview == nil)
      #expect(completions == [true])

      root.setContentViewController(first, animated: true) { completions.append($0) }
      let insertion = try #require(spy.context)
      #expect(spy.requests == [
         .init(root: root, operation: .remove, from: first, to: nil),
         .init(root: root, operation: .insert, from: nil, to: first)
      ])
      #expect(insertion.viewController(forKey: .from) == nil)
      #expect(insertion.view(forKey: .from) == nil)
      #expect(insertion.viewController(forKey: .to) === first)
      #expect(first.events == [.willAppear(true)])
      insertion.completeTransition(true)
      #expect(first.events == [.willAppear(true), .didAppear(true)])
      #expect(root.children == [first])
      #expect(completions == [true, true])
   }

   @Test("Only the latest queued request starts after the active animator completes")
   func queuedRequests() throws {
      let second = UIViewController()
      let skipped = UIViewController()
      let last = UIViewController()
      var skippedResults: [Bool] = []
      var lastResults: [Bool] = []
      root.setContentViewController(second, animated: true)
      let active = try #require(spy.context)
      root.setContentViewController(skipped, animated: true) { skippedResults.append($0) }
      root.setContentViewController(last, animated: true) { lastResults.append($0) }
      #expect(skippedResults == [false])
      #expect(spy.requests == [.init(root: root, operation: .replace, from: first, to: second)])

      active.completeTransition(true)
      let pending = try #require(spy.context)
      #expect(spy.requests == [
         .init(root: root, operation: .replace, from: first, to: second),
         .init(root: root, operation: .replace, from: second, to: last)
      ])
      #expect(lastResults.isEmpty)
      pending.completeTransition(true)
      #expect(lastResults == [true])
      #expect(spy.endings == [true, true])
      #expect(!skipped.isViewLoaded)
      #expect(root.contentViewController === last)
      #expect(root.children == [last])
   }
}

#endif
