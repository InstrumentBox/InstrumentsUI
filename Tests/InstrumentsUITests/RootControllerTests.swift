//
//  RootControllerTests.swift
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

@MainActor
private final class RootDelegate: NSObject, RootController.Delegate {
   enum Event: Equatable {
      case willShow(UIViewController?)
      case didShow(UIViewController?)
   }

   private(set) var events: [Event] = []
   var onWillShow: ((UIViewController?) -> Void)?
   var duration: TimeInterval = 0.05

   func rootController(
      _ rootController: RootController,
      propertiesForTransitionFrom previous: UIViewController?,
      to current: UIViewController?
   ) -> RootTransitionProperties {
      RootTransitionProperties(duration: duration, options: .transitionCrossDissolve)
   }

   func rootController(_ rootController: RootController, willShow contentViewController: UIViewController?) {
      events.append(.willShow(contentViewController))
      onWillShow?(contentViewController)
   }

   func rootController(_ rootController: RootController, didShow contentViewController: UIViewController?) {
      events.append(.didShow(contentViewController))
   }
}

private final class RootChild: UIViewController {
   private(set) var moves: [String] = []
   var onLoad: (() -> Void)?

   override func viewDidLoad() {
      super.viewDidLoad()
      onLoad?()
   }

   override func willMove(toParent parent: UIViewController?) {
      super.willMove(toParent: parent)
      moves.append(parent == nil ? "willRemove" : "willAdd")
   }

   override func didMove(toParent parent: UIViewController?) {
      super.didMove(toParent: parent)
      moves.append(parent == nil ? "didRemove" : "didAdd")
   }
}

@MainActor
@Suite("Root controller")
struct RootControllerTests {
   @Test("Selecting content before loading installs only the last child on first load")
   func initialContent() {
      let initial = UIViewController()
      let selected = RootChild()
      let root = RootController(contentViewController: initial)
      let delegate = RootDelegate()
      root.delegate = delegate

      root.contentViewController = selected
      #expect(root.contentViewController === selected)
      #expect(!root.isViewLoaded)
      #expect(!selected.isViewLoaded)
      #expect(root.children.isEmpty)
      #expect(delegate.events.isEmpty)

      root.loadViewIfNeeded()
      #expect(!initial.isViewLoaded)
      #expect(root.children == [selected])
      #expect(selected.parent === root)
      #expect(selected.viewIfLoaded?.isDescendant(of: root.view) == true)
      #expect(selected.moves == ["willAdd", "didAdd"])
      #expect(delegate.events.isEmpty)
   }

   @Test("Selecting the current child preserves its view without moves or delegate callbacks")
   func sameContent() throws {
      let child = RootChild()
      let root = RootController(contentViewController: child)
      root.loadViewIfNeeded()
      let view = try #require(child.viewIfLoaded)
      let delegate = RootDelegate()
      root.delegate = delegate

      root.contentViewController = child
      #expect(root.children == [child])
      #expect(child.parent === root)
      #expect(child.viewIfLoaded === view)
      #expect(view.isDescendant(of: root.view))
      #expect(child.moves == ["willAdd", "didAdd"])
      #expect(delegate.events.isEmpty)
   }

   @Test("Replacing and clearing content without animation completes synchronously")
   func replaceAndClear() throws {
      let first = RootChild()
      let second = RootChild()
      let root = RootController(contentViewController: first)
      root.loadViewIfNeeded()
      let firstView = try #require(first.viewIfLoaded)
      let delegate = RootDelegate()
      root.delegate = delegate

      root.setContentViewController(second, animated: false)
      #expect(first.parent == nil)
      #expect(firstView.superview == nil)
      #expect(first.moves == ["willAdd", "didAdd", "willRemove", "didRemove"])
      #expect(root.contentViewController === second)
      #expect(root.children == [second])
      #expect(second.parent === root)
      let secondView = try #require(second.viewIfLoaded)
      #expect(secondView.isDescendant(of: root.view))
      #expect(second.moves == ["willAdd", "didAdd"])
      #expect(delegate.events == [.willShow(second), .didShow(second)])

      root.contentViewController = nil
      #expect(root.contentViewController == nil)
      #expect(root.children.isEmpty)
      #expect(second.parent == nil)
      #expect(secondView.superview == nil)
      #expect(second.moves == ["willAdd", "didAdd", "willRemove", "didRemove"])
      #expect(delegate.events == [.willShow(second), .didShow(second), .willShow(nil), .didShow(nil)])
   }

