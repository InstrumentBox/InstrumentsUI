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

#if canImport(UIKit)

public import UIKit

@MainActor
extension UITableView {
   // MARK: - Cell - Class
   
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

   /// /// Registers multiple cell classes to use in creating new table cells. Cells must conform to
   /// ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCells: Classes of a cells that you want to use in the
   ///                    table (must be a UITableViewCell subclasses).
   public func registerReusableCells<each Cell: UITableViewCell & ReusableView>(
      _ reusableCells: repeat (each Cell).Type
   ) {
      repeat registerReusableCell(each reusableCells)
   }

   // MARK: - Cell - Nib

   /// Registers a nib object that contains a cell with the table view under a specified identifier.
   /// Cell must conform to ``NibReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCell: The class of a cell contained in a nib that you want to use in the
   ///                   table (must be a UITableViewCell subclass).
   public func registerReusableCell<Cell: UITableViewCell & NibReusableView>(
      _ reusableCell: Cell.Type
   ) {
      let nib = UINib(nibName: reusableCell.nibName, bundle: reusableCell.nibBundle)
      register(nib, forCellReuseIdentifier: reusableCell.reuseIdentifier)
   }

   /// Registers multiple nib objects that contain cells with the table view under a specified
   /// identifiers. Cells must conform to ``NibReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCells: Classes of cells contained in a nibs that you want to use in the
   ///                    table (must be a UITableViewCell subclasses).
   public func registerReusableCells<each Cell: UITableViewCell & NibReusableView>(
      _ reusableCells: repeat (each Cell).Type
   ) {
      repeat registerReusableCell(each reusableCells)
   }

   // MARK: - HeaderFooter - Class
   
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

   // MARK: - HeaderFooter - Nib
   
   /// Registers a nib object that contains a header or footer with the table view under a specified
   /// identifier. Class must conform to ``NibReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableHeaderFooter: Class of the header or footer view that you want to register.
   ///                           You must specify either UITableViewHeaderFooterView or a subclass
   ///                           of it.
   public func registerReusableHeaderFooter<
      HeaderFooter: UITableViewHeaderFooterView & NibReusableView
   >(
      _ reusableHeaderFooter: HeaderFooter.Type
   ) {
      let nib = UINib(nibName: reusableHeaderFooter.nibName, bundle: reusableHeaderFooter.nibBundle)
      register(
         nib,
         forHeaderFooterViewReuseIdentifier: reusableHeaderFooter.reuseIdentifier
      )
   }

   /// Registers multiple nib objects that contain headers or footers with the table view under
   /// specified identifiers. Classes must conform to ``NibReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableHeaderFooters: Classes of the header or footer views that you want to register.
   ///                            You must specify either UITableViewHeaderFooterView or a
   ///                            subclasses of it.
   public func registerReusableHeadersFooters<
      each HeaderFooter: UITableViewHeaderFooterView & NibReusableView
   >(
      _ reusableHeaderFooters: repeat (each HeaderFooter).Type
   ) {
      repeat registerReusableHeaderFooter(each reusableHeaderFooters)
   }
}

#endif
