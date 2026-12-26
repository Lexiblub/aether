import QtQuick
import qs.config
import qs.services

BarButton {
    shown: Recorder.active
    icon: "stop_circle"
    fill: 1
    color: Theme.error
    text: Recorder.time
    hint: "Recording your screen. Click to stop"
    onClicked: Recorder.stop()
}
