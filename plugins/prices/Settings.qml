import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    spacing: Appearance.padding.normal

    OptionList {
        items: Plugins.option("prices", "list", [])
        fields: [{ key: "symbol", placeholder: "Symbol, such as AAPL or BTC-EUR" }, { key: "name", placeholder: "Your name for it" }]
        onEdited: list => Plugins.setOption("prices", "list", list)
    }
    Note {
        text: "Symbols as on finance.yahoo.com: AAPL, SAP.DE, BTC-EUR, EURUSD=X, ^GSPC. The first one is in the bar. The prices can be 15 minutes old."
    }
}
