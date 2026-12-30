# InstrumentsUI

UIKit utilities and Swift macros for programmatic views. The package requires Swift 6.4 and uses SwiftSyntax 604.

## Pair a view with a controller

Use matching names such as `FeedView` and `FeedViewController` in the same module. The classes can live in separate files.

```swift
import InstrumentsUI
import UIKit

@View
final class FeedView: UIView {
   private let _reload = UIButton(type: .system)

   private func setup(contentView: UIView) {
      _reload.setTitle("Reload", for: .normal)
      let stack = UIStackView(arrangedSubviews: [contentView, _reload])
      stack.axis = .vertical
      addSubview(stack)
      prepareForConstraints(stack)
      activateConstraints {
         stack.edgesAnchor.constraints(equalTo: safeAreaLayoutGuide.edgesAnchor)
      }
   }
}

@Controller
final class FeedViewController: UIViewController {
   @Child private let contentViewController = UITableViewController()
   @Outlet private var _reload: UIButton

   @Action(\Self._reload)
   private func reload() {
      contentViewController.tableView.reloadData()
   }
}
```

`@Controller` generates a typed `feedView` getter and a `loadView()` override. It calls `addChild(contentViewController)`, creates `FeedView(contentView: contentViewController.view)` and calls `contentViewController.didMove(toParent: self)`. The view controls the layout. Reloading the root view reuses existing children.

- `@Child` marks an instance `let`. Arguments follow declaration order. Each label drops one leading underscore and shortens a trailing `ViewController` to `View`. For example, `_header` becomes `header:` and `_contentViewController` becomes `contentView:`. Use `@Controller(passController: true)` to pass `controller: self` first.
- `@View` derives the initializer from one synchronous `setup` method and disables `init(coder:)` with a diagnostic suggesting the generated initializer. A parameterless `setup()` runs from `init(frame:)`. If the view declares an initializer, it handles its own setup.
- `@Outlet` reads a matching private stored property from the current root. The view generates a reader for each private instance property without an accessor block. Its type must be visible in the module. The reader requires a key available in the controller's file. Helper names begin with `__`.
- `@Action(\Self._reload)` binds a parameterless, nonthrowing method to `.touchUpInside`. Use `for:` for other events. An async handler runs in a `Task`. For manual `addTarget` registration, use `@Action` without arguments on a synchronous method to expose the selector.

With `passController: true`, use the controller as a target in `setup(controller:)`. Reading `controller.view`, its typed getter or an outlet during setup can trigger recursive loading because the root view is still being initialized.

Declare bindings directly in the class body. A macro sees that declaration only, so it cannot collect bindings from extensions.

## Configure reusable views

`@Reusable` adds `ReusableView` conformance and uses the class name as the reuse identifier. Use it on cells, table headers and footers, and collection supplementary views.

```swift
import InstrumentsUI
import UIKit

@Reusable
final class TrackCell: UITableViewCell {
   @Bind private let _titleLabel = UILabel()
   @Bind private let _subtitleLabel = UILabel()

   private func setup() {
      let stack = UIStackView(arrangedSubviews: [_titleLabel, _subtitleLabel])
      stack.axis = .vertical
      contentView.addSubview(stack)
      prepareForConstraints(stack)
      activateConstraints {
         stack.edgesAnchor.constraints(equalTo: contentView.layoutMarginsGuide.edgesAnchor)
      }
   }
}

struct TrackRow: TrackCell.Content {
   let title: String?
   let subtitle: String?
}
```

Declare a parameterless `setup()` to run it once after superclass initialization. The macro chooses the initializer from the direct superclass.

| Superclass | Generated initializer |
| --- | --- |
| `UITableViewCell` | `init(style:reuseIdentifier:)` |
| `UITableViewHeaderFooterView` | `init(reuseIdentifier:)` |
| `UICollectionViewCell`, `UICollectionViewListCell`, `UICollectionReusableView`, `UIView` | `init(frame:)` |

For a custom base class, write your own initializer and call `setup()` there. An explicit initializer takes precedence over generation.

Only `@Bind` properties contribute to the generated `@MainActor` protocol `Content`. The macro reads the UIKit type from a type annotation or a direct constructor call. Register and dequeue the cell as usual, then call `cell.configure(with: row)`.

| Bound property | Content requirement | Update |
| --- | --- | --- |
| `_titleLabel` of type `UILabel` | `title: String?` | Sets `text` |
| `_coverImageView` of type `UIImageView` | `cover: UIImage?` | Sets `image` |
| `_loadingIndicator` of type `UIActivityIndicatorView` | `loading: Bool` | Starts or stops animating |
| `_progressView` of type `UIProgressView` | `progress: Float` | Sets `progress` |

To keep the generated protocol and control the updates yourself, declare an instance method named `configure` directly inside the cell. For example, add this method to `TrackCell`.

```swift
func configure(with content: any Content) {
   _titleLabel.text = content.title
   _subtitleLabel.text = content.subtitle
   _subtitleLabel.isHidden = content.subtitle == nil
}
```

Without `@Bind`, the view keeps its reuse and initialization behavior. You can supply your own `Content` and `configure`, including a protocol with methods for requesting artwork at a specific size.

## Tests

Run `swift test` for macro expansions and diagnostics. Run the `InstrumentsUI` scheme on an iOS simulator for UIKit integration tests.
