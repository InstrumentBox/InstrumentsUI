//
//  UICollectionView+Registration.swift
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
extension UICollectionView {
   // MARK: - Cell

   /// Registers a class for use in creating new collection view cells. Cell must conform to
   /// ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCell: The class of a cell that you want to use in the collection view.
   public func registerReusableCell<Cell: UICollectionViewCell & ReusableView>(
      _ reusableCell: Cell.Type
   ) {
      register(reusableCell, forCellWithReuseIdentifier: reusableCell.reuseIdentifier)
   }

   /// Registers multiple classes for use in creating new collection view cells. Cells must conform
   /// to ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableCells: Classes of cells that you want to use in the collection view.
   public func registerReusableCells<each Cell: UICollectionViewCell & ReusableView>(
      _ reusableCells: repeat (each Cell).Type
   ) {
      repeat registerReusableCell(each reusableCells)
   }

   // MARK: - SupplementaryView

   /// Registers a class for use in creating supplementary views for the collection view. Class must
   /// conform to ``ReusableView`` protocol.
   ///
   /// - Parameters:
   ///   - reusableSupplementaryView: The class to use for the supplementary view.
   ///   - kind: The kind of supplementary view to create. This value is defined by the layout
   ///           object.
   public func registerReusableSupplementaryView<
      SupplementaryView: UICollectionReusableView & ReusableView>(
      _ reusableSupplementaryView: SupplementaryView.Type,
      ofKind kind: String
   ) {
      register(
         reusableSupplementaryView,
         forSupplementaryViewOfKind: kind,
         withReuseIdentifier: reusableSupplementaryView.reuseIdentifier
      )
   }

   /// Registers multiple classes for use in creating supplementary views for the collection view.
   /// Classes must conform to ``ReusableView`` protocol.
   ///
   /// All registered classes will be used as a supplementary view of the same kind.
   ///
   /// - Parameters:
   ///   - reusableSupplementaryViews: Classes to use for the supplementary views.
   ///   - kind: The kind of supplementary views to create. This value is defined by the layout
   ///           object.
   public func registerReusableSupplementaryViews<
      each SupplementaryView: UICollectionReusableView & ReusableView>(
      _ reusableSupplementaryViews: repeat (each SupplementaryView).Type,
      ofKind kind: String
   ) {
      repeat registerReusableSupplementaryView(each reusableSupplementaryViews, ofKind: kind)
   }
}

#endif
