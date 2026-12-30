# InstrumentsUI

UIKit utilities and Swift macros for programmatic views. The package requires Swift 6.4 and uses SwiftSyntax 604.

On watchOS, the package provides helpers for colors, sizes, edge insets, strings and paragraph styles. The view and controller APIs require iOS, Mac Catalyst or tvOS.

## Pair a view with a controller

Mark the screen's root view with `@RootView` and its controller with `@ViewController`. Use matching names such as `FeedView` and `FeedViewController` in the same module. The classes can live in separate files.

```swift
import InstrumentsUI
import UIKit

@RootView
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

@ViewController
final class FeedViewController: UIViewController {
   @Child private let contentViewController = UITableViewController()

   @Action(\.reload)
   private func reloadContent() {
      contentViewController.tableView.reloadData()
   }
}
```

`@ViewController` generates a typed `feedView` getter and a `loadView()` override. It calls `addChild(contentViewController)`, creates `FeedView(contentView: contentViewController.view)` and calls `contentViewController.didMove(toParent: self)`. The view controls the layout. Reloading the root view reuses existing children.

- `@Child` marks an instance `let`. Arguments follow declaration order. Each label drops one leading underscore and shortens a trailing `ViewController` to `View`. For example, `_header` becomes `header:` and `_contentViewController` becomes `contentView:`. Use `@ViewController(passController: true)` to pass `controller: self` first.
- Both `@RootView` and `@View` derive the initializer from one synchronous `setup` method and disable `init(coder:)` with a diagnostic suggesting the generated initializer. A parameterless `setup()` runs from `init(frame:)`. The generated initializer sets `backgroundColor` to `.systemBackground` before calling `setup` on platforms where the color is available. You can override it in `setup`. If the view declares an initializer, it handles its own setup.
- `@Action(\.reload)` binds a parameterless, nonthrowing method to the private control named `_reload` in `FeedView`. The default event is `.touchUpInside`. Use `@Action(\.reload, for: .touchDown)` for a different event. An async handler runs in a `Task` with `.userInitiated` priority. For manual `addTarget` registration, use `@Action` without arguments on a synchronous method to expose the selector.
- Add `@Outlet private var reload: UIButton` only if the controller needs to access the button directly.

With `passController: true`, use the controller as a target in `setup(controller:)`. Reading `controller.view`, its typed getter or an outlet during setup can trigger recursive loading because the root view is still being initialized.

When migrating an existing screen, replace `@View` on the root view with `@RootView` and `@Controller` with `@ViewController`. For older paths such as `@Action(\Self._reload)`, drop `Self` and remove the outlet if nothing else uses it.

## Bind nested views

Use `@View` for a reusable subview that has no controller of its own. Here the header and footer are separate instances of the same class. Both buttons update the header label.

```swift
import InstrumentsUI
import UIKit

@View
final class CounterBarView: UIView {
   private let _titleLabel = UILabel()
   private let _button = UIButton(type: .system)

   private func setup() {
      _button.setTitle("Add", for: .normal)
      let stack = UIStackView(arrangedSubviews: [_titleLabel, _button])
      addSubview(stack)
      prepareForConstraints(stack)
      activateConstraints {
         stack.edgesAnchor.constraints(equalTo: edgesAnchor)
      }
   }
}

@RootView
final class CounterView: UIView {
   private let _header = CounterBarView()
   private let _footer = CounterBarView()

   private func setup() {
      let stack = UIStackView(arrangedSubviews: [_header, UIView(), _footer])
      stack.axis = .vertical
      addSubview(stack)
      prepareForConstraints(stack)
      activateConstraints {
         stack.edgesAnchor.constraints(equalTo: safeAreaLayoutGuide.edgesAnchor)
      }
   }
}

@ViewController
final class CounterViewController: UIViewController {
   @Outlet(\.header.titleLabel) private var titleLabel: UILabel
   private var count = 0

   @Action(\.header.button, \.footer.button)
   private func increment() {
      count += 1
      titleLabel.text = String(count)
   }
}
```

- Paths start at the controller's `@RootView` and follow private stored properties through any number of `@View` instances. They cannot cross into a child controller's root view.
- Each component can omit one leading underscore. An exact match takes priority. If the header declares both `button` and `_button`, use `\.header.button` and `\.header._button` to select them separately.
- A single `@Action` applies the same event to every listed control. Repeat the attribute on a method to use different events, for example `@Action(\.header.button)` and `@Action(\.footer.button, for: .touchDown)`. Repeating the same control and event, even through an alias, calls the handler only once. A bare `@Action` can also expose the same synchronous method as a selector.
- The compiler checks each path and its result type. The property must match the outlet type. Each action path must end at a `UIControl`.

Declare bindings and private stored properties directly in the class body. Macros cannot collect them from extensions. The view generates readers for private stored instance properties without accessor blocks. Their types must be visible in the module.

The macros follow `#if`, `#elseif` and `#else` in the client target. Keep conditional children and their matching `setup` parameters in sync. The same rules apply to private subviews, bindings and `@Content` properties.

