import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

import "components" as Components
import "lib/arrivals.js" as Arrivals

PlasmoidItem {
    id: root

    Plasmoid.title: i18n("MARTA Bus Arrivals")
    Plasmoid.icon: "map-globe"
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground

    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : null

    property var arrivals: []
    property bool hasLoaded: false
    property string errorMessage: ""
    property var lastUpdated: null
    property date currentTime: new Date()
    property bool initialized: false

    readonly property int millisecondsPerSecond: 1000
    readonly property int minuteMilliseconds: 60000
    readonly property int minimumCountdownDelay: 250
    readonly property int countdownBoundaryPadding: 25
    readonly property string primaryUrl: "https://gtfs-rt.itsmarta.com/TMGTFSRealTimeWebService/tripupdate/tripupdates.pb"
    readonly property int refreshInterval: Plasmoid.configuration.refreshInterval || 30
    readonly property int arrivalsPerStop: Math.max(1, Math.min(12, Plasmoid.configuration.maxArrivals || 3))
    readonly property var configuredStops: Arrivals.configuredStops(Plasmoid.configuration.stopIds, Plasmoid.configuration.stopLabels)
    readonly property var configuredStopIds: Arrivals.configuredStopIds(configuredStops)
    readonly property var arrivalGroups: Arrivals.groupArrivals(arrivals, configuredStops, arrivalsPerStop)
    // Label-only edits change configuredStops' identity but not this key,
    // so cosmetic renames do not wipe already-loaded arrivals.
    readonly property string stopIdKey: configuredStops.map(stop => stop.id).join("\n")
    // The board is always visible on the desktop (Planar keeps the full
    // representation); in a panel it is only visible while expanded.
    readonly property bool boardVisible: expanded || preferredRepresentation === fullRepresentation

    function refreshArrivals() {
        if (configuredStops.length === 0)
            return;
        feedLoader.refresh();
    }

    function resetForStops() {
        arrivals = [];
        hasLoaded = false;
        errorMessage = "";
        lastUpdated = null;
        refreshArrivals();
    }

    function nextCountdownDelay() {
        const now = currentTime.getTime();
        let earliestChange = minuteMilliseconds;

        for (const arrival of arrivals) {
            const remaining = arrival.timestamp * 1000 - now;
            if (remaining <= 0)
                continue;

            const minutes = Math.ceil(remaining / minuteMilliseconds);
            const changeAt = arrival.timestamp * 1000 - (minutes - 1) * minuteMilliseconds;
            earliestChange = Math.min(earliestChange, changeAt - now);
        }

        // Avoid a tight loop when an arrival is exactly on its display boundary.
        return Math.max(minimumCountdownDelay, Math.ceil(earliestChange) + countdownBoundaryPadding);
    }

    function scheduleCountdown() {
        currentTime = new Date();
        if (!boardVisible)
            return;
        countdownTimer.interval = nextCountdownDelay();
        countdownTimer.restart();
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18nc("@action", "Refresh")
            icon.name: "view-refresh"
            enabled: root.configuredStops.length > 0 && !feedLoader.loading
            onTriggered: root.refreshArrivals()
        }
    ]

    compactRepresentation: MouseArea {
        id: compact

        Layout.minimumWidth: compactMark.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: compactMark.implicitHeight + Kirigami.Units.smallSpacing * 2
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        Components.MartaMark {
            id: compactMark

            anchors.centerIn: parent
        }
    }

    fullRepresentation: Components.ArrivalBoard {
        groups: root.arrivalGroups
        configuredStopCount: root.configuredStops.length
        loading: feedLoader.loading
        hasLoaded: root.hasLoaded
        errorMessage: root.errorMessage
        lastUpdated: root.lastUpdated
        currentTime: root.currentTime
        onRefreshRequested: root.refreshArrivals()
    }

    Components.FeedLoader {
        id: feedLoader

        primaryUrl: root.primaryUrl
        configuredStopIds: root.configuredStopIds

        onArrivalsLoaded: function (loadedArrivals) {
            root.arrivals = loadedArrivals;
            root.hasLoaded = true;
            root.errorMessage = "";
            root.lastUpdated = new Date();
            root.scheduleCountdown();
        }

        onLoadFailed: function (message) {
            root.errorMessage = message;
        }
    }

    Timer {
        id: refreshTimer

        interval: root.refreshInterval * root.millisecondsPerSecond
        running: root.initialized && root.boardVisible && root.configuredStops.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshArrivals()
    }

    Timer {
        id: countdownTimer

        repeat: false
        onTriggered: root.scheduleCountdown()
    }

    onRefreshIntervalChanged: {
        if (refreshTimer.running)
            refreshTimer.restart();
    }
    onStopIdKeyChanged: {
        if (initialized)
            resetForStops();
    }
    onBoardVisibleChanged: {
        if (boardVisible)
            scheduleCountdown();
        else
            countdownTimer.stop();
    }
    Component.onCompleted: {
        initialized = true;
        if (boardVisible)
            scheduleCountdown();
    }
}
