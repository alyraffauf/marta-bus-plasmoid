import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: config

    // The config dialog seeds cfg_* properties from the applet configuration,
    // watches them for dirty tracking, and writes them back on apply.
    property var cfg_stopIds: []
    property var cfg_stopLabels: []
    property alias cfg_refreshInterval: refreshSpin.value
    property alias cfg_maxArrivals: arrivalsPerStopSpin.value
    property string stopError: ""

    function hasStopId(stopId) {
        return cfg_stopIds.some(function (existingStopId) {
            return String(existingStopId).trim() === stopId;
        });
    }

    function addStop() {
        const stopId = newStopIdField.text.trim();
        if (stopId.length === 0)
            return;

        if (hasStopId(stopId)) {
            stopError = i18n("This stop ID is already listed.");
            newStopIdField.forceActiveFocus();
            return;
        }

        const directionName = newDirectionNameField.text.trim() || i18n("Stop %1", stopId);
        cfg_stopIds = cfg_stopIds.concat([stopId]);
        cfg_stopLabels = cfg_stopLabels.concat([directionName]);
        stopError = "";
        newStopIdField.text = "";
        newDirectionNameField.text = "";
        newStopIdField.forceActiveFocus();
    }

    function renameStop(index, directionName) {
        const names = cfg_stopLabels.slice();
        names[index] = directionName.trim() || i18n("Stop %1", cfg_stopIds[index]);
        cfg_stopLabels = names;
    }

    function removeStop(index) {
        const ids = cfg_stopIds.slice();
        const names = cfg_stopLabels.slice();
        ids.splice(index, 1);
        names.splice(index, 1);
        cfg_stopIds = ids;
        cfg_stopLabels = names;
        stopError = "";
    }

    ColumnLayout {
        id: page

        width: parent.width
        spacing: Kirigami.Units.gridUnit

        Kirigami.Heading {
            text: i18n("Bus stops")
            level: 2
        }

        QQC2.Label {
            text: i18n("Add the MARTA stop ID from the stop sign or MARTA website. The direction name becomes the heading in the arrivals widget.")
            color: Kirigami.Theme.disabledTextColor
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            QQC2.TextField {
                id: newStopIdField

                placeholderText: i18n("Stop ID, e.g. 104076")
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                onTextEdited: config.stopError = ""
                onAccepted: config.addStop()
            }

            QQC2.TextField {
                id: newDirectionNameField

                placeholderText: i18n("Direction name, e.g. Westbound")
                Layout.fillWidth: true
                onAccepted: config.addStop()
            }

            QQC2.Button {
                text: i18n("Add")
                icon.name: "list-add"
                enabled: newStopIdField.text.trim().length > 0
                onClicked: config.addStop()
            }
        }

        QQC2.Label {
            visible: text.length > 0
            text: config.stopError
            color: Kirigami.Theme.negativeTextColor
            font: Kirigami.Theme.smallFont
            Layout.fillWidth: true
        }

        QQC2.Label {
            visible: config.cfg_stopIds.length === 0
            text: i18n("No stops configured yet.")
            color: Kirigami.Theme.disabledTextColor
            Layout.fillWidth: true
        }

        QQC2.ScrollView {
            visible: config.cfg_stopIds.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(stopList.contentHeight, Kirigami.Units.gridUnit * 15)

            ListView {
                id: stopList

                model: config.cfg_stopIds
                clip: true
                spacing: Kirigami.Units.smallSpacing

                delegate: RowLayout {
                    required property int index
                    required property var modelData

                    width: stopList.width
                    height: Kirigami.Units.gridUnit * 2.25
                    spacing: Kirigami.Units.mediumSpacing

                    QQC2.Label {
                        text: modelData
                        font.weight: Font.DemiBold
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                        elide: Text.ElideRight
                    }

                    QQC2.TextField {
                        text: config.cfg_stopLabels[index] || ""
                        placeholderText: i18n("Direction name")
                        Layout.fillWidth: true
                        onEditingFinished: config.renameStop(index, text)
                    }

                    QQC2.Button {
                        icon.name: "edit-delete"
                        display: QQC2.AbstractButton.IconOnly
                        QQC2.ToolTip.text: i18n("Remove this stop")
                        QQC2.ToolTip.visible: hovered
                        onClicked: config.removeStop(index)
                    }
                }
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        Kirigami.Heading {
            text: i18n("Display")
            level: 2
        }

        RowLayout {
            Layout.fillWidth: true

            QQC2.Label {
                text: i18n("Arrivals per stop:")
                Layout.fillWidth: true
            }

            QQC2.SpinBox {
                id: arrivalsPerStopSpin

                from: 1
                to: 12
            }
        }

        RowLayout {
            Layout.fillWidth: true

            QQC2.Label {
                text: i18n("Update interval (seconds):")
                Layout.fillWidth: true
            }

            QQC2.SpinBox {
                id: refreshSpin

                from: 15
                to: 300
            }
        }
    }
}