With `#if canImport(...)`, prefer wrapping the entire declaration. This lets Swift select each method's bindings independently. The whole declaration is required when the condition controls a class macro used by its members or whether a bare `@Action` adds an Objective-C selector.

The first reader requires the paired controller and a key available only in its file. Each nested reader takes the preceding reader's result. You can bind a subview before adding it to the hierarchy. Once it has a controller in its responder chain, reading through it requires that controller to own the binding. Moving it to another controller and reading through the old binding triggers a precondition failure. Helpers prefixed with `__` are implementation details.

## Configure reusable views

`@Reusable` adds `ReusableView` conformance to cells, table headers and footers, and collection supplementary views. It derives the reuse identifier from the fully qualified name of the concrete class, so subclasses and types in different modules get distinct identifiers.

```swift
import InstrumentsUI
import UIKit

@Reusable
final class TrackCell: UITableViewCell {
   @Content private let _titleLabel = UILabel()
   @Content private let _subtitleLabel = UILabel()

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

Mark each subview that displays a value from the model with `@Content`. For each marked property, `@Reusable` adds a requirement to the nested `@MainActor` protocol `Content`. The macro reads the UIKit type from a type annotation or a direct constructor call. Register and dequeue the cell as usual, then call `cell.configure(with: row)`.

| Marked property | Content requirement | Update |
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

Without `@Content`, the view keeps its reuse and initialization behavior. You can supply your own `Content` and `configure`, including a protocol with methods for requesting artwork at a specific size.

## Switch the root content

Install `RootController()` as the window's root and assign `contentViewController` when the first screen is ready. You can also pass the initial controller to `RootController(contentViewController:)`. Selecting content before the root loads keeps view creation lazy.

For a loaded root, `setContentViewController(_:animated:completion:)` uses a 0.25-second cross-dissolve when `animated` is `true` and no custom animator is provided. The current child controls status bar appearance, home indicator visibility, system gesture deferral and supported orientations on iOS.

To customize the animation, implement `rootController(_:animationControllerFor:from:to:)` on `RootController.Delegate`. The example below slides between two screens and uses the default cross-dissolve when adding the first screen or clearing the root. Keep a strong reference to the coordinator because `root.delegate` is weak.

```swift
import InstrumentsUI
import UIKit

@MainActor
final class SlideAnimator: NSObject, UIViewControllerAnimatedTransitioning {
   func transitionDuration(using context: (any UIViewControllerContextTransitioning)?) -> TimeInterval {
      0.3
   }

   func animateTransition(using context: any UIViewControllerContextTransitioning) {
      let container = context.containerView
      let incoming = context.view(forKey: .to)
      let outgoing = context.view(forKey: .from)
      let offset = CGAffineTransform(translationX: container.bounds.width, y: 0)
      if let incoming {
         container.addSubview(incoming)
         incoming.transform = offset
      }
      UIView.animate(withDuration: transitionDuration(using: context)) {
         incoming?.transform = .identity
         outgoing?.transform = offset.inverted()
      } completion: { _ in
         context.completeTransition(!context.transitionWasCancelled)
      }
   }
}

@MainActor
final class RootCoordinator: RootController.Delegate {
   let root: RootController

   init(root: RootController) {
      self.root = root
      root.delegate = self
   }

   func show(_ screen: UIViewController) {
      root.setContentViewController(screen, animated: true)
   }

   func rootController(
      _ rootController: RootController,
      animationControllerFor operation: RootController.Operation,
      from previous: UIViewController?,
      to current: UIViewController?
   ) -> (any UIViewControllerAnimatedTransitioning)? {
      operation == .replace ? SlideAnimator() : nil
   }
}
```

The delegate receives `.insert` when the source is `nil`, `.replace` when both children exist, and `.remove` when the destination is `nil`. Returning `nil` selects the default animation. The root supports noninteractive transitions. The animator must call `completeTransition(_:)` even when the transition is cancelled.

While the root is visible, child controllers receive `viewWillDisappear` and `viewWillAppear` before the animation starts. The matching `viewDidDisappear` and `viewDidAppear` run when the transition finishes, before the delegate receives `didShow`. Cancelling reverses the appearance callbacks so the original child receives `viewDidAppear`. The root manages these callbacks for both default and custom animations.

Use `RootController.Delegate` for `willShow` and `didShow` notifications. On cancellation, `didShow` reports the restored child. Completion runs after `didShow` and reports whether the requested content was selected. During a transition only the last pending request is kept. Superseded requests complete with `false`.

## Colors

`IUColor` is `UIColor` on UIKit platforms and `NSColor` on macOS. Use `IUColor(red8: 255, green8: 128, blue8: 0)` for byte components. The system initializer with `red:`, `green:` and `blue:` takes normalized components.

`IUColor(rgb: "#FF8000")` accepts six hexadecimal digits. `IUColor(rgba: "#FF800080")` accepts eight, with alpha last. The leading `#` is optional.

## Tests

Run `swift test` on macOS for macro expansions, diagnostics and AppKit colors. Run the `InstrumentsUI` scheme on an iOS simulator for UIKit integration tests.
