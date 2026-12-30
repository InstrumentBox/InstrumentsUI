//
//  ConstraintsBuilderTests.swift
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
@Suite("Constraints builder")
struct ConstraintsBuilderTests {
   @Test("Empty and conditionally empty blocks are valid")
   func emptyBlocks() {
      activateConstraints {}
      let view = UIView()
      let height = view.heightAnchor.constraint(equalToConstant: 24)
      let includeHeight = false
      activateConstraints {
         if includeHeight {
            height
         }
      }
      #expect(!height.isActive)
   }

   @Test("A block accepts both individual constraints and arrays")
   func mixedBlock() {
      let view = UIView()
      let height = view.heightAnchor.constraint(equalToConstant: 24)
      let width = view.widthAnchor.constraint(equalToConstant: 40)
      activateConstraints {
         height
         [width]
      }
      #expect(height.isActive)
      #expect(width.isActive)
   }
}

#endif
