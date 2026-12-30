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
import SwiftIfConfig
import SwiftSyntaxMacrosTestSupport
import Testing

@Suite("View and controller macro expansion")
struct ViewControllerMacroTests {
   @Test("RootView generates a named initializer and restricts access to the controller file")
   func view() {
      assertMacroExpansion(
         """
         @RootView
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

            static let __read__button = InstrumentsUI.__ViewReader(\\__Controller.listView._button)

            static let __read_button = __read__button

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
         macros: ["RootView": RootViewMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("A reusable view infers private reader types without a paired controller")
   func reusableView() {
      assertMacroExpansion(
         """
         @View
         final class Header: UIView {
            private let _view = UIControl()
         }
         """,
         expandedSource: """
         final class Header: UIView {
            private let _view = UIControl()

            static let __read__view = InstrumentsUI.__ViewReader(\\Header._view)

            static let __read_view = __read__view
         }
         """,
         macros: ["View": ViewMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Reader aliases follow the client's active declarations", arguments: [true, false])
   func conditionalReaders(debug: Bool) {
      let declarations = """
         private let _button = UIButton()
      #if os(iOS) && DEBUG
         private let button = UIButton()
      #elseif os(iOS)
         private let label = UILabel()
      #else
         private let other = UIControl()
      #endif
      """
      let readers = debug
         ? #"static let __read_button = InstrumentsUI.__ViewReader(\Header.button)"#
         : """
         static let __read_label = InstrumentsUI.__ViewReader(\\Header.label)

            static let __read_button = __read__button
         """
      assertMacroExpansion(
         """
         @View
         final class Header: UIView {
         \(declarations)
         }
         """,
         expandedSource: """
         final class Header: UIView {
         \(declarations)

            static let __read__button = InstrumentsUI.__ViewReader(\\Header._button)

            \(readers)
         }
         """,
         macros: ["View": ViewMacro.self],
         indentationWidth: .spaces(3),
         buildConfiguration: StaticBuildConfiguration(
            customConditions: debug ? ["DEBUG"] : [],
            targetOSs: ["iOS"],
            languageVersion: .init(6),
            compilerVersion: .init(6, 4)
         )
      )
   }

   @Test("Nested outlets pass the result of the root reader to the subview reader")
   func nestedOutlet() {
      assertMacroExpansion(
         #"""
         @ViewController
         final class ListViewController: UIViewController {
            @Outlet(\.header.button) var button: UIButton
         }
         """#,
         expandedSource: """
         @ViewController
         final class ListViewController: UIViewController {
            var button: UIButton {
               get {
                  let __macro_local_6__viewfMu_ = ListView.__read_header(self, Self.__OutletAccess.__shared)
                  return Swift.type(of: __macro_local_6__viewfMu_.__value).__read_button(__macro_local_6__viewfMu_).__value
               }
            }
         }
         """,
         macros: ["Outlet": OutletMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Repeated attributes share one async action and keep each event")
   func controller() {
      assertMacroExpansion(
         #"""
         @ViewController(passController: true)
         final class ListViewController: UIViewController {
            @Outlet private var `switch`: UISwitch
            @Action(\.`switch`, \._retry, \.`switch`)
            @Action(\._retry, for: .touchDown)
            private func refresh() async {}
            @Action func cancel() {}
         }
         """#,
         expandedSource: #"""
         final class ListViewController: UIViewController {
            private var `switch`: UISwitch {
               get {
                  return ListView.__read_switch(self, Self.__OutletAccess.__shared).__value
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
                  Task(priority: .userInitiated) { [weak self] in
                     await self?.refresh()
                  }
               }
               let __macro_local_9__controlfMu_: UIControl = ListView.__read_switch(self, Self.__OutletAccess.__shared).__value
               __macro_local_9__controlfMu_.addAction(__macro_local_8__actionfMu_, for: .touchUpInside)
               let __macro_local_9__controlfMu0_: UIControl = ListView.__read__retry(self, Self.__OutletAccess.__shared).__value
               __macro_local_9__controlfMu0_.addAction(__macro_local_8__actionfMu_, for: .touchUpInside)
               __macro_local_9__controlfMu0_.addAction(__macro_local_8__actionfMu_, for: .touchDown)
            }
         }

         extension ListViewController: InstrumentsUI.__ViewController {
         }
         """#,
         macros: [
            "ViewController": ViewControllerMacro.self,
            "Outlet": OutletMacro.self,
            "Action": ActionMacro.self
         ],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Action paths reject subscripts")
   func subscriptActionPath() {
      assertMacroExpansion(
         #"""
         @ViewController
         final class ListViewController: UIViewController {
            @Action(\._button, \.toolbar.buttons[0], for: .touchDown) func refresh() {}
         }
         """#,
         expandedSource: """
         @ViewController
         final class ListViewController: UIViewController {
            func refresh() {}
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: #"Use property paths for @Action, for example \.header.button"#,
               line: 3, column: 4
            )
         ],
         macros: ["Action": ActionMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Outlet paths must start at the implicit root")
   func explicitRootOutlet() {
      assertMacroExpansion(
         #"""
         @ViewController
         final class ListViewController: UIViewController {
            @Outlet(\ListView.header.titleLabel) var label: UILabel
         }
         """#,
         expandedSource: """
         @ViewController
         final class ListViewController: UIViewController {
            var label: UILabel
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: #"Use a property path for @Outlet, for example \.header.titleLabel"#,
               line: 3, column: 4
            )
         ],
         macros: ["Outlet": OutletMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("Explicit initializers are preserved")
   func customInitializer() {
      assertMacroExpansion(
         """
         @RootView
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
         macros: ["RootView": RootViewMacro.self],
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
         @ViewController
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

         extension ListViewController: InstrumentsUI.__ViewController {
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: "Duplicate view initializer label '\(second)' from @Child \(second)",
               line: 1, column: 1
            )
         ],
         macros: ["ViewController": ViewControllerMacro.self, "Child": ChildMacro.self],
         indentationWidth: .spaces(3)
      )
   }
}

#endif
