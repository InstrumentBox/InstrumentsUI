//
//  ReusableViewIntegrationTests.swift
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

@Reusable
final class DownloadCell: UITableViewCell {
   @Content let _titleLabel = UILabel()
   @Content let _coverImageView = UIImageView()
   @Content let _loadingIndicator = UIActivityIndicatorView(style: .medium)
   @Content let _progressView = UIProgressView()
   let _badgeLabel = UILabel()

   private func setup() {
      _badgeLabel.text = "Download"
      contentView.addSubview(_titleLabel)
      contentView.addSubview(_coverImageView)
      contentView.addSubview(_loadingIndicator)
      contentView.addSubview(_progressView)
      contentView.addSubview(_badgeLabel)
   }
}

@Reusable
final class ConditionalCell: UICollectionViewCell {
#if !canImport(UIKit)
   @Content let _unsupported = UIView()
#elseif DEBUG
   @Content let _titleLabel = UILabel()
#else
   @Content let _progressView = UIProgressView()
#endif
}

@Reusable
final class CaptionCell: UICollectionViewCell {
   @Content let _titleLabel = UILabel()

   private func setup() {
      contentView.addSubview(_titleLabel)
   }

   func configure(with content: any Content) {
      _titleLabel.text = content.title?.uppercased()
   }
}

@Reusable
final class TitleCell: UICollectionViewCell {
   struct Content {
      let title: String
   }

   @Content let _titleLabel = UILabel()
}

@Reusable
final class CountCell: UITableViewCell {
   struct Content {
      let count: Int
   }

   func configure(with content: Content) {
      accessibilityValue = String(content.count)
   }
}

@Reusable
final class TableHeader: UITableViewHeaderFooterView {
   @Content let _titleLabel = UILabel()

   private func setup() {
      contentView.addSubview(_titleLabel)
   }
}

@Reusable
final class CollectionHeader: UICollectionReusableView {
   @Content let _titleLabel = UILabel()

   private func setup() {
      addSubview(_titleLabel)
   }
}

private struct Heading: TableHeader.Content, CollectionHeader.Content {
   let title: String?
}

@Reusable
private class BaseCollectionCell: UICollectionViewCell {}

private enum Albums {
   final class Cell: BaseCollectionCell {}
}

private enum Artists {
   final class Cell: BaseCollectionCell {}
}

@MainActor
private final class LibraryDataSource: NSObject, UICollectionViewDataSource {
   func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
      2
   }

   func collectionView(
      _ collectionView: UICollectionView,
      cellForItemAt indexPath: IndexPath
   ) -> UICollectionViewCell {
      if indexPath.item == 0 {
         return collectionView.dequeueReusableCell(Albums.Cell.self, for: indexPath)
      }
      return collectionView.dequeueReusableCell(Artists.Cell.self, for: indexPath)
   }
}

@MainActor
private final class HeaderDataSource: NSObject, UICollectionViewDataSource {
   var header: CollectionHeader?

   func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
      1
   }

   func collectionView(
      _ collectionView: UICollectionView,
      cellForItemAt indexPath: IndexPath
   ) -> UICollectionViewCell {
      collectionView.dequeueReusableCell(CaptionCell.self, for: indexPath)
   }

   func collectionView(
      _ collectionView: UICollectionView,
      viewForSupplementaryElementOfKind kind: String,
      at indexPath: IndexPath
   ) -> UICollectionReusableView {
      let view = collectionView.dequeueReusableSupplementaryView(
         CollectionHeader.self, ofKind: kind, for: indexPath
      )
      header = view
      return view
   }
}

private struct Download: DownloadCell.Content, CaptionCell.Content {
   let title: String?
   let cover: UIImage?
   let loading: Bool
   let progress: Float
}

@MainActor
@Suite("Reusable view macros")
struct ReusableViewIntegrationTests {
   @Test("Subclasses with the same short name inherit distinct reuse identifiers")
   func inheritedIdentifiers() throws {
      try #require(Albums.Cell.reuseIdentifier != Artists.Cell.reuseIdentifier)
      let frame = CGRect(x: 0, y: 0, width: 320, height: 200)
      let collection = UICollectionView(frame: frame, collectionViewLayout: UICollectionViewFlowLayout())
      let dataSource = LibraryDataSource()
      collection.registerReusableCells(Albums.Cell.self, Artists.Cell.self)
      collection.dataSource = dataSource
      withExtendedLifetime(dataSource) {
         collection.reloadData()
         collection.layoutIfNeeded()
         #expect(collection.cellForItem(at: IndexPath(item: 0, section: 0)) is Albums.Cell)
         #expect(collection.cellForItem(at: IndexPath(item: 1, section: 0)) is Artists.Cell)
      }
   }

