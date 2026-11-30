import QtQuick

Item {
    id: root
    required property var api
    property var saved
    signal store(var data)
    Flickable {
        id: view
        anchors.fill: parent
        contentHeight: edit.implicitHeight
        clip: true
        TextEdit {
            id: edit
            width: view.width
            height: Math.max(implicitHeight, view.height)
            wrapMode: TextEdit.Wrap
            color: root.api.text
            selectionColor: root.api.primary
            font.pixelSize: 14
            Component.onCompleted: text = root.saved && root.saved.text ? root.saved.text : ""
            onTextChanged: if (activeFocus) later.restart()
            Text { visible: edit.text === "" && !edit.activeFocus; text: "Click and write…"; color: root.api.textDim; font: edit.font }
        }
    }
    Timer { id: later; interval: 600; onTriggered: root.store({ text: edit.text }) }
}
