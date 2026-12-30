//
//  ViewControllerIntegrationTests.swift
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

@Controller
final class BindingViewController: UIViewController {
   @Outlet private var _button: UIButton

   @Action(\._button, for: .touchDown)
   private func toggleSelection() {
      _button.isSelected.toggle()
   }
}

@Controller
final class ActionViewController: UIViewController {
   private(set) var events: [UIControl.Event] = []

   @Action(\._button, \._other)
   private func tap() {
      events.append(.touchUpInside)
   }

   @Action(\._button, \._other, for: .touchDown)
   private func press() {
      events.append(.touchDown)
   }
}

@Controller
final class PairViewController: UIViewController {
   @Child let _headerViewController = ChildProbe()
   @Child let otherViewController = ChildProbe()
}

@Controller(passController: true)
final class TargetViewController: UIViewController {
   @Child private let _footer = UIViewController()
   @Outlet private var _button: UIButton

   @Action
   func tap() {
      _button.isSelected.toggle()
   }
}

final class ChildProbe: UIViewController {
   private(set) var moves: [String] = []

   override func willMove(toParent parent: UIViewController?) {
      super.willMove(toParent: parent)
      moves.append("willMove")
   }

   override func loadView() {
      #expect(parent != nil)
      view = UIView()
      moves.append("loadView")
   }

   override func didMove(toParent parent: UIViewController?) {
      super.didMove(toParent: parent)
      #expect(view.superview === parent?.viewIfLoaded)
      moves.append("didMove")
   }
}

@MainActor
@Suite("View controller macros")
struct ViewControllerIntegrationTests {
#if !os(tvOS)
   @Test("The view starts with the system background and setup can override it")
   func defaultBackground() {
      #expect(BindingView().backgroundColor == UIColor.systemBackground)
      let view = PairView(headerView: UIView(), otherView: UIView())
      #expect(view.backgroundAtSetup == UIColor.systemBackground)
      #expect(view.backgroundColor == UIColor.orange)
   }
#endif

   @Test("The private outlet and action follow the lazily loaded root view")
   func action() throws {
      let controller = BindingViewController()
      #expect(!controller.isViewLoaded)
      let root: BindingView = controller.bindingView
      #expect(root === controller.view)
      let button = try #require(root.subviews.first as? UIButton)
      button.sendActions(for: .touchUpInside)
      #expect(!button.isSelected)
      button.sendActions(for: .touchDown)
      #expect(button.isSelected)

      controller.view = nil
      let next = try #require(controller.bindingView.subviews.first as? UIButton)
      #expect(next !== button)
      next.sendActions(for: .touchDown)
      #expect(next.isSelected)
      #expect(button.isSelected)
   }

   @Test("Both private buttons trigger each action once before and after reload without outlets")
   func actionsWithoutOutlet() throws {
      let controller = ActionViewController()
      var expected: [UIControl.Event] = []

      func checkActions(in view: ActionView) throws {
         let buttons = view.subviews.compactMap { $0 as? UIButton }
         try #require(buttons.count == 2)
         for button in buttons {
            for event in [UIControl.Event.touchDown, .touchUpInside] {
               button.sendActions(for: event)
               expected.append(event)
               #expect(controller.events == expected)
            }
         }
      }

      let root = controller.actionView
      try checkActions(in: root)
      controller.view = nil
      let next = controller.actionView
      #expect(next !== root)
      try checkActions(in: next)
   }

   @Test("Retaining the view does not retain the action target")
   func weakTarget() {
      weak var owner: BindingViewController?
      let root = autoreleasepool {
         let controller = BindingViewController()
         owner = controller
         return controller.bindingView
      }
      withExtendedLifetime(root) {
         #expect(owner == nil)
      }
   }

   @Test("The root view can register its controller as a target alongside a named child")
   func manualTarget() throws {
      let controller = TargetViewController()
      let root = controller.targetView
      let button = try #require(root.subviews.first as? UIButton)
      let selector = #selector(TargetViewController.tap)
      let actions = button.actions(forTarget: controller, forControlEvent: .touchUpInside)
      #expect(actions == [NSStringFromSelector(selector)])
      #expect(root.subviews.last === controller.children.first?.viewIfLoaded)
      controller.perform(selector)
      #expect(button.isSelected)
   }

   @Test("Child controllers with and without a leading underscore pass their views by name across reloads")
   func childContainment() {
      let controller = PairViewController()
      let root = controller.pairView
      let children = [controller._headerViewController, controller.otherViewController]
      #expect(controller.children == children)
      #expect(root.subviews == children.compactMap { $0.viewIfLoaded })

      controller.view = nil
      let next = controller.pairView
      #expect(next !== root)
      #expect(controller.children == children)
      #expect(next.subviews == children.compactMap { $0.viewIfLoaded })
      for child in children {
         #expect(child.parent === controller)
         #expect(child.moves == ["willMove", "loadView", "didMove"])
      }
   }
}

#endif
