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
   @Bind let _titleLabel = UILabel()
   @Bind let _coverImageView = UIImageView()
   @Bind let _loadingIndicator = UIActivityIndicatorView(style: .medium)
   @Bind let _progressView = UIProgressView()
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
final class CaptionCell: UICollectionViewCell {
   @Bind let _titleLabel = UILabel()

   private func setup() {
      contentView.addSubview(_titleLabel)
   }

   func configure(with content: any Content) {
      _titleLabel.text = content.title?.uppercased()
   }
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
   @Bind let _titleLabel = UILabel()

   private func setup() {
      contentView.addSubview(_titleLabel)
   }
}

@Reusable
final class CollectionHeader: UICollectionReusableView {
   @Bind let _titleLabel = UILabel()

   private func setup() {
      addSubview(_titleLabel)
   }
}

private struct Heading: TableHeader.Content, CollectionHeader.Content {
   let title: String?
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
   @Test("A dequeued table cell updates and clears only its bound controls")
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

   @Test("A collection cell can customize how it displays generated content")
   func collectionCell() {
      let frame = CGRect(x: 0, y: 0, width: 100, height: 50)
      let cell = CaptionCell(frame: frame)
      #expect(cell.frame == frame)
      #expect(cell._titleLabel.superview === cell.contentView)

      cell.configure(with: Download(title: "Album", cover: nil, loading: false, progress: 0))
      #expect(cell._titleLabel.text == "ALBUM")
   }

   @Test("A cell without bindings keeps its own content type and configuration")
   func customContent() {
      let cell = CountCell(style: .default, reuseIdentifier: CountCell.reuseIdentifier)
      cell.configure(with: CountCell.Content(count: 42))
      #expect(cell.accessibilityValue == "42")
   }

   @Test("A dequeued table header binds its title inside the content view")
   func tableHeader() {
      let table = UITableView()
      table.registerReusableHeaderFooter(TableHeader.self)
      let header = table.dequeueReusableHeaderFooter(TableHeader.self)
      #expect(header.reuseIdentifier == TableHeader.reuseIdentifier)
      #expect(header._titleLabel.superview === header.contentView)
      header.configure(with: Heading(title: "Albums"))
      #expect(header._titleLabel.text == "Albums")
   }

   @Test("A collection view requests a reusable section header during layout")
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
