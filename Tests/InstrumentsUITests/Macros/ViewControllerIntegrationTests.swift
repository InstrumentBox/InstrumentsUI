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

@ViewController
final class BindingViewController: UIViewController {
   @Outlet private var button: UIButton

   @Action(\.button, for: .touchDown)
   private func toggleSelection() {
      button.isSelected.toggle()
   }
}

@ViewController
final class ActionViewController: UIViewController {
   private(set) var events: [UIControl.Event] = []
   private(set) var hits = 0

   @Action(\.button)
   @Action(\._button)
#if canImport(UIKit)
   @InstrumentsUI.Action(\.button, \.view, for: .touchDown)
#else
   @Action(\.missing)
#endif
   @Action
   func recordHit() {
      hits += 1
   }

   @Action(\.button, \._button, \.view)
   private func tap() {
      events.append(.touchUpInside)
   }

   @Action(\._button, \._view, for: .touchDown)
   private func press() {
      events.append(.touchDown)
   }
}

@ViewController
final class ConditionalViewController: UIViewController {
#if DEBUG
   @Child let debugViewController = ChildProbe()
   @Outlet(\.debugBar.debugButton) var button: UIButton

#if os(watchOS)
   @Action(\.missing) private func tap() {}
#elseif canImport(UIKit)
   @Action(\.debugBar.debugButton)
   private func tap() {
      button.isSelected.toggle()
   }
#endif
#else
   @Child let releaseViewController = ChildProbe()
   @Outlet(\.releaseBar.releaseButton) var button: UIButton

   @Action(\.releaseBar.releaseButton)
   private func tap() {
      button.isSelected.toggle()
   }
#endif
}

@ViewController
final class ExactNameViewController: UIViewController {
   @Outlet var _button: UIButton
   @Outlet var button: UIButton

   @Action(\.button)
   private func selectButton() {
      button.isSelected = true
   }

   @Action(\.button, \._button, for: .touchDown)
   private func toggleSelection() {
      button.isSelected.toggle()
   }
}

@ViewController
final class NestedViewController: UIViewController {
   @Outlet(\.header.nested.titleLabel) var headerLabel: UILabel
   @Outlet(\.header.nested.button) var headerButton: UIButton
   @Outlet(\.header.nested._button) var otherButton: UIButton
   @Outlet(\.footer.button) var footerButton: UIButton
   private(set) var actionPriority: TaskPriority?

   @Action(\.header.nested.button, \._header._nested.button, \.footer.button, for: .touchDown)
   private func markHeader() {
      headerLabel.text?.append("!")
   }

   @Action(\.header.nested._button)
   private func recordPriority() async {
      actionPriority = Task.basePriority
   }
}

@ViewController
final class ReuseViewController: UIViewController {
   @Outlet var controls: DetachedControlsView
   @Outlet(\.controls.titleLabel) var label: UILabel

   @Action(\.controls.button)
   private func tap() {
      label.text = "Tapped"
   }
}

@ViewController
final class PairViewController: UIViewController {
   @Child let _headerViewController = ChildProbe()
   @Child let otherViewController = ChildProbe()
}

@ViewController(passController: true)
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

   @Test("Outlets and actions can omit a leading underscore across view reloads")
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

   @Test("Listing a control and its alias registers the action only once without outlets")
   func actionsWithoutOutlet() throws {
      let controller = ActionViewController()
      var expected: [UIControl.Event] = []

      func checkActions(in view: ActionView) throws {
         let controls = view.subviews.compactMap { $0 as? UIControl }
         try #require(controls.count == 2)
         for control in controls {
            for event in [UIControl.Event.touchDown, .touchUpInside] {
               control.sendActions(for: event)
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

   @Test("Repeated actions preserve the selector and register each control and event once")
   func repeatedActions() throws {
      let controller = ActionViewController()
      let controls = controller.actionView.subviews.compactMap { $0 as? UIControl }
      try #require(controls.count == 2)
      controls[0].sendActions(for: .touchUpInside)
      #expect(controller.hits == 1)
      controls[0].sendActions(for: .touchDown)
      #expect(controller.hits == 2)
      controls[1].sendActions(for: .touchUpInside)
      #expect(controller.hits == 2)
      controls[1].sendActions(for: .touchDown)
      #expect(controller.hits == 3)
      controller.perform(#selector(ActionViewController.recordHit))
      #expect(controller.hits == 4)
   }

   @Test("Conditional children, nested outlets and actions use the active branch")
   func conditionalBindings() throws {
      let controller = ConditionalViewController()
      let root = controller.conditionalView
      try #require(controller.children.count == 1)
      #expect(root.subviews.first === controller.children.first?.view)
      controller.button.sendActions(for: .touchUpInside)
      #expect(controller.button.isSelected)
   }

   @Test("Exact names take priority over aliases for both outlets and actions")
   func exactNames() {
      let controller = ExactNameViewController()
      let root = controller.exactNameView
      #expect(root.subviews == [controller._button, controller.button])
      controller._button.sendActions(for: .touchUpInside)
      #expect(!controller.button.isSelected)
      controller.button.sendActions(for: .touchUpInside)
      #expect(controller.button.isSelected)

      controller._button.sendActions(for: .touchDown)
      #expect(!controller.button.isSelected)
      controller.button.sendActions(for: .touchDown)
      #expect(controller.button.isSelected)
   }

   @Test("Nested paths select private controls in reused views and follow the current root")
   func nestedPaths() {
      let controller = NestedViewController()
      let label = controller.headerLabel
      #expect(label.text == "Header")
      #expect(label.superview?.subviews == [label, controller.otherButton, controller.headerButton])
      #expect(controller.footerButton.superview === controller.nestedView.subviews.last)

      controller.otherButton.sendActions(for: .touchDown)
      controller.headerButton.sendActions(for: .touchUpInside)
      #expect(label.text == "Header")
      controller.headerButton.sendActions(for: .touchDown)
      #expect(label.text == "Header!")
      controller.footerButton.sendActions(for: .touchDown)
      #expect(label.text == "Header!!")

      controller.view = nil
      #expect(controller.headerLabel !== label)
      controller.footerButton.sendActions(for: .touchDown)
      #expect(controller.headerLabel.text == "Header!")
      #expect(label.text == "Header!!")
   }

   @Test("Another controller can bind inherited controls before adding the view")
   func detachedBindings() throws {
      let controller = ReuseViewController()
      let controls = controller.controls
      #expect(controls.superview == nil)
      #expect(controller.label.text == "Detached")
      let button = try #require(controls.subviews.last as? UIButton)
      button.sendActions(for: .touchUpInside)
      controller.view.addSubview(controls)
      #expect(controller.label.text == "Tapped")
   }

   @Test("A valid key cannot read a subview after it moves to another controller")
   func foreignSubview() {
      let controller = ReuseViewController()
      let other = NestedViewController()
      let access = ReuseView.__read_controls(controller, ReuseViewController.__OutletAccess.__shared)
      let reader = NestedControlsView.__read_titleLabel
      controller.view.addSubview(access.__value)
      #expect(reader.__read(access)?.__value === controller.label)
      other.view.addSubview(access.__value)
      #expect(reader.__read(access) == nil)
   }

   @Test("An async action on a nested control starts with user-initiated priority")
   func asyncActionPriority() async throws {
      let controller = NestedViewController()
      controller.otherButton.sendActions(for: .touchUpInside)
      let deadline = ContinuousClock.now + .seconds(2)
      while controller.actionPriority == nil && ContinuousClock.now < deadline {
         try await Task.sleep(for: .milliseconds(10))
      }
      #expect(controller.actionPriority == .userInitiated)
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
