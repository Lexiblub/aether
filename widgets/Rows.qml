import Quickshell

/**
 * The model of a list that changes while you look at it: one row for each thing in `of`.
 *
 * The rows stay, and only what they show changes. With the plain number of things as the model, the whole list
 * would be built anew whenever it gets longer or shorter, and jump back to its start.
 */
ScriptModel {
    property var of: []

    values: of.map((thing, i) => i)
}
