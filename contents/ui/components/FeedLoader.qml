import QtQuick

import "../lib/gtfs-realtime.js" as Gtfs

QtObject {
    id: root

    required property string primaryUrl
    required property var configuredStopIds

    property bool loading: false
    property int timeoutMilliseconds: 15000

    signal arrivalsLoaded(var arrivals)
    signal loadFailed(string message)

    function refresh() {
        if (loading)
            return;

        loading = true;
        requestFeed(primaryUrl);
    }

    function requestFeed(url) {
        const request = new XMLHttpRequest();
        const requestState = {
            isHandled: false
        };

        request.open("GET", url);
        request.timeout = timeoutMilliseconds;
        configureResponse(request);
        request.onreadystatechange = function () {
            if (request.readyState === 4) {
                handleResponse(request, requestState);
            }
        };
        request.onerror = function () {
            handleFailure(i18n("Could not reach MARTA feed"), requestState);
        };
        request.ontimeout = function () {
            handleFailure(i18n("MARTA feed timed out"), requestState);
        };
        request.send();
    }

    function configureResponse(request) {
        try {
            request.responseType = "arraybuffer";
        } catch (ignoredError) {}

        // Older Qt XMLHttpRequest implementations need byte-preserving text decoding.
        try {
            request.overrideMimeType("text/plain; charset=ISO-8859-1");
        } catch (ignoredError) {}
    }

    function handleResponse(request, requestState) {
        if (requestState.isHandled)
            return;

        if (request.status !== 200) {
            const message = request.status === 0 ? i18n("Could not reach MARTA feed") : i18n("MARTA feed returned HTTP %1", request.status);
            handleFailure(message, requestState);
            return;
        }

        requestState.isHandled = true;
        try {
            arrivalsLoaded(Gtfs.parseFeedMessage(responseBuffer(request), configuredStopIds));
            loading = false;
        } catch (caughtError) {
            loading = false;
            loadFailed(i18n("Could not read MARTA arrival data: %1", caughtError.message));
        }
    }

    function handleFailure(message, requestState) {
        if (requestState.isHandled)
            return;
        requestState.isHandled = true;

        loading = false;
        loadFailed(message);
    }

    function responseBuffer(request) {
        const response = request.response;
        const buffer = response && response.byteLength !== undefined ? response : binaryStringToBuffer(request.responseText || "");

        if (!buffer || buffer.byteLength === 0) {
            throw new Error(i18n("Empty response from MARTA feed"));
        }

        return buffer;
    }

    function binaryStringToBuffer(value) {
        if (value.length === 0)
            return null;

        const bytes = new Uint8Array(value.length);
        for (let index = 0; index < value.length; index++) {
            bytes[index] = value.charCodeAt(index) & 0xff;
        }
        return bytes.buffer;
    }
}
