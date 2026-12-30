//
//  ReusableMacroTests.swift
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
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import Testing

@MainActor
let testMacros: [String: any Macro.Type] = [
   "ReusableClass": ReusableMacro.self,
   "ReusableNib": ReusableMacro.self
]

@MainActor
@Suite("Reusable macro")
struct ReusableMacroTests {
   @Test("Is expanded successfully for reusing class")
   func reuseClass() async throws {
      assertMacroExpansion(
         """
         @ReusableClass
         class SomeView: UIView { }
         """,
         expandedSource: """
         class SomeView: UIView { }

         extension SomeView: ReusableView {
            static var reuseIdentifier: String {
               "\\(SomeView.self)"
            }
         }
         """,
         macros: testMacros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Is expanded successfully for reusing nib")
   func reuseNib() async throws {
      assertMacroExpansion(
         """
         @ReusableNib
         final class SomeView: UIView { }
         """,
         expandedSource: """
         final class SomeView: UIView { }

         extension SomeView: NibReusableView {
            static var reuseIdentifier: String {
               "\\(SomeView.self)"
            }
            static var nibName: String {
               "\\(SomeView.self)"
            }
            static var nibBundle: Bundle {
               Bundle(for: SomeView.self)
            }
         }
         """,
         macros: testMacros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Is expanded for public type")
   func publicType() async throws {
      assertMacroExpansion(
         """
         @ReusableClass
         public final class SomeView: UIView { }
         """,
         expandedSource: """
         public final class SomeView: UIView { }

         extension SomeView: ReusableView {
            public static var reuseIdentifier: String {
               "\\(SomeView.self)"
            }
         }
         """,
         macros: testMacros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Is expanded for open type")
   func openType() async throws {
      assertMacroExpansion(
         """
         @ReusableNib
         open class SomeView: UIView { }
         """,
         expandedSource: """
         open class SomeView: UIView { }

         extension SomeView: NibReusableView {
            public static var reuseIdentifier: String {
               "\\(SomeView.self)"
            }
            public static var nibName: String {
               "\\(SomeView.self)"
            }
            public static var nibBundle: Bundle {
               Bundle(for: SomeView.self)
            }
         }
         """,
         macros: testMacros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Returns error if two macros applied at the same time")
   func both() async throws {
      assertMacroExpansion(
         """
         @ReusableNib
         @ReusableClass
         final class SomeView: UIView { }
         """,
         expandedSource: """
         final class SomeView: UIView { }
         """,
         diagnostics: [
            DiagnosticSpec(message: "@ReusableNib can't be applied at the same time with @ReusableClass", line: 1, column: 1),
            DiagnosticSpec(message: "@ReusableClass can't be applied at the same time with @ReusableNib", line: 2, column: 1)
         ],
         macros: testMacros
      )
   }
}

#endif
