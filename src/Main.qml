import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 760
    height: 560
    minimumWidth: 560
    minimumHeight: 420
    visible: true
    title: "MKV Clean"
    color: theme.window

    Material.theme: theme.dark ? Material.Dark : Material.Light
    Material.primary: theme.accent
    Material.accent: theme.accent
    Material.background: theme.surface
    Material.foreground: theme.foreground
    Material.roundedScale: theme.radius

    property bool helpVisible: false
    property bool settingsVisible: false
    property bool quitConfirmVisible: false

    // A track action chip: selected options are filled, unselected ones sit
    // quietly beside them. Audio gets Keep/Remove, subtitles Extract/Remove.
    component ActionChip: Rectangle {
        id: actionChip
        property string label
        property string kind
        property bool selected: false
        property bool clickable: true
        signal clicked()

        radius: Math.min(4, theme.radius)
        implicitWidth: chipText.implicitWidth + 16
        implicitHeight: chipText.implicitHeight + 6
        color: selected
               ? (kind === "keep" ? theme.accent
                  : kind === "extract" ? theme.selection : theme.dangerSurface)
               : (chipMouse.containsMouse && clickable ? theme.border : theme.sunken)
        border.width: selected ? 0 : 1
        border.color: theme.border

        Text {
            id: chipText
            anchors.centerIn: parent
            text: actionChip.label
            font.pixelSize: 12
            font.bold: actionChip.selected
            color: actionChip.selected
                   ? (actionChip.kind === "keep" ? theme.accentForeground
                      : actionChip.kind === "extract" ? theme.foreground : theme.danger)
                   : theme.muted
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: actionChip.clickable
            cursorShape: actionChip.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: actionChip.clicked()
        }
    }

    component TrackActions: RowLayout {
        id: actions
        property var track
        signal chosen(string action)
        spacing: 4

        ActionChip {
            visible: actions.track.type === "video"
            label: qsTr("Keep")
            kind: "keep"
            selected: true
            clickable: false
        }
        ActionChip {
            visible: actions.track.type === "audio"
            label: qsTr("Keep")
            kind: "keep"
            selected: actions.track.action === "keep"
            onClicked: actions.chosen("keep")
        }
        ActionChip {
            visible: actions.track.type === "audio"
            label: qsTr("Remove")
            kind: "remove"
            selected: actions.track.action === "remove"
            onClicked: actions.chosen("remove")
        }
        ActionChip {
            visible: actions.track.type === "subtitles"
            label: qsTr("Extract")
            kind: "extract"
            selected: actions.track.action === "extract"
            onClicked: actions.chosen("extract")
        }
        ActionChip {
            visible: actions.track.type === "subtitles"
            label: qsTr("Remove")
            kind: "remove"
            selected: actions.track.action === "remove"
            onClicked: actions.chosen("remove")
        }
        ActionChip {
            visible: actions.track.type !== "video" && actions.track.type !== "audio"
                     && actions.track.type !== "subtitles"
            label: qsTr("Remove")
            kind: "remove"
            selected: true
            clickable: false
        }
    }

    // A library scan reports state "idle" (the scan has its own progress
    // properties), so include it explicitly. Without it, Q quits instantly
    // with no confirmation, Escape cannot cancel the scan, the window close
    // button exits mid-scan, and "Scan now" can start a second scan over the
    // first.
    readonly property bool busy: backend.scanning || backend.state === "inspecting"
                                  || backend.state === "extracting" || backend.state === "cropping"
                                  || backend.state === "encoding" || backend.state === "remuxing"

    // Closing the window is a quit like any other: ask first while busy.
    onClosing: function(close) {
        if (win.busy) {
            close.accepted = false
            win.quitConfirmVisible = true
        }
    }
    readonly property string viewName: {
        if (backend.scanning)
            return "working"
        if (backend.batch && win.busy)
            return "batch"
        switch (backend.state) {
        case "idle":
        case "inspecting":
            return "idle"
        case "ready":
            return "ready"
        case "review":
            return "review"
        case "extracting":
        case "cropping":
        case "encoding":
        case "remuxing":
            return "working"
        case "done":
            return "done"
        default:
            return "error"
        }
    }

    function primaryAction() {
        if (backend.state === "idle")
            backend.openFiles()
        else if (backend.state === "ready")
            backend.clean()
        else if (backend.state === "review")
            backend.startBatch()
        else if (backend.state === "done" || backend.state === "error")
            backend.reset()
    }

    Shortcut { sequence: "?"; context: Qt.ApplicationShortcut; onActivated: win.helpVisible = !win.helpVisible }
    Shortcut { sequence: "S"; context: Qt.ApplicationShortcut; onActivated: win.settingsVisible = !win.settingsVisible }
    Shortcut { sequence: "Q"; context: Qt.ApplicationShortcut; onActivated: {
        if (win.helpVisible || win.quitConfirmVisible || win.settingsVisible) return
        if (win.busy) win.quitConfirmVisible = true
        else Qt.quit()
    } }
    Shortcut { sequence: "O"; context: Qt.ApplicationShortcut; onActivated: { if (!win.busy) backend.openFiles() } }
    Shortcut { sequence: "F"; context: Qt.ApplicationShortcut; onActivated: { if (!win.busy) backend.openFolder() } }
    Shortcut { sequence: "Space"; context: Qt.ApplicationShortcut; onActivated: {
        if (!win.busy && !win.quitConfirmVisible && !win.helpVisible && !win.settingsVisible) win.primaryAction()
    } }
    Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; onActivated: {
        if (win.quitConfirmVisible) win.quitConfirmVisible = false
        else if (win.settingsVisible) win.settingsVisible = false
        else if (win.helpVisible) win.helpVisible = false
        else if (win.busy) backend.cancel()
    } }
    Shortcut { sequence: "Y"; context: Qt.ApplicationShortcut; enabled: win.quitConfirmVisible; onActivated: Qt.quit() }
    Shortcut { sequence: "N"; context: Qt.ApplicationShortcut; enabled: win.quitConfirmVisible; onActivated: win.quitConfirmVisible = false }

    // Right-to-left languages mirror the window; the Translator sets the
    // application's layout direction.
    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true

        DropArea {
            id: dropArea
            anchors.fill: parent
            keys: ["text/uri-list"]
            onDropped: drop => {
                if (!win.busy && drop.urls.length > 0) {
                    const paths = []
                    for (const url of drop.urls)
                        paths.push(url.toString())
                    backend.openPaths(paths, true)
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 28
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "MKV Clean"
                        font.pixelSize: 22
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    Label {
                        visible: text !== "" && !backend.batch && !backend.scanning
                        text: backend.sourceName
                        color: theme.muted
                        elide: Label.ElideMiddle
                        Layout.maximumWidth: 400
                    }
                    Label {
                        text: "⚙"
                        font.pixelSize: 20
                        color: gearMouse.containsMouse ? theme.accent : theme.muted
                        MouseArea {
                            id: gearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.settingsVisible = true
                        }
                    }
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: ["idle", "ready", "review", "batch", "working", "done", "error"].indexOf(win.viewName)

                    // --- Idle / inspecting: the drop target -------------------
                    Rectangle {
                        radius: theme.radius
                        color: "transparent"
                        border.width: 2
                        border.color: dropArea.containsDrag ? theme.accent : theme.border

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 14

                            BusyIndicator {
                                Layout.alignment: Qt.AlignHCenter
                                visible: backend.state === "inspecting"
                                running: visible
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: backend.state === "inspecting" ? backend.statusText : qsTr("Drop MKV files here")
                                font.pixelSize: 16
                                color: backend.state === "inspecting" ? theme.foreground : theme.muted
                            }
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 10
                                visible: backend.state === "idle"
                                Button {
                                    text: qsTr("Open files…")
                                    Material.background: theme.accent
                                    Material.foreground: theme.accentForeground
                                    Material.roundedScale: theme.radius
                                    onClicked: backend.openFiles()
                                }
                                Button {
                                    text: qsTr("Open folder…")
                                    Material.roundedScale: theme.radius
                                    onClicked: backend.openFolder()
                                }
                            }
                        }
                    }

                    // --- Ready: the track plan for one file -------------------
                    ColumnLayout {
                        spacing: 12

                        Label {
                            Layout.fillWidth: true
                            visible: backend.extractCount > 0
                            text: qsTr("%n subtitle track will be extracted first.", "", backend.extractCount)
                            color: theme.secondary
                            wrapMode: Label.Wrap
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: backend.removedCount > 0
                            text: qsTr("%n other track will be removed.", "", backend.removedCount)
                            color: theme.secondary
                            wrapMode: Label.Wrap
                        }
                        CheckBox {
                            Layout.fillWidth: true
                            visible: backend.ffmpegAvailable
                            text: qsTr("Remove black bars")
                            checked: backend.removeBars
                            onToggled: backend.setRemoveBars(checked)
                        }
                        Label {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            visible: backend.ffmpegAvailable
                            text: qsTr("Re-encodes the video with the \u201c1080p x265 Slow and Low\u201d preset. Much slower than a remux.")
                            color: theme.muted
                            font.pixelSize: 12
                            wrapMode: Label.Wrap
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: !backend.ffmpegAvailable
                            text: qsTr("ffmpeg is not installed, so black bars cannot be removed.")
                            color: theme.danger
                            wrapMode: Label.Wrap
                        }
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("The original file will be replaced — it's moved to the trash if possible.")
                            color: theme.warning
                            wrapMode: Label.Wrap
                        }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: backend.tracks

                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width
                                height: trackRow.implicitHeight + 16
                                radius: Math.min(4, theme.radius)
                                color: theme.surface

                                RowLayout {
                                    id: trackRow
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 10

                                    Label {
                                        Layout.preferredWidth: 78
                                        text: modelData.type === "video" ? qsTr("Video")
                                            : modelData.type === "audio" ? qsTr("Audio") : qsTr("Subtitles")
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: theme.muted
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: [modelData.codec, modelData.language, modelData.name].filter(part => part !== "").join(" · ")
                                        elide: Label.ElideRight
                                        color: theme.foreground
                                    }
                                    Label {
                                        visible: modelData.isDefault
                                        text: qsTr("default")
                                        font.pixelSize: 12
                                        color: theme.muted
                                    }
                                    Label {
                                        visible: modelData.isForced
                                        text: qsTr("forced")
                                        font.pixelSize: 12
                                        color: theme.muted
                                    }
                                    Label {
                                        visible: modelData.isSdh
                                        text: "sdh"
                                        font.pixelSize: 12
                                        color: theme.muted
                                    }
                                    TrackActions {
                                        track: modelData
                                        onChosen: action => backend.setTrackAction(modelData.id, action)
                                    }
                                }
                            }
                        }

                        Button {
                            Layout.alignment: Qt.AlignRight
                            text: qsTr("Extract and clean")
                            Material.background: theme.accent
                            Material.foreground: theme.accentForeground
                            Material.roundedScale: theme.radius
                            onClicked: backend.clean()
                        }
                    }

                    // --- Review: trim the list before cleaning ----------------
                    ColumnLayout {
                        spacing: 12

                        Label {
                            text: qsTr("%n file to clean", "", backend.queueCount)
                            font.pixelSize: 16
                        }
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Remove files from the list to leave them untouched.")
                            color: theme.muted
                            font.pixelSize: 12
                            wrapMode: Label.Wrap
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: backend.barsDetectedCount > 0
                            text: qsTr("%n file has black bars — tick to remove them.", "", backend.barsDetectedCount)
                            color: theme.secondary
                            font.pixelSize: 12
                            wrapMode: Label.Wrap
                        }

                        ListView {
                            id: reviewList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: backend.queue
                            property int expandedIndex: -1
                            // Removal re-notifies the queue; without this the list
                            // can snap back to the top while the user trims it.
                            property real pendingRestorePosition: -1.0

                            function requestRemove(index) {
                                if (reviewList.expandedIndex === index)
                                    reviewList.expandedIndex = -1
                                else if (reviewList.expandedIndex > index)
                                    reviewList.expandedIndex -= 1
                                reviewList.pendingRestorePosition = reviewList.contentY
                                backend.removeFromQueue(index)
                                Qt.callLater(function () {
                                    if (reviewList.pendingRestorePosition > -1) {
                                        reviewList.contentY = reviewList.pendingRestorePosition
                                        reviewList.pendingRestorePosition = -1.0
                                    }
                                })
                            }

                            function actionCount(tracks, action) {
                                let n = 0
                                if (tracks)
                                    for (let i = 0; i < tracks.length; ++i)
                                        if (tracks[i].action === action) ++n
                                return n
                            }

                            Connections {
                                target: backend
                                // Collapse on leaving review or discarding, but
                                // not while ticking bars or choosing a track
                                // action inside the open row.
                                function onStateChanged() {
                                    if (backend.state !== "review")
                                        reviewList.expandedIndex = -1
                                }
                            }

                            delegate: Rectangle {
                                id: reviewRow
                                required property var modelData
                                required property int index
                                property int queueIndex: index
                                property bool expanded: index === reviewList.expandedIndex
                                width: ListView.view.width
                                // One deterministic height: title plus, when
                                // expanded, the fixed-size details box. The
                                // delegate's clip produces the slide.
                                height: 16 + titleItem.implicitHeight +
                                        (expanded ? 8 + detailsItem.height : 0)
                                radius: Math.min(4, theme.radius)
                                color: theme.surface
                                clip: true

                                Behavior on height {
                                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                                }

                                Item {
                                    id: titleItem
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 8
                                    implicitHeight: titleRow.implicitHeight

                                    RowLayout {
                                        id: titleRow
                                        anchors.fill: parent
                                        spacing: 10

                                        Label {
                                            text: reviewList.expandedIndex === index ? "▾" : "▸"
                                            font.pixelSize: 12
                                            color: theme.muted
                                        }
                                        CheckBox {
                                            id: blackBarsCheck
                                            visible: modelData.bars
                                            checked: modelData.removeBars
                                            text: qsTr("Black bars")
                                            font.pixelSize: 12
                                            onToggled: backend.setQueueRemoveBars(index, checked)
                                            contentItem: Text {
                                                leftPadding: blackBarsCheck.indicator && !blackBarsCheck.mirrored
                                                             ? blackBarsCheck.indicator.width + blackBarsCheck.spacing : 0
                                                rightPadding: blackBarsCheck.indicator && blackBarsCheck.mirrored
                                                              ? blackBarsCheck.indicator.width + blackBarsCheck.spacing : 0
                                                text: blackBarsCheck.text
                                                font: blackBarsCheck.font
                                                color: theme.accent
                                                elide: Text.ElideRight
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            text: modelData.name
                                            elide: Label.ElideMiddle
                                            color: theme.foreground
                                        }
                                        Label {
                                            text: "✕"
                                            font.pixelSize: 13
                                            color: reviewRemoveMouse.containsMouse ? theme.danger : theme.muted
                                            MouseArea {
                                                id: reviewRemoveMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: reviewList.requestRemove(index)
                                            }
                                        }
                                    }

                                    MouseArea {
                                        // Under the row's controls: clicks anywhere
                                        // except the ✕ toggle the details.
                                        anchors.fill: parent
                                        z: -1
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: reviewList.expandedIndex =
                                            reviewList.expandedIndex === index ? -1 : index
                                    }
                                }

                                Item {
                                    id: detailsItem
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: titleItem.bottom
                                    anchors.topMargin: 8
                                    height: detailsBox.height

                                    Rectangle {
                                        id: detailsBox
                                        width: parent.width
                                        height: tracksColumn.implicitHeight + 16
                                        radius: Math.min(4, theme.radius)
                                        color: theme.sunken
                                        border.color: theme.border

                                        ColumnLayout {
                                            id: tracksColumn
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 8
                                            spacing: 6

                                            Label {
                                                Layout.fillWidth: true
                                                visible: modelData.bars
                                                text: qsTr("Cropped size: %1×%2").arg(modelData.cropWidth).arg(modelData.cropHeight)
                                                font.pixelSize: 12
                                                color: theme.warning
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                visible: !modelData.bars
                                                text: qsTr("No black bars detected")
                                                font.pixelSize: 12
                                                color: theme.dim
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                visible: reviewList.actionCount(modelData.tracks, "extract") > 0
                                                text: qsTr("%n subtitle track will be extracted first.", "",
                                                           reviewList.actionCount(modelData.tracks, "extract"))
                                                color: theme.secondary
                                                wrapMode: Label.Wrap
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                visible: reviewList.actionCount(modelData.tracks, "remove") > 0
                                                text: qsTr("%n other track will be removed.", "",
                                                           reviewList.actionCount(modelData.tracks, "remove"))
                                                color: theme.secondary
                                                wrapMode: Label.Wrap
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                text: qsTr("The original file will be replaced — it's moved to the trash if possible.")
                                                color: theme.warning
                                                wrapMode: Label.Wrap
                                            }

                                            Repeater {
                                                model: modelData.tracks

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    Layout.fillWidth: true
                                                    implicitHeight: reviewTrackRow.implicitHeight + 16
                                                    Layout.preferredHeight: implicitHeight
                                                    radius: Math.min(4, theme.radius)
                                                    color: theme.surface

                                                    RowLayout {
                                                        id: reviewTrackRow
                                                        anchors.fill: parent
                                                        anchors.margins: 8
                                                        spacing: 10

                                                        Label {
                                                            Layout.preferredWidth: 78
                                                            text: modelData.type === "video" ? qsTr("Video")
                                                                : modelData.type === "audio" ? qsTr("Audio") : qsTr("Subtitles")
                                                            font.pixelSize: 12
                                                            font.bold: true
                                                            color: theme.muted
                                                        }
                                                        Label {
                                                            Layout.fillWidth: true
                                                            text: [modelData.codec, modelData.language, modelData.name]
                                                                .filter(part => part !== "").join(" · ")
                                                            elide: Label.ElideRight
                                                            color: theme.foreground
                                                        }
                                                        Label {
                                                            visible: modelData.isDefault
                                                            text: qsTr("default")
                                                            font.pixelSize: 12
                                                            color: theme.muted
                                                        }
                                                        Label {
                                                            visible: modelData.isForced
                                                            text: qsTr("forced")
                                                            font.pixelSize: 12
                                                            color: theme.muted
                                                        }
                                                        Label {
                                                            visible: modelData.isSdh
                                                            text: "sdh"
                                                            font.pixelSize: 12
                                                            color: theme.muted
                                                        }
                                                        TrackActions {
                                                            track: modelData
                                                            onChosen: action => backend.setQueueTrackAction(reviewRow.queueIndex,
                                                                                                             modelData.id, action)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            spacing: 10
                            Button {
                                text: qsTr("Discard")
                                Material.roundedScale: theme.radius
                                onClicked: backend.reset()
                            }
                            Button {
                                visible: backend.barsDetectedCount > 0
                                text: qsTr("Select bars")
                                Material.roundedScale: theme.radius
                                onClicked: backend.setAllRemoveBars(true)
                            }
                            Button {
                                visible: backend.barsDetectedCount > 0
                                text: qsTr("Clear bars")
                                Material.roundedScale: theme.radius
                                onClicked: backend.setAllRemoveBars(false)
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                text: qsTr("Extract and clean")
                                Material.background: theme.accent
                                Material.foreground: theme.accentForeground
                                Material.roundedScale: theme.radius
                                onClicked: backend.startBatch()
                            }
                        }
                    }

                    // --- Batch: the queue chewing through files ---------------
                    ColumnLayout {
                        spacing: 12

                        Label {
                            text: qsTr("File %1 of %2").arg(backend.queueIndex + 1).arg(backend.queueCount)
                            font.pixelSize: 16
                        }
                        ProgressBar {
                            Layout.fillWidth: true
                            value: (backend.queueIndex + backend.progress / 100) / backend.queueCount
                        }

                        ListView {
                            id: batchList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: backend.queue

                            // Removing a queued row must not yank the user back
                            // to the top of the list.
                            property real pendingRestorePosition: -1.0

                            function requestRemove(index) {
                                batchList.pendingRestorePosition = batchList.contentY
                                backend.removeFromQueue(index)
                                Qt.callLater(function () {
                                    if (batchList.pendingRestorePosition > -1) {
                                        batchList.contentY = batchList.pendingRestorePosition
                                        batchList.pendingRestorePosition = -1.0
                                    }
                                })
                            }

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: ListView.view.width
                                height: queueRow.implicitHeight + 16
                                radius: Math.min(4, theme.radius)
                                color: theme.surface

                                RowLayout {
                                    id: queueRow
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 10

                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        elide: Label.ElideMiddle
                                        color: modelData.state === "pending" ? theme.dim : theme.foreground
                                    }
                                    Label {
                                        visible: modelData.bars
                                        text: modelData.cropped ? qsTr("bars removed") : qsTr("bars")
                                        font.pixelSize: 11
                                        color: modelData.cropped ? theme.accent : theme.muted
                                    }
                                    Label {
                                        visible: modelData.state === "pending"
                                        text: "✕"
                                        font.pixelSize: 13
                                        color: queueRemoveMouse.containsMouse ? theme.danger : theme.faint
                                        MouseArea {
                                            id: queueRemoveMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: batchList.requestRemove(index)
                                        }
                                    }
                                    Rectangle {
                                        radius: Math.min(4, theme.radius)
                                        implicitWidth: queueChipLabel.implicitWidth + 16
                                        implicitHeight: queueChipLabel.implicitHeight + 6
                                        color: modelData.state === "done" ? theme.accent
                                             : modelData.state === "active" ? theme.selection
                                             : modelData.state === "error" ? theme.dangerSurface : theme.sunken
                                        Label {
                                            id: queueChipLabel
                                            anchors.centerIn: parent
                                            font.pixelSize: 12
                                            font.bold: modelData.state === "done"
                                            color: modelData.state === "done" ? theme.accentForeground
                                                 : modelData.state === "active" ? theme.foreground
                                                 : modelData.state === "error" ? theme.danger : theme.dim
                                            text: modelData.state === "active" ? qsTr("Cleaning…")
                                                : modelData.state === "done" ? qsTr("Done")
                                                : modelData.state === "error" ? qsTr("Failed") : qsTr("Queued")
                                        }
                                    }
                                }
                            }
                        }

                        Button {
                            Layout.alignment: Qt.AlignHCenter
                            text: qsTr("Cancel")
                            Material.roundedScale: theme.radius
                            onClicked: backend.cancel()
                        }
                    }

                    // --- Working: one file, extraction then the remux ---------
                    Item {
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.min(560, parent.width - 60)
                            spacing: 14

                            BusyIndicator {
                                Layout.alignment: Qt.AlignHCenter
                                visible: backend.state === "extracting" || backend.state === "cropping"
                                running: visible
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: backend.statusText
                                font.pixelSize: 16
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                visible: backend.scanning
                                text: qsTr("File %1 of %2").arg(backend.scanIndex).arg(backend.scanTotal)
                                color: theme.secondary
                            }
                            Label {
                                id: scanFileLabel
                                // A fixed box, refreshed once a second: it shows
                                // the scan is alive without the text strobing.
                                Layout.fillWidth: true
                                visible: backend.scanning
                                elide: Label.ElideRight
                                horizontalAlignment: Label.AlignHCenter
                                color: theme.muted
                                property string currentName: ""
                                text: currentName
                                Timer {
                                    interval: 1000
                                    running: backend.scanning
                                    repeat: true
                                    onRunningChanged: if (running) scanFileLabel.currentName = backend.sourceName
                                    onTriggered: scanFileLabel.currentName = backend.sourceName
                                }
                            }
                            ProgressBar {
                                Layout.fillWidth: true
                                indeterminate: backend.state === "extracting" || backend.state === "cropping"
                                value: backend.progress / 100
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                visible: backend.state === "remuxing" || backend.state === "encoding"
                                text: backend.progress + "%"
                                color: theme.muted
                            }
                            Button {
                                Layout.alignment: Qt.AlignHCenter
                                text: qsTr("Cancel")
                                Material.roundedScale: theme.radius
                                onClicked: backend.cancel()
                            }
                        }
                    }

                    // --- Done: what was written -------------------------------
                    Item {
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.min(640, parent.width - 60)
                            spacing: 10

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Label.AlignHCenter
                            text: "✓"
                            font.pixelSize: 40
                            color: theme.accent
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Label.AlignHCenter
                            text: backend.scanFoundNothing ? qsTr("Everything is already clean.")
                                : backend.batchAborted ? qsTr("Stopped early.") : qsTr("Done")
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Label.AlignHCenter
                            visible: backend.batch
                            text: qsTr("%n file cleaned", "", backend.queueCleanedCount)
                            color: theme.secondary
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Label.AlignHCenter
                            visible: backend.batch && backend.queueFailedCount > 0
                            text: qsTr("%n file failed", "", backend.queueFailedCount)
                            color: theme.danger
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Label.AlignHCenter
                            visible: !backend.batch && backend.extractedFiles.length > 0
                            text: qsTr("%n subtitle file extracted", "", backend.extractedFiles.length)
                            color: theme.secondary
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Label.AlignHCenter
                            visible: !backend.batch && backend.cropped
                            text: qsTr("Black bars removed.")
                            color: theme.secondary
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            visible: !backend.batch && backend.outputPath !== ""
                            text: qsTr("Saved as:") + " " + backend.outputPath
                            color: theme.muted
                            elide: Label.ElideMiddle
                            horizontalAlignment: Label.AlignHCenter
                        }
                        Repeater {
                            model: backend.batch ? backend.queue : []
                            delegate: Label {
                                required property var modelData
                                Layout.fillWidth: true
                                visible: modelData.state === "error"
                                height: visible ? implicitHeight : 0
                                text: modelData.name + " — " + modelData.error
                                color: theme.muted
                                font.pixelSize: 12
                            }
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 10
                            Button {
                                visible: !backend.batch
                                text: qsTr("Open folder")
                                Material.roundedScale: theme.radius
                                onClicked: backend.openOutputFolder()
                            }
                            Button {
                                text: backend.batch ? qsTr("Clean more files") : qsTr("Clean another file")
                                Material.background: theme.accent
                                Material.foreground: theme.accentForeground
                                Material.roundedScale: theme.radius
                                onClicked: backend.reset()
                            }
                        }
                        }
                    }

                    // --- Error: say what's wrong ------------------------------
                    Item {
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.min(560, parent.width - 60)
                            spacing: 14

                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: "⚠"
                            font.pixelSize: 36
                            color: theme.danger
                        }
                        Label {
                            Layout.fillWidth: true
                            text: backend.errorText
                            wrapMode: Label.Wrap
                            horizontalAlignment: Label.AlignHCenter
                        }
                        Button {
                            Layout.alignment: Qt.AlignHCenter
                            text: qsTr("Open files…")
                            Material.background: theme.accent
                            Material.foreground: theme.accentForeground
                            Material.roundedScale: theme.radius
                            onClicked: backend.openFiles()
                        }
                        }
                    }
                }
            }
        }

        // --- Overlays -------------------------------------------------------

        Rectangle {
            anchors.fill: parent
            visible: win.settingsVisible
            color: "#cc000000"
            onVisibleChanged: { if (visible) backend.refreshServiceStatus() }

            MouseArea {
                anchors.fill: parent
                onClicked: win.settingsVisible = false
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(600, parent.width - 60)
                height: Math.min(settingsColumn.implicitHeight + 40, parent.height - 60)
                radius: theme.radius
                color: theme.surface
                border.color: theme.border

                MouseArea { anchors.fill: parent } // keep clicks off the dimmer

                ColumnLayout {
                    id: settingsColumn
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: qsTr("Settings")
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        Label {
                            text: "✕"
                            font.pixelSize: 14
                            color: settingsCloseMouse.containsMouse ? theme.accent : theme.muted
                            MouseArea {
                                id: settingsCloseMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.settingsVisible = false
                            }
                        }
                    }

                    // Only the title row stays put; everything below scrolls, so
                    // the watch-service toggle stays reachable no matter how many
                    // folders are listed or how short the window is.
                    ScrollView {
                        id: settingsScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        Layout.preferredHeight: settingsContent.implicitHeight
                        clip: true
                        background: Rectangle { color: "transparent" }

                        ColumnLayout {
                            id: settingsContent
                            // Leave a gutter on the right: the scroll bar is
                            // an overlay, and without this it covers the row
                            // remove buttons and the combo box arrows.
                            width: settingsScroll.availableWidth - 20
                            spacing: 12

                            Label {
                                text: qsTr("Watched folders")
                                font.bold: true
                            }
                            Label {
                                Layout.fillWidth: true
                                text: qsTr("The watch service cleans new files that appear in these folders.")
                                color: theme.muted
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(contentHeight, 140)
                                clip: true
                                spacing: 4
                                model: settings.watchFolders
                                delegate: RowLayout {
                                    required property var modelData
                                    width: ListView.view.width
                                    spacing: 8
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData
                                        elide: Label.ElideMiddle
                                        color: theme.foreground
                                    }
                                    Label {
                                        text: "✕"
                                        font.pixelSize: 12
                                        color: removeMouse.containsMouse ? theme.danger : theme.muted
                                        MouseArea {
                                            id: removeMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: settings.removeWatchFolder(modelData)
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                spacing: 10
                                Button {
                                    text: "+ " + qsTr("Add folder")
                                    Material.background: theme.accent
                                    Material.foreground: theme.accentForeground
                                    Material.roundedScale: theme.radius
                                    onClicked: backend.pickWatchFolder()
                                }
                                Button {
                                    text: qsTr("Scan now")
                                    Material.roundedScale: theme.radius
                                    enabled: !win.busy && settings.watchFolders.length > 0
                                    onClicked: {
                                        win.settingsVisible = false
                                        backend.setReviewAfterScan(true)
                                        backend.scanFolders(settings.watchFolders)
                                    }
                                }
                                Item { Layout.fillWidth: true }
                            }

                            Label {
                                text: qsTr("Excluded folders")
                                font.bold: true
                            }
                            Label {
                                Layout.fillWidth: true
                                text: qsTr("Folders inside these are never watched or scanned.")
                                color: theme.muted
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(contentHeight, 100)
                                clip: true
                                spacing: 4
                                model: settings.excludedFolders
                                delegate: RowLayout {
                                    required property var modelData
                                    width: ListView.view.width
                                    spacing: 8
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData
                                        elide: Label.ElideMiddle
                                        color: theme.foreground
                                    }
                                    Label {
                                        text: "✕"
                                        font.pixelSize: 12
                                        color: excludeRemoveMouse.containsMouse ? theme.danger : theme.muted
                                        MouseArea {
                                            id: excludeRemoveMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: settings.removeExcludedFolder(modelData)
                                        }
                                    }
                                }
                            }

                            Button {
                                text: "+ " + qsTr("Exclude folder")
                                Material.roundedScale: theme.radius
                                onClicked: backend.pickExcludeFolder()
                            }

                            Label {
                                text: qsTr("Black bars")
                                font.bold: true
                            }
                            Label {
                                Layout.fillWidth: true
                                text: qsTr("Black-bar cleaning runs on these folders; new files get the re-encode.")
                                color: theme.muted
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }

                            ListView {
                                id: blackBarWatchList
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(contentHeight, 140)
                                clip: true
                                spacing: 4
                                model: settings.blackBarWatchFolders
                                delegate: RowLayout {
                                    required property var modelData
                                    width: ListView.view.width
                                    spacing: 8
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData
                                        elide: Label.ElideMiddle
                                        color: theme.foreground
                                    }
                                    Label {
                                        text: "✕"
                                        font.pixelSize: 12
                                        color: blackBarWatchRemoveMouse.containsMouse ? theme.danger : theme.muted
                                        MouseArea {
                                            id: blackBarWatchRemoveMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: settings.removeBlackBarWatchFolder(modelData)
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                spacing: 10
                                Button {
                                    text: "+ " + qsTr("Add folder")
                                    Material.background: theme.accent
                                    Material.foreground: theme.accentForeground
                                    Material.roundedScale: theme.radius
                                    onClicked: backend.pickBlackBarWatchFolder()
                                }
                                Button {
                                    text: qsTr("Scan now")
                                    Material.background: theme.accent
                                    Material.foreground: theme.accentForeground
                                    Material.roundedScale: theme.radius
                                    enabled: !win.busy && settings.blackBarWatchFolders.length > 0
                                    onClicked: {
                                        win.settingsVisible = false
                                        backend.setReviewAfterScan(true)
                                        backend.scanBlackBarFolders()
                                    }
                                }
                                Item { Layout.fillWidth: true }
                            }

                            Label {
                                text: qsTr("Black bars excluded")
                                font.bold: true
                            }
                            Label {
                                Layout.fillWidth: true
                                text: qsTr("Folders inside these are never watched for black bars.")
                                color: theme.muted
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }

                            ListView {
                                id: blackBarExcludeList
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(contentHeight, 100)
                                clip: true
                                spacing: 4
                                model: settings.blackBarExcludedFolders
                                delegate: RowLayout {
                                    required property var modelData
                                    width: ListView.view.width
                                    spacing: 8
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData
                                        elide: Label.ElideMiddle
                                        color: theme.foreground
                                    }
                                    Label {
                                        text: "✕"
                                        font.pixelSize: 12
                                        color: blackBarExcludeRemoveMouse.containsMouse ? theme.danger : theme.muted
                                        MouseArea {
                                            id: blackBarExcludeRemoveMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: settings.removeBlackBarExcludedFolder(modelData)
                                        }
                                    }
                                }
                            }

                            Button {
                                text: "+ " + qsTr("Exclude folder")
                                Material.roundedScale: theme.radius
                                onClicked: backend.pickBlackBarExcludeFolder()
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: theme.border }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 16
                                rowSpacing: 8

                                Label { text: qsTr("Audio language") }
                                ComboBox {
                                    Layout.fillWidth: true
                                    model: settings.languageModel
                                    textRole: "name"
                                    valueRole: "code"
                                    currentIndex: {
                                        for (let i = 0; i < settings.languageModel.length; ++i)
                                            if (settings.languageModel[i].code === settings.audioLanguage)
                                                return i
                                        return 0
                                    }
                                    onActivated: settings.setAudioLanguage(currentValue)
                                }

                                Label { text: qsTr("Subtitle language") }
                                ComboBox {
                                    Layout.fillWidth: true
                                    model: settings.languageModel
                                    textRole: "name"
                                    valueRole: "code"
                                    currentIndex: {
                                        for (let i = 0; i < settings.languageModel.length; ++i)
                                            if (settings.languageModel[i].code === settings.subtitleLanguage)
                                                return i
                                        return 0
                                    }
                                    onActivated: settings.setSubtitleLanguage(currentValue)
                                }
                            }

                            CheckBox {
                                Layout.fillWidth: true
                                text: qsTr("Convert SDH subtitles to standard")
                                checked: settings.convertSdh
                                onToggled: settings.setConvertSdh(checked)
                            }
                            Label {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                text: qsTr("Removes sound descriptions like [DOOR CLOSES] or (sighs), and speaker labels. The SDH-only subtitle file is replaced.")
                                color: theme.muted
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }

                            CheckBox {
                                Layout.fillWidth: true
                                text: qsTr("Remove black bars")
                                checked: settings.removeBars
                                onToggled: settings.setRemoveBars(checked)
                            }
                            Label {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                text: qsTr("Re-encodes video with the \u201c1080p x265 Slow and Low\u201d preset. Watched and scanned files with bars are processed automatically.")
                                color: theme.muted
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }
                            Label {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                visible: !backend.ffmpegAvailable
                                text: qsTr("ffmpeg is not installed, so this option has no effect.")
                                color: theme.danger
                                font.pixelSize: 12
                                wrapMode: Label.Wrap
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: theme.border }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Label {
                                    text: qsTr("Watch service")
                                    font.bold: true
                                }
                                Label {
                                    text: backend.watchServiceActive ? qsTr("running") : qsTr("stopped")
                                    color: backend.watchServiceActive ? theme.accent : theme.muted
                                }
                                Item { Layout.fillWidth: true }
                                Button {
                                    text: backend.watchServiceActive ? qsTr("Disable") : qsTr("Enable")
                                    Material.roundedScale: theme.radius
                                    onClicked: backend.setWatchServiceEnabled(!backend.watchServiceActive)
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: win.helpVisible
            color: "#cc000000"

            MouseArea {
                anchors.fill: parent
                onClicked: win.helpVisible = false
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(440, parent.width - 60)
                height: helpColumn.implicitHeight + 40
                radius: theme.radius
                color: theme.surface
                border.color: theme.border

                MouseArea { anchors.fill: parent } // keep clicks off the dimmer

                ColumnLayout {
                    id: helpColumn
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    Label {
                        text: qsTr("Keyboard shortcuts")
                        font.pixelSize: 16
                        font.bold: true
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 24
                        rowSpacing: 8

                        Label { text: "Space"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Extract and clean / continue"); wrapMode: Label.Wrap }
                        Label { text: "O"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Open files"); wrapMode: Label.Wrap }
                        Label { text: "F"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Open folder"); wrapMode: Label.Wrap }
                        Label { text: "S"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Settings"); wrapMode: Label.Wrap }
                        Label { text: "Esc"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Cancel"); wrapMode: Label.Wrap }
                        Label { text: "?"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Keyboard shortcuts"); wrapMode: Label.Wrap }
                        Label { text: "Q"; font.bold: true; color: theme.accent }
                        Label { Layout.fillWidth: true; text: qsTr("Quit"); wrapMode: Label.Wrap }
                    }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: win.quitConfirmVisible
            color: "#cc000000"

            MouseArea { anchors.fill: parent } // modal: clicks go nowhere

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(440, parent.width - 60)
                height: quitColumn.implicitHeight + 40
                radius: theme.radius
                color: theme.surface
                border.color: theme.border

                ColumnLayout {
                    id: quitColumn
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 16

                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Cancel the current job and quit?")
                        wrapMode: Label.Wrap
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 10
                        Label {
                            text: "Y / N"
                            color: theme.muted
                            font.pixelSize: 12
                        }
                        Item { Layout.fillWidth: true }
                        Button {
                            text: qsTr("No")
                            Material.roundedScale: theme.radius
                            onClicked: win.quitConfirmVisible = false
                        }
                        Button {
                            text: qsTr("Yes")
                            Material.background: theme.accent
                            Material.foreground: theme.accentForeground
                            Material.roundedScale: theme.radius
                            onClicked: {
                                backend.cancel()
                                Qt.quit()
                            }
                        }
                    }
                }
            }
        }
    }
}
