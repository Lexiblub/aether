import Quickshell.Io

/**
 * A text file of yours. Use now() before every change: it may not have been read yet, or
 * another program may have changed it. That way nothing in it gets lost.
 */
FileView {
    id: root

    property int problem: FileViewError.Success

    blockLoading: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onLoaded: problem = FileViewError.Success
    onLoadFailed: error => problem = error

    /** What stands in it right now: "" if there is no file. null if it can't be read, then don't write either. */
    function now(): var {
        if (`${path}` === "")
            return null;
        reload();
        waitForJob();
        return problem === FileViewError.Success ? text() : problem === FileViewError.FileNotFound ? "" : null;
    }
}
