//
//  GradientViewTests.swift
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
@Suite("Gradient view")
struct GradientViewTests {
   @Test("Gradient endpoints update independently and clearing either color removes the gradient")
   func gradient() throws {
      let view = GradientView()
      let layer = try #require(view.layer as? CAGradientLayer)
      view.startPoint = CGPoint(x: 0, y: 0.5)
      view.endPoint = CGPoint(x: 1, y: 0.5)
      #expect(layer.startPoint == view.startPoint)
      #expect(layer.endPoint == view.endPoint)

      view.fromColor = .red
      #expect(layer.colors == nil)
      view.toColor = .blue
      #expect(layer.colors as? [CGColor] == [UIColor.red.cgColor, UIColor.blue.cgColor])
      view.fromColor = nil
      #expect(layer.colors == nil)
      view.fromColor = .green
      #expect(layer.colors as? [CGColor] == [UIColor.green.cgColor, UIColor.blue.cgColor])
      view.toColor = nil
      #expect(layer.colors == nil)
   }

   @Test("The gradient resolves dynamic colors again when the view changes appearance")
   func dynamicColors() throws {
      let view = GradientView()
      let layer = try #require(view.layer as? CAGradientLayer)
      view.fromColor = UIColor { $0.userInterfaceStyle == .dark ? .white : .black }
      view.toColor = UIColor { $0.userInterfaceStyle == .dark ? .blue : .red }

      view.traitOverrides.userInterfaceStyle = .light
      view.updateTraitsIfNeeded()
      #expect(layer.colors as? [CGColor] == [UIColor.black.cgColor, UIColor.red.cgColor])
      view.traitOverrides.userInterfaceStyle = .dark
      view.updateTraitsIfNeeded()
      #expect(layer.colors as? [CGColor] == [UIColor.white.cgColor, UIColor.blue.cgColor])
   }
}

#endif
