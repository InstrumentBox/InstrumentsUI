//
//  ViewControllerMacroTests.swift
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

#if canImport(InstrumentsUIMacros)

import InstrumentsUIMacros
import SwiftSyntaxMacrosTestSupport
import Testing

@Suite("View and controller macro expansion")
struct ViewControllerMacroTests {
   @Test("View generates a named initializer and restricts access to the controller file")
   func view() {
      assertMacroExpansion(
         """
         @View
         final class ListView: UIView {
            private let _button = UIButton()
            private func setup(header top: UIView, content: UIView) {}
         }
         """,
         expandedSource: """
         final class ListView: UIView {
            private let _button = UIButton()
            private func setup(header top: UIView, content: UIView) {}

            typealias __Controller = ListViewController

            static let __read_button = { (__view: ListView, _: __Controller.__OutletAccess) in
               __view._button
            }

            static let __readbutton = __read_button

            init(header top: UIView, content: UIView) {
               super.init(frame: .zero)

               #if !os(tvOS)
               self.backgroundColor = .systemBackground
               #endif
               self.setup(header: top, content: content)
            }

            @available(*, unavailable, message: "Use ListView.init(header:content:) instead.")
            required init?(coder: NSCoder) {
               nil
            }
         }
         """,
         macros: ["View": ViewMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("An async action can bind an escaped outlet name and another control alongside a manual selector")
   func controller() {
      assertMacroExpansion(
         #"""
         @Controller(passController: true)
         final class ListViewController: UIViewController {
            @Outlet private var `switch`: UISwitch
            @Action(\.`switch`, \._retry, \.`switch`) private func refresh() async {}
            @Action func cancel() {}
         }
         """#,
         expandedSource: #"""
         final class ListViewController: UIViewController {
            private var `switch`: UISwitch {
               get {
                  ListView.__readswitch(self.listView, Self.__OutletAccess.__shared)
               }
            }
            private func refresh() async {}
            @objc func cancel() {}

            final class __OutletAccess: Sendable {
               fileprivate static let __shared = __OutletAccess()
               private init() {
               }
            }

            var listView: ListView {
               view as! ListView
            }

            override func loadView() {
               view = ListView(controller: self)
               let __macro_local_8__actionfMu_ = UIAction { [weak self] _ in
                  Task { [weak self] in
                     await self?.refresh()
                  }
               }
               let __controlswitch: UIControl = ListView.__readswitch(self.listView, Self.__OutletAccess.__shared)
               __controlswitch.addAction(__macro_local_8__actionfMu_, for: .touchUpInside)
               let __control_retry: UIControl = ListView.__read_retry(self.listView, Self.__OutletAccess.__shared)
               __control_retry.addAction(__macro_local_8__actionfMu_, for: .touchUpInside)
            }
         }
         """#,
         macros: [
            "Controller": ControllerMacro.self,
            "Outlet": OutletMacro.self,
            "Action": ActionMacro.self
         ],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Every action path must refer directly to a property on the root view")
   func nestedActionPath() {
      assertMacroExpansion(
         #"""
         @Controller
         final class ListViewController: UIViewController {
            @Action(\._button, \._toolbar._retry, for: .touchDown) func refresh() {}
         }
         """#,
         expandedSource: """
         @Controller
         final class ListViewController: UIViewController {
            func refresh() {}
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: #"Each @Action path must name a control directly, for example \.button"#,
               line: 3, column: 4
            )
         ],
         macros: ["Action": ActionMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Explicit initializers are preserved")
   func customInitializer() {
      assertMacroExpansion(
         """
         @View
         final class FeedView: UIView {
            init(content: UIView) {}
            private func setup() {}
         }
         """,
         expandedSource: """
         final class FeedView: UIView {
            init(content: UIView) {}
            private func setup() {}

            typealias __Controller = FeedViewController
         }
         """,
         macros: ["View": ViewMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Two child names cannot map to the same initializer label", arguments: [
      ("_header", "header"),
      ("otherViewController", "otherView"),
      ("_otherViewController", "otherView")
   ])
   func duplicateLabels(first: String, second: String) {
      assertMacroExpansion(
         """
         @Controller
         class ListViewController: UIViewController {
            @Child let \(first) = UIViewController()
            @Child let \(second) = UIViewController()
         }
         """,
         expandedSource: """
         class ListViewController: UIViewController {
            let \(first) = UIViewController()
            let \(second) = UIViewController()
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: "Duplicate view initializer label '\(second)' from @Child \(second)",
               line: 1, column: 1
            )
         ],
         macros: ["Controller": ControllerMacro.self, "Child": ChildMacro.self],
         indentationWidth: .spaces(3)
      )
   }
}

#endif
