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
import SwiftSyntaxMacrosTestSupport
import Testing

@Suite("Reusable view macro expansion")
struct ReusableMacroTests {
   @Test("An open view without @Content or setup only gains its reuse identifier")
   func identifierOnly() {
      assertMacroExpansion(
         """
         @Reusable
         open class HeaderView: UICollectionReusableView {}
         """,
         expandedSource: """
         open class HeaderView: UICollectionReusableView {}

         extension HeaderView: ReusableView {
            public static var reuseIdentifier: String {
               String(reflecting: self)
            }
         }
         """,
         macros: ["Reusable": ReusableMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("A table header without @Content still runs setup from its designated initializer")
   func tableHeader() {
      assertMacroExpansion(
         """
         @Reusable
         final class Header: UITableViewHeaderFooterView {
            private func setup() {}
         }
         """,
         expandedSource: """
         final class Header: UITableViewHeaderFooterView {
            private func setup() {}

            override init(reuseIdentifier: String?) {
               super.init(reuseIdentifier: reuseIdentifier)
               self.setup()
            }

            @available(*, unavailable, message: "Use Header.init(reuseIdentifier:) instead.")
            required init?(coder: NSCoder) {
               nil
            }
         }

         extension Header: ReusableView {
            static var reuseIdentifier: String {
               String(reflecting: self)
            }
         }
         """,
         macros: ["Reusable": ReusableMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("A public cell exposes the protocol and configuration derived from @Content")
   func automaticConfiguration() {
      assertMacroExpansion(
         """
         @Reusable
         public final class SongCell: UITableViewCell {
            @Content private let _titleLabel = UILabel()
            @Content private let _coverImageView: UIImageView = .init()
            private let badge = UILabel()
            private func setup() {}
         }
         """,
         expandedSource: """
         public final class SongCell: UITableViewCell {
            private let _titleLabel = UILabel()
            private let _coverImageView: UIImageView = .init()
            private let badge = UILabel()
            private func setup() {}

            public override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
               super.init(style: style, reuseIdentifier: reuseIdentifier)
               self.setup()
            }

            @available(*, unavailable, message: "Use SongCell.init(style:reuseIdentifier:) instead.")
            public required init?(coder: NSCoder) {
               nil
            }

            @MainActor public protocol Content {
               var title: String? {
                  get
               }
               var cover: UIImage? {
                  get
               }
            }

            public func configure(with content: any Content) {
               self._titleLabel.text = content.title
               self._coverImageView.image = content.cover
            }
         }

         extension SongCell: ReusableView {
            public static var reuseIdentifier: String {
               String(reflecting: self)
            }
         }
         """,
         macros: ["Reusable": ReusableMacro.self, "Content": ContentMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("A manual configure method uses the protocol derived from @Content")
   func manualConfiguration() {
      assertMacroExpansion(
         """
         @Reusable
         final class StatusCell: UICollectionViewCell {
            @Content let _loadingIndicator = UIActivityIndicatorView()
            @Content let _progressView = UIProgressView()
            func configure(with model: any Content) {
               _progressView.progress = model.loading ? model.progress : 0
            }
         }
         """,
         expandedSource: """
         final class StatusCell: UICollectionViewCell {
            let _loadingIndicator = UIActivityIndicatorView()
            let _progressView = UIProgressView()
            func configure(with model: any Content) {
               _progressView.progress = model.loading ? model.progress : 0
            }

            @MainActor protocol Content {
               var loading: Bool {
                  get
               }
               var progress: Float {
                  get
               }
            }
         }

         extension StatusCell: ReusableView {
            static var reuseIdentifier: String {
               String(reflecting: self)
            }
         }
         """,
         macros: ["Reusable": ReusableMacro.self, "Content": ContentMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("@Content names must be unique after removing view suffixes")
   func duplicateName() {
      assertMacroExpansion(
         """
         @Reusable
         class PhotoCell: UITableViewCell {
            @Content let _coverLabel = UILabel()
            @Content let coverImageView = UIImageView()
         }
         """,
         expandedSource: """
         class PhotoCell: UITableViewCell {
            let _coverLabel = UILabel()
            let coverImageView = UIImageView()
         }

         extension PhotoCell: ReusableView {
            static var reuseIdentifier: String {
               String(reflecting: self)
            }
         }
         """,
         diagnostics: [
            DiagnosticSpec(message: "Duplicate @Content property 'cover'", line: 4, column: 4)
         ],
         macros: ["Reusable": ReusableMacro.self, "Content": ContentMacro.self],
         indentationWidth: .spaces(3)
      )
   }

   @Test("@Content requires an enclosing @Reusable class")
   func misplacedContent() {
      assertMacroExpansion(
         """
         class HeaderView: UIView {
            @Content let titleLabel = UILabel()
         }
         """,
         expandedSource: """
         class HeaderView: UIView {
            let titleLabel = UILabel()
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: "Declare @Content on a stored property directly in a @Reusable class",
               line: 2, column: 4
            )
         ],
         macros: ["Content": ContentMacro.self],
         indentationWidth: .spaces(3)
      )
   }
}

#endif
