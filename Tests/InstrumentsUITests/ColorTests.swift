//
//  ColorTests.swift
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

import InstrumentsUI
import Testing

#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

@Suite("Color components")
struct ColorTests {
   @Test("Byte components leave the system initializer unambiguous")
   func bytes() {
      let red = IUColor(red: 1, green: 0, blue: 0, alpha: 1)
      #expect(IUColor(red8: 255, green8: 0, blue8: 0) == red)
      #expect(IUColor(rgba: 0xFF0000FF) == red)
   }

   @Test("RGB strings use hexadecimal digits and preserve the supplied alpha")
   func rgb() {
      #expect(IUColor(rgb: "#123456") == IUColor(red8: 0x12, green8: 0x34, blue8: 0x56))
      #expect(IUColor(rgb: "ff00Ab", alpha: 0.5) == IUColor(rgb: 0xFF00AB, alpha: 0.5))
      #expect(IUColor(rgb: "#invalid", alpha: 0.5) == IUColor(rgb: 0, alpha: 0.5))
   }

   @Test("RGBA keeps the high red byte and the low alpha byte")
   func rgba() {
      let color = IUColor(red8: 0xFE, green8: 0x34, blue8: 0xA6, alpha: 128.0 / 255.0)
      #expect(IUColor(rgba: 0xFE34A680) == color)
      #expect(IUColor(rgba: "#fe34A680") == color)
      #expect(IUColor(rgba: "00000000") == IUColor(rgb: 0, alpha: 0))
      #expect(IUColor(rgba: "#123456") == IUColor(rgb: 0))
   }
}
