//
//  ReusableMacro.swift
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

/// Adds ``ReusableView`` conformance to cells, table headers and footers, and collection supplementary views.
/// A generated initializer calls `setup()` after superclass initialization, if declared.
/// Properties marked with `@Content` define a nested `Content` protocol and a `configure(with:)` method.
/// Declare `configure` in the class body to customize how the view displays its content.
@attached(member, names: named(Content), named(configure), named(init))
@attached(extension, conformances: ReusableView, names: named(reuseIdentifier))
public macro Reusable() = #externalMacro(module: "InstrumentsUIMacros", type: "ReusableMacro")

/// Marks a label, image view, activity indicator or progress view as part of the reusable view's content.
/// For example, `@Content private let _titleLabel = UILabel()` adds `var title: String? { get }`.
@attached(peer)
public macro Content() = #externalMacro(module: "InstrumentsUIMacros", type: "ContentMacro")

#endif
