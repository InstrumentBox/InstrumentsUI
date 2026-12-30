//
//  SketchShadowViewTests.swift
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
@Suite("Sketch shadow view")
struct SketchShadowViewTests {
   @Test("The layer reflects initial shadow properties and subsequent changes")
   func shadow() {
      let view = SketchShadowView(frame: CGRect(x: 0, y: 0, width: 100, height: 60))
      #expect(view.layer.shadowOffset == .zero)
      #expect(view.layer.shadowRadius == 0)
      #expect(view.layer.shadowOpacity == 0)
      #expect(view.layer.shadowColor == UIColor.black.cgColor)

      view.shadowOpacity = 0.5
      view.shadowOffset = CGSize(width: 3, height: 4)
      view.shadowBlur = 12
      view.shadowSpread = 2
      #expect(view.layer.shadowOpacity == 0.5)
      #expect(view.layer.shadowOffset == view.shadowOffset)
      #expect(view.layer.shadowRadius == 6)
      #expect(view.layer.shadowPath?.boundingBox == view.bounds.insetBy(dx: -2, dy: -2))
   }

   @Test("The shadow color follows the view's appearance unless it is cleared")
   func dynamicColor() {
      let view = SketchShadowView()
      view.shadowColor = UIColor { $0.userInterfaceStyle == .dark ? .white : .black }
      view.traitOverrides.userInterfaceStyle = .light
      view.updateTraitsIfNeeded()
      #expect(view.layer.shadowColor == UIColor.black.cgColor)
      view.traitOverrides.userInterfaceStyle = .dark
      view.updateTraitsIfNeeded()
      #expect(view.layer.shadowColor == UIColor.white.cgColor)
      view.shadowColor = nil
      #expect(view.layer.shadowColor == nil)
   }
}

#endif
