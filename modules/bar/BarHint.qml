import Quickshell
import qs.config
import qs.widgets

/** A hint for something in the bar: next to it, on the side where the screen is. */
Hint {
    side: ({ left: Edges.Right, right: Edges.Left, top: Edges.Bottom })[Config.bar.position] ?? Edges.Top
}
