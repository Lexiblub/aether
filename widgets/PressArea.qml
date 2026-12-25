import QtQuick

/** A MouseArea where a finger that stays for a moment counts as the right button. */
MouseArea {
    id: root

    signal used(int button, real x, real y)     // clicked, or held with a finger

    property bool finger: false
    onPressed: event => finger = event.source !== Qt.MouseEventNotSynthesized
    onPressAndHold: event => {
        if (finger && acceptedButtons & Qt.RightButton)
            used(Qt.RightButton, event.x, event.y);
        else
            event.accepted = false;     // it still counts as a click when it is let go
    }
    onClicked: event => used(event.button, event.x, event.y)
}
