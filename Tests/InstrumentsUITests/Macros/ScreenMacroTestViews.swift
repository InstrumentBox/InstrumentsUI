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

@RootView
final class BindingView: UIView {
   private let _button = UIButton()

   private func setup() {
      addSubview(_button)
   }
}

@RootView
final class ActionView: UIView {
   private let _button = UIButton()
   private let _view = UIControl()

   private func setup() {
      addSubview(_button)
      addSubview(_view)
   }
}

@View
final class ConditionalBar: UIView {
#if DEBUG
   private let _debugButton = UIButton()
#else
   private let _releaseButton = UIButton()
#endif
}

@RootView
final class ConditionalView: UIView {
#if DEBUG
   private let _debugBar = ConditionalBar()

   private func setup(debugView: UIView) {
      addSubview(debugView)
      addSubview(_debugBar)
   }
#else
   private let _releaseBar = ConditionalBar()

   private func setup(releaseView: UIView) {
      addSubview(releaseView)
      addSubview(_releaseBar)
   }
#endif
}

@RootView
final class ExactNameView: UIView {
   private let _button = UIButton()
   private let button = UIButton()

   private func setup() {
      addSubview(_button)
      addSubview(button)
   }
}

@View
class NestedControlsView: UIView {
   private let _titleLabel = UILabel()
   private let _button = UIButton()
   private let button = UIButton()

   private func setup(title: String) {
      _titleLabel.text = title
      addSubview(_titleLabel)
      addSubview(_button)
      addSubview(button)
   }
}

final class DetachedControlsView: NestedControlsView {}

@RootView
final class ReuseView: UIView {
   private let _controls = DetachedControlsView(title: "Detached")
}

@View
final class NestedHeaderView: UIView {
   private let _nested = NestedControlsView(title: "Header")

   private func setup() {
      addSubview(_nested)
   }
}

@RootView
final class NestedView: UIView {
   private let _header = NestedHeaderView()
   private let _footer = NestedControlsView(title: "Footer")

   private func setup() {
      addSubview(_header)
      addSubview(_footer)
   }
}

@RootView
final class PairView: UIView {
   private(set) var backgroundAtSetup: UIColor?

   private func setup(headerView top: UIView, otherView bottom: UIView) {
      backgroundAtSetup = backgroundColor
      backgroundColor = .orange
      addSubview(top)
      addSubview(bottom)
   }
}

@RootView
final class TargetView: UIView {
   private let _button = UIButton()

   private func setup(controller: TargetViewController, footer: UIView) {
      _button.addTarget(controller, action: #selector(TargetViewController.tap), for: .touchUpInside)
      addSubview(_button)
      addSubview(footer)
   }
}

#endif