   @Test("A dequeued table cell updates and clears only controls marked with @Content")
   func tableCell() throws {
      let table = UITableView()
      table.registerReusableCell(DownloadCell.self)
      let cell = table.dequeueReusableCell(DownloadCell.self, for: IndexPath(row: 0, section: 0))
      #expect(cell.reuseIdentifier == DownloadCell.reuseIdentifier)
      #expect(cell._titleLabel.superview === cell.contentView)

      let cover = try #require(UIImage(systemName: "star"))
      cell.configure(with: Download(title: "Album", cover: cover, loading: true, progress: 0.75))
      #expect(cell._titleLabel.text == "Album")
      #expect(cell._coverImageView.image === cover)
      #expect(cell._loadingIndicator.isAnimating)
      #expect(cell._progressView.progress == 0.75)

      cell.configure(with: Download(title: nil, cover: nil, loading: false, progress: 0))
      #expect(cell._titleLabel.text == nil)
      #expect(cell._coverImageView.image == nil)
      #expect(!cell._loadingIndicator.isAnimating)
      #expect(cell._progressView.progress == 0)
      #expect(cell._badgeLabel.text == "Download")
   }

   @Test("Conditional content generates only the active requirements and assignments")
   func conditionalContent() {
      let cell = ConditionalCell(frame: .zero)
#if DEBUG
      struct Model: ConditionalCell.Content { let title: String? }
      cell.configure(with: Model(title: "Album"))
      #expect(cell._titleLabel.text == "Album")
#else
      struct Model: ConditionalCell.Content { let progress: Float }
      cell.configure(with: Model(progress: 0.75))
      #expect(cell._progressView.progress == 0.75)
#endif
   }

   @Test("A collection cell can customize how it displays @Content values")
   func collectionCell() {
      let frame = CGRect(x: 0, y: 0, width: 100, height: 50)
      let cell = CaptionCell(frame: frame)
      #expect(cell.frame == frame)
      #expect(cell._titleLabel.superview === cell.contentView)

      cell.configure(with: Download(title: "Album", cover: nil, loading: false, progress: 0))
      #expect(cell._titleLabel.text == "ALBUM")
   }

   @Test("@Content generates configure for a cell with a nested Content struct")
   func nestedContent() {
      let cell = TitleCell(frame: .zero)
      cell.configure(with: TitleCell.Content(title: "Album"))
      #expect(cell._titleLabel.text == "Album")
   }

   @Test("A cell without @Content keeps its own content type and configuration")
   func customContent() {
      let cell = CountCell(style: .default, reuseIdentifier: CountCell.reuseIdentifier)
      cell.configure(with: CountCell.Content(count: 42))
      #expect(cell.accessibilityValue == "42")
   }

   @Test("A dequeued table header displays its @Content title inside the content view")
   func tableHeader() {
      let table = UITableView()
      table.registerReusableHeaderFooter(TableHeader.self)
      let header = table.dequeueReusableHeaderFooter(TableHeader.self)
      #expect(header.reuseIdentifier == TableHeader.reuseIdentifier)
      #expect(header._titleLabel.superview === header.contentView)
      header.configure(with: Heading(title: "Albums"))
      #expect(header._titleLabel.text == "Albums")
   }

   @Test("A collection view requests a section header with @Content during layout")
   func collectionHeader() throws {
      let layout = UICollectionViewFlowLayout()
      layout.headerReferenceSize = CGSize(width: 320, height: 40)
      let frame = CGRect(x: 0, y: 0, width: 320, height: 200)
      let collection = UICollectionView(frame: frame, collectionViewLayout: layout)
      let dataSource = HeaderDataSource()
      collection.registerReusableCell(CaptionCell.self)
      collection.registerReusableSupplementaryView(
         CollectionHeader.self, ofKind: UICollectionView.elementKindSectionHeader
      )
      collection.dataSource = dataSource
      collection.reloadData()
      collection.layoutIfNeeded()

      let header = try #require(dataSource.header)
      #expect(header.reuseIdentifier == CollectionHeader.reuseIdentifier)
      #expect(header._titleLabel.superview === header)
      header.configure(with: Heading(title: "Albums"))
      #expect(header._titleLabel.text == "Albums")
   }
}

#endif
