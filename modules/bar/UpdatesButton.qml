import QtQuick
import qs.config
import qs.services

BarButton {
    shown: Updates.count > 0
    icon: Updates.news.length ? "newspaper" : "deployed_code_update"
    color: Updates.news.length ? Theme.error : Theme.overSurfaceVariant
    text: `${Updates.count}`
    hint: `${Updates.count} updates`
    onClicked: Visibilities.toggle("updates", "")
    onRightClicked: Updates.install()
}
