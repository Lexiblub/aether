import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.mail
    readonly property var accounts: main?.accounts ?? []

    spacing: Appearance.padding.normal

    OptionList {
        label: "Mailboxes"
        items: Plugins.option("mail", "accounts", [])
        fields: [{ key: "user", placeholder: "me@example.org", part: 0.55 }, { key: "server", placeholder: "Server, if it does not find it", part: 0.45 }]
        onEdited: list => Plugins.setOption("mail", "accounts", list)
    }
    Repeater {
        model: page.accounts.length
        ColumnLayout {
            id: one
            required property int index
            readonly property var account: page.accounts[index] ?? ({ user: "", server: "" })
            readonly property string problem: page.main?.boxes[account.user]?.problem ?? ""

            Layout.fillWidth: true
            spacing: Appearance.padding.small
            OptionSecret {
                label: `Password of ${one.account.user}`
                name: `mail:${one.account.user}`
                onChanged: page.main.look(true)
            }
            Note {
                text: one.problem ? `${one.account.server}: ${one.problem}` : page.main?.boxes[one.account.user] ? `It works. ${page.main.boxes[one.account.user].unread} unread` : `Asks ${one.account.server}`
            }
        }
    }
    Note {
        text: "Gmail, iCloud and Yahoo want a password that is only for this: look for \"app passwords\" in the settings of your account there. GMX and Web.de have to allow IMAP first. Outlook and Hotmail no longer let programs like this one in."
    }
    OptionChoice {
        label: "Look for new ones"
        options: ["2", "5", "15", "0"]
        names: ({ 2: "Every 2 minutes", 5: "Every 5", 15: "Every 15", 0: "When I ask" })
        current: `${Plugins.option("mail", "every", 5)}`
        onSelected: v => Plugins.setOption("mail", "every", parseInt(v))
    }
    OptionToggle {
        label: "Tell me about new ones"
        checked: Plugins.option("mail", "tell", true)
        onToggled: v => Plugins.setOption("mail", "tell", v)
    }
    OptionText {
        label: "A click opens"
        value: Plugins.option("mail", "opens", "")
        placeholder: "Your mail program. Or a command, or an address such as https://mail.google.com"
        onEdited: v => Plugins.setOption("mail", "opens", v.trim())
    }
}
