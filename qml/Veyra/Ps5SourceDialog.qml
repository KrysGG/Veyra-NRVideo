// ps5 dialog: source/settings logic is owned by this component.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

DialogLayer {
    id: ps5Dialog
    objectName: "ps5-dialog"
    key: "ps5"
    glyph: "gamepad"
    title: qsTr("PS5 streaming")
    sub: qsTr("LAN Remote Play · credentials stored encrypted on this PC")
    dialogWidth: 680
    actions: [
        { label: veyra.ps5.active ? qsTr("Disconnect") : qsTr("Cancel") },
        { label: veyra.ps5.active ? qsTr("Apply settings and reconnect") : qsTr("Connect"), primary: true }
    ]
    onActionTriggered: label => {
        if (label === qsTr("Disconnect")) { veyra.ps5Cancel(); return }
        if (label === qsTr("Cancel")) { if (veyra.ps5.busy) veyra.ps5Cancel(); else dialogHost.close(); return }
        if (veyra.ps5Connect()) { dialogHost.close(); dialogHost.startPs5() }
    }
    Connections {
        target: dialogHost
        function onDialogChanged() { if (dialogHost.dialog === "ps5") veyra.ps5Load() }
    }
    readonly property var qualities: [{ id: "0", label: "720p · 30 fps" }, { id: "1", label: "720p · 60 fps" }, { id: "2", label: "1080p · 30 fps" }, { id: "3", label: "1080p · 60 fps" }]
    readonly property var bitrates: [5, 10, 15, 20, 30, 50, 80, 100].map((m, i) => ({ id: String(i), label: m + " Mbps" }))

    DialogSection { text: qsTr("Host") }
    DialogGroup {
        VRow {
            visible: veyra.ps5Profiles.length > 0
            label: qsTr("Saved host")
            VSelect {
                objectName: "ps5-profile"
                implicitWidth: 220
                value: { const p = veyra.ps5Profiles.find(x => x.id === veyra.ps5.profile); return p ? p.label : qsTr("Choose") }
                options: veyra.ps5Profiles
                onPicked: id => veyra.ps5SelectProfile(id)
            }
        }
        VRow {
            label: qsTr("Host address")
            hint: qsTr("PS5 Settings → Network → Connection Status; if it is not found, enter the IP by hand")
            RowLayout {
                spacing: 6
                DialogTextField { objectName: "ps5-host"; implicitWidth: 170; placeholder: "192.168.1.x"; text: veyra.ps5.host || ""; onEdited: text => veyra.ps5Set("host", text) }
                VSpinner { visible: veyra.ps5.busy === true; Layout.alignment: Qt.AlignVCenter }
                VButton { text: qsTr("Search"); ghost: true; enabled: !veyra.ps5.busy; onClicked: veyra.ps5Scan() }
                VButton { text: qsTr("Wake"); ghost: true; enabled: !veyra.ps5.busy && veyra.ps5.profile.length > 0; onClicked: veyra.ps5Wake() }
            }
        }
    }
    DialogSection { text: qsTr("Pair (first time)") }
    DialogGroup {
        VRow {
            label: "PSN Account ID"
            hint: qsTr("Click Get Account ID and copy the result here. Accepts a numeric ID or 8-byte Base64, not your PSN nickname.")
            hintBelow: true
            RowLayout {
                spacing: 6
                DialogTextField { objectName: "ps5-account-id"; implicitWidth: 240; text: veyra.ps5.account || ""; onEdited: text => veyra.ps5Set("account", text) }
                VButton { objectName: "ps5-account-lookup"; text: qsTr("Get Account ID"); ghost: true; onClicked: veyra.ps5OpenAccountChecker() }
            }
        }
        VRow {
            label: qsTr("8-digit pairing code")
            hint: qsTr("PS5 Settings → System → Remote Play → Link Device")
            RowLayout {
                spacing: 6
                DialogTextField { id: pairPin; implicitWidth: 120; placeholder: "••••••••" }
                VButton { text: qsTr("Pair and save"); enabled: !veyra.ps5.busy; onClicked: { veyra.ps5Pair(pairPin.text); pairPin.text = "" } }
            }
        }
        VRow {
            label: qsTr("Remove pairing")
            hint: qsTr("Removes only this host from this PC; you will need to pair again later")
            VButton { text: qsTr("Delete"); ghost: true; enabled: !veyra.ps5.busy && veyra.ps5.profile.length > 0; onClicked: veyra.ps5Forget() }
        }
    }

    DialogSection { text: qsTr("Streaming (applies on reconnect)") }
    DialogGroup {
        VRow {
            label: qsTr("Resolution and frame rate")
            VSelect { implicitWidth: 170; value: ps5Dialog.qualities[veyra.ps5.quality || 0].label; options: ps5Dialog.qualities; onPicked: id => veyra.ps5Set("quality", Number(id)) }
        }
        VRow {
            label: qsTr("Codec")
            hint: qsTr("HDR needs the PS5 to actually output HDR and Windows HDR to be on")
            VSeg {
                options: [{ id: "0", label: "H.264" }, { id: "1", label: "H.265" }, { id: "2", label: "H.265 HDR" }]
                current: String(veyra.ps5.codec || 0)
                onPicked: id => veyra.ps5Set("codec", Number(id))
            }
        }
        VRow {
            label: qsTr("Requested bitrate")
            hint: qsTr("Bandwidth requested from the PS5; the console does not guarantee it")
            VSelect { implicitWidth: 130; value: ps5Dialog.bitrates[veyra.ps5.bitrate || 0].label; options: ps5Dialog.bitrates; onPicked: id => veyra.ps5Set("bitrate", Number(id)) }
        }
        VRow {
            label: qsTr("Decode")
            VSeg {
                options: [{ id: "0", label: qsTr("Auto") }, { id: "1", label: qsTr("CPU software") }, { id: "2", label: qsTr("D3D12VA hardware") }]
                current: String(veyra.ps5.decode || 0)
                onPicked: id => veyra.ps5Set("decode", Number(id))
            }
        }
        VRow {
            label: qsTr("Sampling")
            hint: qsTr("Fine: restores chroma by position and scales up bicubically; not AI super resolution")
            VSeg {
                options: [{ id: "0", label: qsTr("Compatible") }, { id: "1", label: qsTr("Fine") }]
                current: String(veyra.ps5.sampling === undefined ? 1 : veyra.ps5.sampling)
                onPicked: id => veyra.ps5Set("sampling", Number(id))
            }
        }
        VRow {
            label: qsTr("View only")
            hint: qsTr("Don't forward this PC's controller input to the PS5")
            VSwitch { checked: veyra.ps5.viewOnly === true; onToggled: checked => veyra.ps5Set("viewOnly", checked) }
        }
        // The mirror of 仅观看: only the pad, the picture from a capture card.
        VRow {
            visible: veyra.ps5Control.available === true
            label: qsTr("Picture from a capture card")
            hint: veyra.ps5Control.enabled === true
                  ? qsTr("PS5 controller control is on under Capture card: with the capture card connected, Remote Play carries only the controller")
                  : qsTr("With the PS5 HDMI on a capture card, Remote Play can carry only the controller while the picture comes from the capture card (4K/HDR possible), which also suits re-streaming to a handheld")
            VButton { objectName: "ps5-open-capture"; text: qsTr("Capture card settings"); ghost: true; onClicked: dialogHost.open("capture") }
        }
        VRow {
            label: qsTr("Gyro")
            hint: veyra.ps5.controller ? (veyra.ps5.gyro ? qsTr("Controller supports gyro") : qsTr("Controller has no gyro")) : qsTr("Can be calibrated once the stream and a PC controller are connected")
            VButton { text: veyra.ps5.calibrating ? qsTr("Calibrating…") : qsTr("Calibrate"); ghost: true; onClicked: veyra.ps5Calibrate() }
        }
    }
    DialogSection { text: qsTr("Sign-in PIN") }
    DialogGroup {
        VRow {
            label: qsTr("Fill in when the PS5 asks")
            hint: qsTr("Not an 8-digit pairing code")
            RowLayout {
                spacing: 6
                DialogTextField { id: loginPin; implicitWidth: 120 }
                VButton { text: qsTr("Submit"); ghost: true; onClicked: { veyra.ps5SendLoginPin(loginPin.text); loginPin.text = "" } }
            }
        }
    }
    DialogNote { visible: (veyra.ps5.status || "").length > 0; text: (veyra.ps5.busy ? qsTr("Processing · ") : "") + (veyra.ps5.status || "") }
}
