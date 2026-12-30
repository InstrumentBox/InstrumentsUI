//
//  ScreenMacroTestViews.swift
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
import UIKit

@View
final class BindingView: UIView {
   private let _button = UIButton()

   private func setup() {
      addSubview(_button)
   }
}

@View
final class ActionView: UIView {
   private let _button = UIButton()
   private let _view = UIControl()

   private func setup() {
      addSubview(_button)
      addSubview(_view)
   }
}

@View
final class ExactNameView: UIView {
   private let _button = UIButton()
   private let button = UIButton()

   private func setup() {
      addSubview(_button)
      addSubview(button)
   }
}

@View
final class PairView: UIView {
   private(set) var backgroundAtSetup: UIColor?

   private func setup(headerView top: UIView, otherView bottom: UIView) {
      backgroundAtSetup = backgroundColor
      backgroundColor = .orange
      addSubview(top)
      addSubview(bottom)
   }
}

@View
final class TargetView: UIView {
   private let _button = UIButton()

   private func setup(controller: TargetViewController, footer: UIView) {
      _button.addTarget(controller, action: #selector(TargetViewController.tap), for: .touchUpInside)
      addSubview(_button)
      addSubview(footer)
   }
}

#endif
