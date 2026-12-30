//
//  UITableView+Registration.swift
//
//  Copyright © 2022 Aleksei Zaikin.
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

public import UIKit

@MainActor
extension UITableView {
   // MARK: - Cell

   /// Registers a cell class to use in creating new table cells. Cell must conform to
   /// ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCell: The class of a cell that you want to use in the
   ///                   table (must be a UITableViewCell subclass).
   public func registerReusableCell<Cell: UITableViewCell & ReusableView>(
      _ reusableCell: Cell.Type
   ) {
      register(reusableCell, forCellReuseIdentifier: reusableCell.reuseIdentifier)
   }

   /// Registers multiple cell classes to use in creating new table cells. Cells must conform to
   /// ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCells: The table view cell classes to register.
   public func registerReusableCells<each Cell: UITableViewCell & ReusableView>(
      _ reusableCells: repeat (each Cell).Type
   ) {
      repeat registerReusableCell(each reusableCells)
   }

   // MARK: - HeaderFooter

   /// Registers a class to use in creating new table header or footer views. Class must conform
   /// to ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableHeaderFooter: The class of the header or footer view that you want to register.
   ///                           You must specify either UITableViewHeaderFooterView or a subclass
   ///                           of it.
   public func registerReusableHeaderFooter<
      HeaderFooter: UITableViewHeaderFooterView & ReusableView
   >(
      _ reusableHeaderFooter: HeaderFooter.Type
   ) {
      register(
         reusableHeaderFooter,
         forHeaderFooterViewReuseIdentifier: reusableHeaderFooter.reuseIdentifier
      )
   }

   /// Registers multiple classes to use in creating new table header or footer views. Classes must
   /// conform to ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableHeaderFooters: Class of the header or footer views that you want to register.
   ///                            You must specify either UITableViewHeaderFooterView or a subclass
   ///                            of it.
   public func registerReusableHeadersFooters<
      each HeaderFooter: UITableViewHeaderFooterView & ReusableView
   >(
      _ reusableHeaderFooters: repeat (each HeaderFooter).Type
   ) {
      repeat registerReusableHeaderFooter(each reusableHeaderFooters)
   }
}

#endif
