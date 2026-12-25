import QtQuick
import qs.config
import qs.services

BarButton {
    shown: Timers.next !== null || Timers.stopwatch.running
    icon: Timers.next?.kind === "alarm" ? "alarm" : Timers.next ? "timer" : "timer_arrow_up"
    color: Theme.tertiary
    text: Timers.next ? Timers.left(Timers.next, vertical) : Timers.short(Timers.stopwatchTime, vertical)
    hint: Timers.next ? `${Timers.next.label || (Timers.next.kind === "alarm" ? "Alarm" : "Timer")}, at ${Qt.formatTime(new Date(Timers.next.at), "hh:mm")}` : "Stopwatch"
    onClicked: openPanel("dashboard", "timers")
}
