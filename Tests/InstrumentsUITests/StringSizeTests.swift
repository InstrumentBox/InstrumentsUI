//
//  StringSizeTests.swift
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

#if canImport(UIKit)

import InstrumentsUI
import Testing
import UIKit

@MainActor
@Suite("Multiline text measurement")
struct StringSizeTests {
   private let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 17)]
   private let bounds = CGSize(width: 90, height: 800)

   @Test("Explicit line breaks contribute to the measured height")
   func lineBreaks() {
      let line = "Line".size(with: attributes, boundedBy: bounds)
      let lines = "Line\nLine\nLine".size(with: attributes, boundedBy: bounds)
      #expect(abs(lines.height - 3 * line.height) < 1)
      #expect(abs(lines.width - line.width) < 0.001)
   }

   @Test("Text wraps at the supplied width")
   func wrapping() {
      let text = "A longer line of text to wrap into several lines"
      let size = text.size(with: attributes, boundedBy: bounds)
      #expect(size.width <= bounds.width)
      #expect(size.height > text.size(with: attributes).height)
   }
}

#endif
