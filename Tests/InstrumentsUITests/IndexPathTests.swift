//
//  IndexPathTests.swift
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
import Testing
import UIKit

@MainActor
private final class ListDataSource: NSObject, UITableViewDataSource, UICollectionViewDataSource {
   func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
      2
   }

   func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
      tableView.dequeueReusableCell(withIdentifier: "Cell", for: indexPath)
   }

   func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
      2
   }

   func collectionView(
      _ collectionView: UICollectionView,
      cellForItemAt indexPath: IndexPath
   ) -> UICollectionViewCell {
      collectionView.dequeueReusableCell(withReuseIdentifier: "Cell", for: indexPath)
   }
}

@MainActor
@Suite("Index path lookup")
struct IndexPathTests {
   private let dataSource = ListDataSource()
   private let frame = CGRect(x: 0, y: 0, width: 320, height: 200)
   private let badge = UIView(frame: CGRect(x: 24, y: -8, width: 44, height: 44))

   private func makeTable() -> UITableView {
      let table = UITableView(frame: frame)
      table.rowHeight = 60
      table.register(UITableViewCell.self, forCellReuseIdentifier: "Cell")
      table.dataSource = dataSource
      table.reloadData()
      table.layoutIfNeeded()
      return table
   }

   @Test("A badge overlapping the preceding row belongs to its containing table cell")
   func table() throws {
      let table = makeTable()
      let path = IndexPath(row: 1, section: 0)
      let cell = try #require(table.cellForRow(at: path))
      cell.contentView.addSubview(badge)
      #expect(table.indexPathForRow(with: badge) == path)
      #expect(table.indexPathForRow(with: cell) == path)
      #expect(makeTable().indexPathForRow(with: badge) == nil)

      table.addSubview(badge)
      badge.center = CGPoint(x: 40, y: 40)
      #expect(table.indexPathForRow(with: badge) == nil)
   }

   @Test("Each nested table finds its own containing cell")
   func nestedTables() throws {
      let outer = makeTable()
      let inner = makeTable()
      let outerPath = IndexPath(row: 1, section: 0)
      let innerPath = IndexPath(row: 0, section: 0)
      let outerCell = try #require(outer.cellForRow(at: outerPath))
      let innerCell = try #require(inner.cellForRow(at: innerPath))
      outerCell.contentView.addSubview(inner)
      innerCell.contentView.addSubview(badge)
      #expect(inner.indexPathForRow(with: badge) == innerPath)
      #expect(outer.indexPathForRow(with: badge) == outerPath)
   }

   @Test("A badge overlapping the preceding item belongs to its containing collection cell")
   func collection() throws {
      let layout = UICollectionViewFlowLayout()
      layout.itemSize = CGSize(width: frame.width, height: 60)
      layout.minimumLineSpacing = 0
      let collection = UICollectionView(frame: frame, collectionViewLayout: layout)
      collection.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "Cell")
      collection.dataSource = dataSource
      collection.reloadData()
      collection.layoutIfNeeded()

      let path = IndexPath(item: 1, section: 0)
      let cell = try #require(collection.cellForItem(at: path))
      cell.contentView.addSubview(badge)
      #expect(collection.indexPathForItem(with: badge) == path)
      #expect(collection.indexPathForItem(with: cell) == path)

      collection.addSubview(badge)
      badge.center = CGPoint(x: 40, y: 40)
      #expect(collection.indexPathForItem(with: badge) == nil)
   }
}

#endif
