//
//  UITableView+Dequeuing.swift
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
   // MARK: - Cell

   /// Returns a reusable table-view cell object for the specified class and adds it to the table.
   ///
   /// - Parameters:
   ///   - reusableCell: A cell class to be reused. It must conform to ``ReusableView`` protocol.
   ///   - indexPath: The index path specifying the location of the cell. Always specify the index
   ///                path provided to you by your data source object. This method uses the index
   ///                path to perform additional configuration based on the cell’s position in the
   ///                table view.
   /// - Returns: A cell of the registered type.
   public func dequeueReusableCell<Cell: UITableViewCell & ReusableView>(
      _ reusableCell: Cell.Type,
      for indexPath: IndexPath
   ) -> Cell {
      let reuseIdentifier = reusableCell.reuseIdentifier
      let anyCell = dequeueReusableCell(
         withIdentifier: reuseIdentifier,
         for: indexPath
      )
      guard let cell = anyCell as? Cell else {
         let expected = "expected \(Cell.self)"
         let received = "received \(type(of: anyCell))"
         assertionFailure("Couldn't dequeue cell: \(expected) but \(received)")
         return Cell(style: .default, reuseIdentifier: reuseIdentifier)
      }

      return cell
   }

   // MARK: - HeaderFooter
   
   /// Returns a reusable header or footer view of specified class after locating it by its
   /// identifier.
   ///
   /// - Parameters:
   ///   - reusableHeaderFooter: A header or footer class to be reused.
   ///                           It must conform to ``ReusableView`` protocol.
   /// - Returns: A header or footer view of the registered type.
   public func dequeueReusableHeaderFooter<
      HeaderFooter: UITableViewHeaderFooterView & ReusableView
   >(
      _ reusableHeaderFooter: HeaderFooter.Type
   ) -> HeaderFooter {
      let reuseIdentifier = reusableHeaderFooter.reuseIdentifier
      let anyHeaderFooter = dequeueReusableHeaderFooterView(
         withIdentifier: reuseIdentifier
      )
      guard let headerFooter = anyHeaderFooter as? HeaderFooter else {
         let expected = "expected \(HeaderFooter.self)"
         let received = "received \(type(of: anyHeaderFooter))"
         assertionFailure("Couldn't dequeue header footer: \(expected) but \(received)")
         return HeaderFooter(reuseIdentifier: reuseIdentifier)
      }

      return headerFooter
   }
}

#endif
