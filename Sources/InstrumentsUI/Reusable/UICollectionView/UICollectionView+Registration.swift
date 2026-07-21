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

#if canImport(UIKit)

import UIKit

extension UICollectionView {
   public func registerReusableCell<Cell: UICollectionViewCell & ReusableView>(
      _ reusableCell: Cell.Type
   ) {
      register(reusableCell, forCellWithReuseIdentifier: reusableCell.reuseIdentifier)
   }

   public func registerReusableCell<Cell: UICollectionViewCell & NibReusableView>(
      _ reusableCell: Cell.Type
   ) {
      let nib = UINib(nibName: reusableCell.nibName, bundle: reusableCell.nibBundle)
      register(nib, forCellWithReuseIdentifier: reusableCell.reuseIdentifier)
   }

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

   public func registerReusableSupplementaryView<
      SupplementaryView: UICollectionReusableView & NibReusableView
   >(
      _ reusableSupplementaryView: SupplementaryView.Type,
      ofKind kind: String
   ) {
      let nib = UINib(
         nibName: reusableSupplementaryView.nibName,
         bundle: reusableSupplementaryView.nibBundle
      )
      register(
         nib,
         forSupplementaryViewOfKind: kind,
         withReuseIdentifier: reusableSupplementaryView.reuseIdentifier
      )
   }
}

#endif