   @Test("Replacing content while unloaded leaves no stale child on reload")
   func reload() throws {
      let first = UIViewController()
      let second = UIViewController()
      let root = RootController(contentViewController: first)
      root.loadViewIfNeeded()
      let firstView = try #require(first.viewIfLoaded)

      root.view = nil
      root.contentViewController = second
      #expect(!root.isViewLoaded)
      #expect(!second.isViewLoaded)

      root.loadViewIfNeeded()
      #expect(first.parent == nil)
      #expect(firstView.superview == nil)
      #expect(root.children == [second])
      #expect(second.parent === root)
      #expect(second.viewIfLoaded?.isDescendant(of: root.view) == true)
   }

   @Test("Reloading the same child restores its view without repeating containment callbacks")
   func reloadSameContent() throws {
      let child = RootChild()
      let root = RootController(contentViewController: child)
      root.loadViewIfNeeded()
      let oldView = try #require(child.viewIfLoaded)
      root.view = nil
      child.view = nil

      root.loadViewIfNeeded()
      let newView = try #require(child.viewIfLoaded)
      #expect(newView !== oldView)
      #expect(newView.isDescendant(of: root.view))
      #expect(!oldView.isDescendant(of: root.view))
      #expect(child.moves == ["willAdd", "didAdd"])
   }

   @Test("A request from willShow waits for didShow and only the last request takes effect")
   func nestedChange() {
      let root = RootController(contentViewController: UIViewController())
      root.loadViewIfNeeded()
      let delegate = RootDelegate()
      root.delegate = delegate
      let next = RootChild()
      let skipped = UIViewController()
      delegate.onWillShow = { content in
         guard content === next else { return }
         root.contentViewController = skipped
         root.contentViewController = nil
      }

      root.contentViewController = next
      #expect(delegate.events == [.willShow(next), .didShow(next), .willShow(nil), .didShow(nil)])
      #expect(next.moves == ["willAdd", "didAdd", "willRemove", "didRemove"])
      #expect(!skipped.isViewLoaded)
      #expect(root.contentViewController == nil)
      #expect(root.children.isEmpty)
   }

   @Test("The first child can request replacement while loading its view")
   func replaceDuringLoad() {
      let first = RootChild()
      let next = RootChild()
      let root = RootController(contentViewController: first)
      first.onLoad = { [weak root] in
         root?.contentViewController = next
      }
      root.loadViewIfNeeded()

      #expect(first.moves == ["willAdd", "didAdd", "willRemove", "didRemove"])
      #expect(first.viewIfLoaded?.superview == nil)
      #expect(root.children == [next])
      #expect(next.rootController === root)
      #expect(next.viewIfLoaded?.isDescendant(of: root.view) == true)
   }

   @Test("A zero duration transition finishes before returning")
   func zeroDuration() {
      let root = RootController(contentViewController: UIViewController())
      root.loadViewIfNeeded()
      let delegate = RootDelegate()
      delegate.duration = 0
      root.delegate = delegate

      root.setContentViewController(nil, animated: true)
      root.contentViewController = nil
      #expect(root.children.isEmpty)
      #expect(delegate.events == [.willShow(nil), .didShow(nil)])
   }

   @Test("Returning to the original child during an animation keeps the final hierarchy intact")
   func overlappingChanges() async throws {
      let first = RootChild()
      let second = RootChild()
      let root = RootController(contentViewController: first)
      root.loadViewIfNeeded()
      let delegate = RootDelegate()
      root.delegate = delegate

      root.setContentViewController(second, animated: true)
      root.contentViewController = first
      let deadline = ContinuousClock.now + .seconds(2)
      while delegate.events.count < 4 && ContinuousClock.now < deadline {
         try await Task.sleep(for: .milliseconds(10))
      }

      #expect(delegate.events == [.willShow(second), .didShow(second), .willShow(first), .didShow(first)])
      #expect(root.contentViewController === first)
      #expect(root.children == [first])
      #expect(first.viewIfLoaded?.isDescendant(of: root.view) == true)
      #expect(second.viewIfLoaded?.superview == nil)
      #expect(second.moves == ["willAdd", "didAdd", "willRemove", "didRemove"])
   }
}

#endif
