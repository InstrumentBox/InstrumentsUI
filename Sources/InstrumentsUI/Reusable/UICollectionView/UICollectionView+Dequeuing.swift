//
//  UICollectionView+Dequeuing.swift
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

import UIKit

extension UICollectionView {
   public func dequeueReusableCell<Cell: UICollectionViewCell & ReusableView>(
      _ reusableCell: Cell.Type,
      for indexPath: IndexPath
   ) -> Cell {
      _dequeueReusableCell(with: reusableCell.reuseIdentifier, for: indexPath)
   }

   public func dequeueReusableCell<Cell: UICollectionViewCell & NibReusableView>(
      _ reusableCell: Cell.Type,
      for indexPath: IndexPath
   ) -> Cell {
      _dequeueReusableCell(with: reusableCell.reuseIdentifier, for: indexPath)
   }

   private func _dequeueReusableCell<Cell: UICollectionViewCell>(
      with reuseIdentifier: String,
      for indexPath: IndexPath
   ) -> Cell {
      let anyCell = dequeueReusableCell(withReuseIdentifier: reuseIdentifier, for: indexPath)
      guard let cell = anyCell as? Cell else {
         let expected = "expected \(Cell.self)"
         let received = "received \(type(of: anyCell))"
         assertionFailure("Couldn't dequeue cell: \(expected) but \(received)")
         return Cell(frame: .zero)
      }

      return cell
   }

   public func dequeueReusableSupplementaryView<
      SupplementaryView: UICollectionReusableView & ReusableView
   >(
      _ reusableSupplementaryView: SupplementaryView.Type,
      ofKind kind: String,
      for indexPath: IndexPath
   ) -> SupplementaryView {
      _dequeueReusableSupplementaryView(
         with: reusableSupplementaryView.reuseIdentifier,
         ofKind: kind,
         for: indexPath
      )
   }

   public func dequeueReusableSupplementaryView<
      SupplementaryView: UICollectionReusableView & NibReusableView
   >(
      _ reusableSupplementaryView: SupplementaryView.Type,
      ofKind kind: String,
      for indexPath: IndexPath
   ) -> SupplementaryView {
      _dequeueReusableSupplementaryView(
         with: reusableSupplementaryView.reuseIdentifier,
         ofKind: kind,
         for: indexPath
      )
   }

   private func _dequeueReusableSupplementaryView<SupplementaryView: UICollectionReusableView>(
      with reuseIdentifier: String,
      ofKind kind: String,
      for indexPath: IndexPath
   ) -> SupplementaryView {
      let anySupplementaryView = dequeueReusableSupplementaryView(
         ofKind: kind,
         withReuseIdentifier: reuseIdentifier,
         for: indexPath
      )
      guard let supplementaryView = anySupplementaryView as? SupplementaryView else {
         let expected = "expected \(SupplementaryView.self)"
         let received = "received \(type(of: anySupplementaryView))"
         assertionFailure("Couldn't dequeue supplementary view: \(expected) but \(received)")
         return SupplementaryView(frame: .zero)
      }

      return supplementaryView
   }
}

#endif
