import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root

    required property var groups
    required property int configuredStopCount
    required property bool loading
    required property bool hasLoaded
    required property string errorMessage
    required property var lastUpdated
    required property date currentTime

    signal refreshRequested

    readonly property bool hasArrivals: groups.length > 0
    readonly property bool needsSetup: configuredStopCount === 0
    readonly property string lastUpdateAge: {
        if (!lastUpdated)
            return "";

        const minutes = Math.max(0, Math.floor((currentTime.getTime() - lastUpdated.getTime()) / 60000));
        if (minutes === 0)
            return i18n("just now");
        return i18np("%1 minute ago", "%1 minutes ago", minutes);
    }

    spacing: 0
    implicitWidth: Kirigami.Units.gridUnit * 24
    implicitHeight: Kirigami.Units.gridUnit * 28
    Layout.minimumWidth: implicitWidth
    Layout.minimumHeight: implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.largeSpacing
        Layout.rightMargin: Kirigami.Units.largeSpacing
        Layout.topMargin: Kirigami.Units.largeSpacing
        Layout.bottomMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.mediumSpacing

        MartaMark {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 1.8
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.3
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PlasmaComponents.Label {
                text: i18n("MARTA Bus Arrivals")
                font.weight: Font.Bold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            PlasmaComponents.Label {
                visible: (root.loading && root.hasLoaded) || (root.errorMessage.length > 0 && root.hasLoaded)
                text: {
                    if (root.loading && root.hasLoaded)
                        return i18n("Updating…");
                    if (root.errorMessage.length > 0 && root.hasLoaded) {
                        return i18n("Last updated %1", root.lastUpdateAge);
                    }
                    return "";
                }
                color: root.errorMessage.length > 0 && root.hasLoaded ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
                font: Kirigami.Theme.smallFont
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        PlasmaComponents.ToolButton {
            icon.name: root.loading ? "" : "view-refresh"
            enabled: !root.loading && !root.needsSetup
            Layout.alignment: Qt.AlignTop
            onClicked: root.refreshRequested()

            PlasmaComponents.ToolTip.text: root.lastUpdated ? i18n("Refresh arrivals (last updated %1)", root.lastUpdated.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)) : i18n("Refresh arrivals")
            PlasmaComponents.ToolTip.visible: hovered

            QQC2.BusyIndicator {
                anchors.centerIn: parent
                running: root.loading
                visible: root.loading
                implicitWidth: Kirigami.Units.iconSizes.small
                implicitHeight: Kirigami.Units.iconSizes.small
            }
        }
    }

    Kirigami.Separator {
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.largeSpacing
        Layout.rightMargin: Kirigami.Units.largeSpacing
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.hasArrivals

        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 20)
            spacing: Kirigami.Units.mediumSpacing

            QQC2.BusyIndicator {
                visible: root.loading && !root.hasLoaded && !root.needsSetup
                running: visible
                Layout.alignment: Qt.AlignHCenter
            }

            Kirigami.Icon {
                visible: !root.loading || root.needsSetup
                source: root.errorMessage.length > 0 && !root.hasLoaded ? "dialog-error" : "dialog-information"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                Layout.preferredHeight: Kirigami.Units.iconSizes.huge
                opacity: 0.65
            }

            PlasmaComponents.Label {
                text: {
                    if (root.needsSetup)
                        return i18n("Add a bus stop to begin");
                    if (root.loading && !root.hasLoaded)
                        return i18n("Loading arrivals…");
                    if (root.errorMessage.length > 0 && !root.hasLoaded)
                        return i18n("Couldn't load arrivals");
                    return i18n("No upcoming arrivals");
                }
                font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            PlasmaComponents.Label {
                text: {
                    if (root.needsSetup)
                        return i18n("Add one or more MARTA stops in the widget settings.");
                    if (root.errorMessage.length > 0 && !root.hasLoaded)
                        return root.errorMessage;
                    return i18n("No buses are currently reported for your configured stops.");
                }
                visible: !(root.loading && !root.hasLoaded)
                color: Kirigami.Theme.disabledTextColor
                font: Kirigami.Theme.smallFont
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            PlasmaComponents.Button {
                visible: root.errorMessage.length > 0 && !root.hasLoaded && !root.needsSetup
                text: i18n("Retry")
                icon.name: "view-refresh"
                Layout.alignment: Qt.AlignHCenter
                onClicked: root.refreshRequested()
            }
        }
    }

    Flickable {
        id: arrivalsFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.hasArrivals
        clip: true
        contentWidth: width
        contentHeight: sections.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: sections
            width: arrivalsFlickable.width
            spacing: Kirigami.Units.largeSpacing

            Repeater {
                model: root.groups

                delegate: StopSection {
                    required property var modelData

                    width: sections.width
                    stopName: modelData.name
                    officialStopName: modelData.officialName
                    arrivals: modelData.arrivals
                    currentTime: root.currentTime
                }
            }
        }
    }
}
