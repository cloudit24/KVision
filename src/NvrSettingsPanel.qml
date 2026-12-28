import QtQuick 2.12
import QtQuick.Layouts 1.12
import QtQuick.Controls 2.12
import Qt.labs.settings 1.0
import CCTV_Viewer.Hikvision 1.0
import CCTV_Viewer.Utils 1.0
import CCTV_Viewer.Themes 1.0

ColumnLayout {
    id: rootPanel

    spacing: 16
    Layout.fillWidth: true

    // Persist active recorders in application settings as JSON
    // Format: [{"ip":"...", "port":8000, "username":"...", "password":"...", "cameras":[{"channelId":1, "name":"..."}]}]
    property var recorders: []

    // Map of active session IPs (IP -> bool)
    property var activeSessionIps: ({})

    // Map of thumbnail generation progress per NVR IP: { "192.168.1.100": { completed: 2, total: 8, percent: 25 } }
    property var thumbnailProgressMap: ({})

    property int layoutRevision: 0
    property bool revealStreamKey: false

    function resetFormFields() {
        rootPanel.formOpen = false;
        rootPanel.editingIndex = -1;
        nameField.text = "";
        ipField.text = "";
        portField.text = "8000";
        httpPortField.text = "80";
        rtspPortField.text = "554";
        userField.text = "admin";
        passField.text = "";
        streamKeyField.text = "";
        rootPanel.revealStreamKey = false;
        rtspTransportField.currentIndex = 0;
        remoteRecorderCheckBox.checked = false;
        rootPanel.hasPortTestResult = false;
        rootPanel.statusMessage = "";
    }

    function saveEditedRecorderWithoutDiscovery() {
        if (editingIndex < 0 || editingIndex >= recorders.length) return;
        if (ipField.text.trim() === "" || passField.text === "") {
            statusColor = Theme.bad;
            statusMessage = qsTr("LNG_00089");
            return;
        }
        var oldRec = recorders[editingIndex];
        var newIp = ipField.text.trim();
        var sdkP = parseInt(portField.text) || 8000;
        var httpP = parseInt(httpPortField.text) || 80;
        var rtspP = parseInt(rtspPortField.text) || 554;
        var rtspTransport = rtspTransportField.currentText === "TCP" ? "tcp" : (rtspTransportField.currentText === "UDP" ? "udp" : "");

        var arr = recorders.slice();
        arr[editingIndex] = {
            name: nameField.text.trim(),
            ip: newIp,
            port: sdkP,
            sdkPort: sdkP,
            httpPort: httpP,
            rtspPort: rtspP,
            username: userField.text.trim(),
            password: passField.text,
            streamKey: streamKeyField.text,
            cameras: oldRec.cameras || [],
            rtspTransport: rtspTransport,
            remoteRecorder: remoteRecorderCheckBox.checked,
            disablePtz: !!oldRec.disablePtz
        };
        recorders = arr;
        saveRecorders();

        var trimmedName = nameField.text.trim();
        var nvrIdx = (typeof rootWindow !== "undefined" && rootWindow && rootWindow.findNvrLayoutIndex)
            ? rootWindow.findNvrLayoutIndex(oldRec.ip)
            : -1;
        if (nvrIdx >= 0) {
            var target = layoutsCollectionModel.get(nvrIdx);
            if (target) {
                target.nvrIp = newIp;
                target.name = trimmedName || newIp;
            }
        } else {
            for (var j = 0; j < layoutsCollectionModel.count; ++j) {
                var l = layoutsCollectionModel.get(j);
                if (l && l.isNvr && l.nvrIp === oldRec.ip) {
                    l.nvrIp = newIp;
                    l.name = trimmedName || newIp;
                }
            }
        }
        rootPanel.layoutRevision++;
        if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.flushSettingsToDisk) {
            rootWindow.flushSettingsToDisk();
        }
        resetFormFields();
    }

    // Live UX feedback state
    property string statusMessage: ""
    property string statusColor: Theme.ink

    // Track NVR editing state
    property int editingIndex: -1
    property bool isDiscovering: false
    property bool isTestingPorts: false
    property bool hasPortTestResult: false
    property int testedSdkPort: 8000
    property int testedHttpPort: 80
    property int testedRtspPort: 554
    property bool testedSdkOpen: false
    property bool testedHttpOpen: false
    property bool testedRtspOpen: false
    property int testedSdkMs: -1
    property int testedHttpMs: -1
    property int testedRtspMs: -1
    property string lastDiscoveredIp: ""
    property int lastDiscoveredRtspPort: 554

    // ── NvrCamerasWindow Component ──────────────────────────────────────
    // Declared here (outside the Repeater) so its QML creation context
    // belongs to rootPanel, NOT to any Repeater delegate.  When the
    // Repeater rebuilds its delegates (e.g. after loadRecorders()),
    // already-opened NvrCamerasWindow instances keep a valid context
    // because rootPanel is never destroyed.
    Component {
        id: nvrCamerasWindowComponent
        NvrCamerasWindow {}
    }

    function openCamerasWindow(recorderData) {
        if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.openNvrCamerasWindow) {
            rootWindow.openNvrCamerasWindow(recorderData);
        } else {
            var win = nvrCamerasWindowComponent.createObject(rootWindow);
            win.recorder = JSON.parse(JSON.stringify(recorderData));
            win.show();
        }
    }

    Component.onCompleted: {
        loadRecorders();
    }

    onVisibleChanged: {
        if (visible) {
            refreshRecorders();
            rootPanel.layoutRevision++;
        }
    }

    Connections {
        target: ThumbnailProvider
        function onThumbnailProgress(ip, completed, total) {
            var m = Object.assign({}, rootPanel.thumbnailProgressMap);
            var pct = (total > 0) ? Math.round((completed * 100) / total) : 0;
            m[ip] = { completed: completed, total: total, percent: pct };
            rootPanel.thumbnailProgressMap = m;
        }
        function onThumbnailFinished(ip) {
            var m = Object.assign({}, rootPanel.thumbnailProgressMap);
            delete m[ip];
            rootPanel.thumbnailProgressMap = m;
        }
    }

    Connections {
        target: (typeof rootWindow !== "undefined" && rootWindow) ? rootWindow : null
        function onHikvisionRecordersJsonChanged() {
            var cur = JSON.stringify(rootPanel.recorders);
            if (cur !== rootWindow.hikvisionRecordersJson) {
                rootPanel.loadRecorders();
            }
        }
    }

    Connections {
        target: (typeof layoutsCollectionModel !== "undefined" && layoutsCollectionModel) ? layoutsCollectionModel : null
        function onChanged() {
            rootPanel.layoutRevision++;
        }
        function onCountChanged() {
            rootPanel.layoutRevision++;
        }
        function onLayoutMoved(from, to) {
            rootPanel.layoutRevision++;
        }
    }

    Connections {
        target: HikvisionManager
        function onSessionStatusChanged(ip, loggedIn) {
            var states = Object.assign({}, rootPanel.activeSessionIps);
            states[ip] = loggedIn;
            rootPanel.activeSessionIps = states;
        }

        function onPortsTestFinished(ip, sdkOpen, httpOpen, rtspOpen, sdkMs, httpMs, rtspMs) {
            if (!rootPanel.isTestingPorts) return;
            rootPanel.isTestingPorts = false;
            rootPanel.hasPortTestResult = true;
            rootPanel.testedSdkOpen = sdkOpen;
            rootPanel.testedHttpOpen = httpOpen;
            rootPanel.testedRtspOpen = rtspOpen;
            rootPanel.testedSdkMs = sdkMs;
            rootPanel.testedHttpMs = httpMs;
            rootPanel.testedRtspMs = rtspMs;
        }

        function onRtspPortChecked(ip, rtspPort, open) {
            if (!open && rootPanel.lastDiscoveredIp !== ""
                    && ip === rootPanel.lastDiscoveredIp
                    && rtspPort === rootPanel.lastDiscoveredRtspPort) {
                rootPanel.statusColor = Theme.warn;
                rootPanel.statusMessage = qsTr("LNG_00580").arg(rtspPort);
                rootPanel.lastDiscoveredIp = "";
            }
        }

        function onDiscoveryFinished(ip, cameras, success, errorMsg) {
            if (!rootPanel.isDiscovering) return;
            rootPanel.isDiscovering = false;

            if (!success) {
                rootPanel.statusColor = Theme.bad;
                rootPanel.statusMessage = errorMsg || qsTr("LNG_00099");
                return;
            }

            var sdkP = parseInt(portField.text) || 8000;
            var httpP = parseInt(httpPortField.text) || 80;
            var rtspP = parseInt(rtspPortField.text) || 554;
            var rtspTransport = rtspTransportField.currentText === "TCP" ? "tcp" : (rtspTransportField.currentText === "UDP" ? "udp" : "");

            if (rootPanel.editingIndex !== -1 && rootPanel.recorders[rootPanel.editingIndex] && rootPanel.recorders[rootPanel.editingIndex].cameras) {
                var prevCams = rootPanel.recorders[rootPanel.editingIndex].cameras;
                var prevMeta = {};
                for (var pm = 0; pm < prevCams.length; ++pm) {
                    if (prevCams[pm]) {
                        prevMeta[String(prevCams[pm].channelId)] = prevCams[pm];
                    }
                }
                for (var nc = 0; nc < cameras.length; ++nc) {
                    var meta = prevMeta[String(cameras[nc].channelId)];
                    if (meta) {
                        if (meta.customName !== undefined && meta.customName !== "") {
                            cameras[nc].customName = meta.customName;
                        }
                        if (meta.disabled === true) {
                            cameras[nc].disabled = true;
                        }
                        if (meta.disablePtz === true) {
                            cameras[nc].disablePtz = true;
                        }
                        if (meta.videoFillMode === "fill" || meta.videoFillMode === "fit" || meta.videoFillMode === "stretch") {
                            cameras[nc].videoFillMode = meta.videoFillMode;
                        }
                    }
                }
            }

            var prevDisablePtz = false;
            if (rootPanel.editingIndex !== -1 && rootPanel.recorders[rootPanel.editingIndex]) {
                prevDisablePtz = !!rootPanel.recorders[rootPanel.editingIndex].disablePtz;
            } else {
                for (var dp = 0; dp < rootPanel.recorders.length; ++dp) {
                    if (rootPanel.recorders[dp] && rootPanel.recorders[dp].ip === ip) {
                        prevDisablePtz = !!rootPanel.recorders[dp].disablePtz;
                        break;
                    }
                }
            }

            var newRecorder = {
                name: nameField.text.trim(),
                ip: ip,
                port: sdkP,
                sdkPort: sdkP,
                httpPort: httpP,
                rtspPort: rtspP,
                username: userField.text.trim(),
                password: passField.text,
                streamKey: streamKeyField.text,
                cameras: cameras,
                rtspTransport: rtspTransport,
                remoteRecorder: remoteRecorderCheckBox.checked,
                disablePtz: prevDisablePtz
            };

            if (rootPanel.editingIndex === -1) {
                // ADD MODE
                var arr = rootPanel.recorders.slice();
                // Check if already added
                for (var idx = 0; idx < arr.length; idx++) {
                    if (arr[idx].ip === ip) {
                        arr.splice(idx, 1); // overwrite
                        break;
                    }
                }

                arr.push(newRecorder);
                rootPanel.recorders = arr;
                saveRecorders();
                ThumbnailProvider.generateThumbnails(newRecorder);

                // Generate or update dynamic preset layout containing all enabled cameras
                if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.upsertRecorderLayout) {
                    rootWindow.upsertRecorderLayout(newRecorder, {
                        createIfMissing: true,
                        overwriteExisting: true,
                        defaultVisible: true,
                        activate: true,
                        forceRefresh: false,
                        flush: true
                    });
                }
                rootPanel.layoutRevision++;

            } else {
                // EDIT MODE
                var arr2 = rootPanel.recorders.slice();
                var oldIp = arr2[rootPanel.editingIndex].ip;
                arr2[rootPanel.editingIndex] = newRecorder;
                rootPanel.recorders = arr2;
                saveRecorders();

                // Update corresponding NVR view layout and any custom layouts
                if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.upsertRecorderLayout) {
                    rootWindow.upsertRecorderLayout(newRecorder, {
                        oldIp: oldIp,
                        createIfMissing: false,
                        overwriteExisting: true,
                        activate: false,
                        forceRefresh: true,
                        flush: false
                    });
                }
                for (var j = 0; j < layoutsCollectionModel.count; ++j) {
                    var l = layoutsCollectionModel.get(j);
                    if (l && !l.isNvr) {
                        // Update any standalone viewports in custom layouts
                        for (var k2 = 0; k2 < l.count; ++k2) {
                            var vp = l.get(k2);
                            if (vp && vp.url && vp.url.indexOf("hikvision://") !== -1) {
                                var uriStr = String(vp.url);
                                var idx = uriStr.indexOf("hikvision://");
                                var content = uriStr.substring(idx + 12);
                                var parts = content.split("/");
                                var mainPart = parts[0];
                                var addrParts = mainPart.split("@");
                                var addrPort = (addrParts.length > 1) ? addrParts[1] : addrParts[0];
                                var ipPort = addrPort.split(":");
                                var vpIp = ipPort[0] || "";

                                if (vpIp === oldIp) {
                                    var chanId = parts.length > 1 ? parts[1] : "1";
                                    var newUrl2 = "hikvision://" + newRecorder.ip + "/" + chanId;
                                    if (vp.url === newUrl2) {
                                        vp.url = ""; // force refresh
                                    }
                                    vp.url = newUrl2;
                                    if (String(vp.secondaryUrl).indexOf("hikvision://") !== -1) {
                                        vp.secondaryUrl = newUrl2;
                                    }
                                }
                            }
                        }
                    }
                }
                rootPanel.editingIndex = -1;
                rootPanel.layoutRevision++;

                if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.flushSettingsToDisk) {
                    rootWindow.flushSettingsToDisk();
                }
            }

            // Clear fields & status, then verify RTSP port reachability for live view diagnostics
            resetFormFields();
            rootPanel.lastDiscoveredIp = ip;
            rootPanel.lastDiscoveredRtspPort = rtspP;
            HikvisionManager.checkRtspPortAsync(ip, rtspP);
        }
    }

    function initializeActiveSessions() {
        var states = {};
        for (var i = 0; i < recorders.length; i++) {
            var ip = recorders[i].ip;
            states[ip] = HikvisionManager.isLogged(ip);
        }
        activeSessionIps = states;
    }

    function loadRecorders() {
        try {
            var data = (typeof rootWindow !== "undefined" && rootWindow) ? rootWindow.hikvisionRecordersJson : "";
            if (!data || data === "[]" || data.trim() === "") {
                data = Context.readSetting("Hikvision", "recordersJson", "[]");
                if (data && data !== "[]" && data.trim() !== "" && typeof rootWindow !== "undefined" && rootWindow) {
                    rootWindow.hikvisionRecordersJson = data;
                }
            }
            if (data && data.trim() !== "") {
                var parsed = JSON.parse(data);
                rootPanel.recorders = [];
                rootPanel.recorders = parsed;
            } else {
                rootPanel.recorders = [];
            }
            initializeActiveSessions();
        } catch(e) {
            console.log("[Hikvision QML Error] Failed to load recorders:", e);
            rootPanel.recorders = [];
        }
    }

    function refreshRecorders() {
        loadRecorders();
    }

    function saveRecorders() {
        try {
            var jsonStr = JSON.stringify(rootPanel.recorders);
            if (typeof rootWindow !== "undefined" && rootWindow) {
                rootWindow.lastSavedRecordersJson = jsonStr;
                rootWindow.lastLoadedRecordersJson = jsonStr;
                rootWindow.lastRecordersSaveTime = Date.now();
                rootWindow.hikvisionRecordersJson = jsonStr;
            }
            Context.writeSetting("Hikvision", "recordersJson", jsonStr);
        } catch(e) {
            console.log("[Hikvision QML Error] Failed to save recorders:", e);
        }
    }

    function moveRecorderOrder(fromIdx, toIdx) {
        if (fromIdx < 0 || toIdx < 0 || fromIdx === toIdx ||
            fromIdx >= rootPanel.recorders.length || toIdx >= rootPanel.recorders.length) {
            return;
        }
        var list = rootPanel.recorders.slice();
        var moved = list.splice(fromIdx, 1)[0];
        list.splice(toIdx, 0, moved);

        if (rootPanel.editingIndex !== -1) {
            if (rootPanel.editingIndex === fromIdx) {
                rootPanel.editingIndex = toIdx;
            } else if (fromIdx < toIdx && rootPanel.editingIndex > fromIdx && rootPanel.editingIndex <= toIdx) {
                rootPanel.editingIndex--;
            } else if (toIdx < fromIdx && rootPanel.editingIndex >= toIdx && rootPanel.editingIndex < fromIdx) {
                rootPanel.editingIndex++;
            }
        }

        rootPanel.recorders = [];
        rootPanel.recorders = list;
        rootPanel.saveRecorders();
        if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.flushSettingsToDisk) {
            rootWindow.flushSettingsToDisk();
        }
    }

    function toggleRecorderPtz(idx) {
        if (idx < 0 || idx >= rootPanel.recorders.length || !rootPanel.recorders[idx]) {
            return;
        }
        var arr = rootPanel.recorders.slice();
        var updated = Object.assign({}, arr[idx]);
        updated.disablePtz = !updated.disablePtz;
        arr[idx] = updated;
        rootPanel.recorders = arr;
        rootPanel.saveRecorders();
        if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.flushSettingsToDisk) {
            rootWindow.flushSettingsToDisk();
        }
    }

    function countActiveCameras(cams) {
        if (!cams) return 0;
        var active = 0;
        for (var i = 0; i < cams.length; ++i) {
            if (cams[i] && cams[i].disabled !== true) active++;
        }
        return active;
    }

    function getRecorderLayoutState(ip) {
        if (typeof rootWindow === "undefined" || !rootWindow || !rootWindow.findNvrLayoutIndex) {
            return { index: -1, exists: false };
        }
        var idx = rootWindow.findNvrLayoutIndex(ip);
        return { index: idx, exists: idx >= 0 };
    }

    function formatCameraCountLabel(cams) {
        if (!cams) return "0";
        var total = cams.length;
        var active = countActiveCameras(cams);
        return (active < total) ? (active + "/" + total) : String(total);
    }

    // True while the add / edit form is wanted: always for the first recorder, otherwise on request.
    property bool formOpen: false
    readonly property bool formVisible: formOpen || editingIndex !== -1 || recorders.length === 0
    readonly property bool sideBySide: width >= 900

    function statusOf(rec) {
        var list = NvrStatusManager.checkedRecorders;
        for (var i = 0; i < list.length; ++i) {
            if (list[i].ip === rec.ip) return list[i];
        }
        return null;
    }

    function startAdding() {
        resetFormFields();
        formOpen = true;
        nameField.focusField();
    }

    function startEditing(index) {
        var rec = recorders[index];
        nameField.text = rec.name || "";
        ipField.text = rec.ip;
        portField.text = rec.sdkPort || rec.port || "8000";
        httpPortField.text = rec.httpPort || (rec.port == 8000 ? "80" : rec.port) || "80";
        rtspPortField.text = rec.rtspPort || "554";
        userField.text = rec.username;
        passField.text = rec.password;
        streamKeyField.text = rec.streamKey || "";
        revealStreamKey = false;
        rtspTransportField.currentIndex = rec.rtspTransport === "tcp" ? 1 : (rec.rtspTransport === "udp" ? 2 : 0);
        remoteRecorderCheckBox.checked = !!rec.remoteRecorder;
        hasPortTestResult = false;
        statusMessage = "";
        editingIndex = index;
        formOpen = true;
        nameField.focusField();
    }

    function testPorts() {
        var ip = ipField.text.trim();
        if (ip === "") {
            statusColor = Theme.bad;
            statusMessage = qsTr("LNG_00573");
            return;
        }
        testedSdkPort = parseInt(portField.text) || 8000;
        testedHttpPort = parseInt(httpPortField.text) || 80;
        testedRtspPort = parseInt(rtspPortField.text) || 554;
        statusMessage = "";
        isTestingPorts = true;
        HikvisionManager.testPortsAsync(ip, testedSdkPort, testedHttpPort, testedRtspPort);
    }

    function connectRecorder() {
        if (ipField.text === "" || passField.text === "") {
            statusColor = Theme.bad;
            statusMessage = qsTr("LNG_00089");
            return;
        }
        statusColor = Theme.ink;
        statusMessage = qsTr("LNG_00088");
        isDiscovering = true;
        // Log in and fetch camera channels from NVR asynchronously
        HikvisionManager.discoverCamerasAsync(ipField.text.trim(), parseInt(portField.text) || 8000, parseInt(httpPortField.text) || 80,
                                              userField.text.trim(), passField.text, remoteRecorderCheckBox.checked);
    }

    component PortResult: RowLayout {
        property bool open: false
        property color failColor: Theme.bad
        property alias text: portResultText.text
        spacing: 8
        Layout.fillWidth: true

        Icon {
            name: parent.open ? "ok" : "warn"
            color: parent.open ? Theme.ok : parent.failColor
            Layout.alignment: Qt.AlignTop
        }
        Text {
            id: portResultText
            color: parent.open ? Theme.ink : parent.failColor
            font.pixelSize: Theme.textSize
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    RowLayout {
        spacing: 12
        Layout.fillWidth: true

        Text {
            text: qsTr("LNG_00313")
            color: Theme.ink
            font.pixelSize: Theme.titleSize
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        SettingsButton {
            text: qsTr("LNG_S0122")
            iconName: "plus"
            visible: !rootPanel.formVisible
            onClicked: rootPanel.startAdding()
        }
    }

    GridLayout {
        columns: rootPanel.sideBySide && rootPanel.formVisible && rootPanel.recorders.length > 0 ? 2 : 1
        columnSpacing: 32
        rowSpacing: 24
        Layout.fillWidth: true

        ColumnLayout {
            visible: rootPanel.recorders.length > 0
            spacing: 0
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop

            Repeater {
                model: rootPanel.recorders

                delegate: RecorderCard {
                    Layout.fillWidth: true
                    recorder: modelData
                    position: index
                    count: rootPanel.recorders.length
                    signedIn: !!rootPanel.activeSessionIps[modelData.ip]
                    status: rootPanel.statusOf(modelData)
                    thumbnailProgress: rootPanel.thumbnailProgressMap[modelData.ip] || null
                    canCreateView: rootPanel.layoutRevision >= 0
                                   && !rootPanel.getRecorderLayoutState(modelData.ip).exists
                                   && rootPanel.countActiveCameras(modelData.cameras) > 0
                    onOpenView: {
                        if (!rootWindow.showRecorderView(modelData.ip)) {
                            rootPanel.openCamerasWindow(modelData);
                        }
                    }
                    onOpenCameraList: rootPanel.openCamerasWindow(modelData)
                    onOpenWebPage: {
                        var httpPort = modelData.httpPort || (modelData.port == 8000 ? 80 : modelData.port) || 80;
                        Qt.openUrlExternally("http://" + modelData.ip + (httpPort == 80 ? "" : ":" + httpPort));
                    }
                    onEdit: rootPanel.startEditing(index)
                    onCreateView: {
                        rootWindow.restoreRecorderLayout(modelData.ip);
                        rootPanel.layoutRevision++;
                    }
                    onTogglePtz: rootPanel.toggleRecorderPtz(index)
                    onMove: rootPanel.moveRecorderOrder(index, index + offset)
                    onRemoveRequested: {
                        deleteConfirmDialog1.targetIndex = index;
                        deleteConfirmDialog1.targetIp = modelData.ip;
                        deleteConfirmDialog1.open();
                    }
                }
            }
        }

        Rectangle {
            visible: rootPanel.formVisible
            color: Theme.panel
            radius: Theme.radius
            border.color: Theme.line
            implicitHeight: form.implicitHeight + 40
            Layout.preferredWidth: 420
            Layout.maximumWidth: 420
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop

            ColumnLayout {
                id: form
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14
                enabled: !rootPanel.isDiscovering && !rootPanel.isTestingPorts

                Text {
                    text: rootPanel.editingIndex === -1 ? qsTr("LNG_S0122") : qsTr("LNG_S0123")
                    color: Theme.ink
                    font.pixelSize: Theme.headingSize
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                LabeledField {
                    id: nameField
                    label: qsTr("LNG_00097")
                    onTextChanged: rootPanel.statusMessage = ""
                }
                LabeledField {
                    id: ipField
                    label: qsTr("LNG_00096")
                    placeholderText: "192.168.1.100"
                    onTextChanged: {
                        rootPanel.statusMessage = "";
                        rootPanel.hasPortTestResult = false;
                    }
                }

                RowLayout {
                    spacing: 12
                    Layout.fillWidth: true

                    LabeledField {
                        id: userField
                        label: qsTr("LNG_00094")
                        text: "admin"
                        onTextChanged: rootPanel.statusMessage = ""
                    }
                    LabeledField {
                        id: passField
                        label: qsTr("LNG_00093")
                        echoMode: TextInput.Password
                        onTextChanged: rootPanel.statusMessage = ""
                    }
                }

                RowLayout {
                    spacing: 8
                    Layout.fillWidth: true

                    // Case-sensitive verification code (6-12 chars on current firmware); sent to the SDK as typed.
                    LabeledField {
                        id: streamKeyField
                        label: qsTr("LNG_00795")
                        echoMode: rootPanel.revealStreamKey ? TextInput.Normal : TextInput.Password
                        onTextChanged: rootPanel.statusMessage = ""
                    }
                    SettingsButton {
                        text: rootPanel.revealStreamKey ? qsTr("LNG_S0127") : qsTr("LNG_S0126")
                        toolTip: qsTr("LNG_00800")
                        Layout.alignment: Qt.AlignBottom
                        onClicked: rootPanel.revealStreamKey = !rootPanel.revealStreamKey
                    }
                }
                SettingsHint {
                    text: streamKeyField.text === "" ? qsTr("LNG_S0125") : qsTr("LNG_00807")
                }

                SettingsButton {
                    id: advancedButton
                    property bool open: false
                    text: qsTr("LNG_S0124")
                    iconName: open ? "up" : "open"
                    quiet: true
                    Layout.leftMargin: -12
                    onClicked: open = !open
                }

                ColumnLayout {
                    visible: advancedButton.open
                    spacing: 14
                    Layout.fillWidth: true

                    RowLayout {
                        spacing: 12
                        Layout.fillWidth: true

                        LabeledField {
                            id: portField
                            label: "SDK"
                            text: "8000"
                            validator: IntValidator { bottom: 1; top: 65535 }
                            onTextChanged: rootPanel.hasPortTestResult = false
                        }
                        LabeledField {
                            id: httpPortField
                            label: "HTTP"
                            text: "80"
                            validator: IntValidator { bottom: 1; top: 65535 }
                            onTextChanged: rootPanel.hasPortTestResult = false
                        }
                        LabeledField {
                            id: rtspPortField
                            label: "RTSP"
                            text: "554"
                            validator: IntValidator { bottom: 1; top: 65535 }
                            onTextChanged: rootPanel.hasPortTestResult = false
                        }
                    }

                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true

                        Text {
                            text: "RTSP Transport"
                            color: Theme.ink
                            font.pixelSize: Theme.textSize
                        }
                        ComboBox {
                            id: rtspTransportField
                            model: ["Auto (Global)", "TCP", "UDP"]
                            implicitHeight: Theme.controlHeight
                            font.pixelSize: Theme.textSize
                            Layout.fillWidth: true
                        }
                    }

                    CheckBox {
                        id: remoteRecorderCheckBox
                        text: qsTr("LNG_00569")
                        font.pixelSize: Theme.textSize
                        Layout.fillWidth: true
                        onCheckedChanged: {
                            if (checked && rtspTransportField.currentIndex === 0) {
                                rtspTransportField.currentIndex = 1;
                            }
                        }
                        ToolTip.delay: Compact.toolTipDelay
                        ToolTip.timeout: Compact.toolTipTimeout
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("LNG_00570")
                    }

                    SettingsButton {
                        text: rootPanel.isTestingPorts ? qsTr("LNG_00572") : qsTr("LNG_00571")
                        Layout.fillWidth: true
                        onClicked: rootPanel.testPorts()
                    }

                    PortResult {
                        visible: rootPanel.hasPortTestResult
                        open: rootPanel.testedSdkOpen
                        text: "SDK (" + rootPanel.testedSdkPort + "): " + (open ? qsTr("LNG_00574").arg(rootPanel.testedSdkMs) : qsTr("LNG_00575"))
                    }
                    PortResult {
                        visible: rootPanel.hasPortTestResult
                        open: rootPanel.testedRtspOpen
                        text: "RTSP (" + rootPanel.testedRtspPort + "): " + (open ? qsTr("LNG_00576").arg(rootPanel.testedRtspMs) : qsTr("LNG_00577"))
                    }
                    PortResult {
                        visible: rootPanel.hasPortTestResult
                        open: rootPanel.testedHttpOpen
                        failColor: rootPanel.testedSdkOpen ? Theme.warn : Theme.bad
                        text: "HTTP (" + rootPanel.testedHttpPort + "): " + (open ? qsTr("LNG_00578").arg(rootPanel.testedHttpMs) : qsTr("LNG_00579"))
                    }
                }

                Text {
                    text: rootPanel.statusMessage
                    color: rootPanel.statusColor
                    visible: text !== ""
                    font.pixelSize: Theme.textSize
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Flow {
                    spacing: 8
                    Layout.fillWidth: true

                    SettingsButton {
                        text: rootPanel.isDiscovering ? qsTr("LNG_00092") : (rootPanel.editingIndex === -1 ? qsTr("LNG_00091") : qsTr("LNG_00090"))
                        accent: true
                        onClicked: rootPanel.connectRecorder()
                    }
                    SettingsButton {
                        text: qsTr("LNG_00632")
                        visible: rootPanel.editingIndex !== -1
                        onClicked: rootPanel.saveEditedRecorderWithoutDiscovery()
                    }
                    SettingsButton {
                        text: qsTr("LNG_00059")
                        visible: rootPanel.recorders.length > 0
                        onClicked: rootPanel.resetFormFields()
                    }
                }
            }
        }
    }

    ConfirmDialog {
        id: deleteConfirmDialog1
        title: qsTr("LNG_00078")
        iconSource: "qrc:/images/icon-warning.svg"
        message: qsTr("LNG_00077")
        property int targetIndex: -1
        property string targetIp: ""
        
        onAccepted: {
            deleteConfirmDialog2.targetIndex = targetIndex;
            deleteConfirmDialog2.targetIp = targetIp;
            deleteConfirmDialog2.open();
        }
    }

    ConfirmDialog {
        id: deleteConfirmDialog2
        title: qsTr("LNG_00076")
        iconSource: "qrc:/images/icon-warning.svg"
        message: qsTr("LNG_00075")
        property int targetIndex: -1
        property string targetIp: ""
        
        onAccepted: {
            var delIdx = -1;
            for (var idx = 0; idx < rootPanel.recorders.length; ++idx) {
                if (rootPanel.recorders[idx] && rootPanel.recorders[idx].ip === targetIp) {
                    delIdx = idx;
                    break;
                }
            }
            if (delIdx === -1 && targetIndex >= 0 && targetIndex < rootPanel.recorders.length) {
                delIdx = targetIndex;
            }
            if (delIdx >= 0 && delIdx < rootPanel.recorders.length) {
                var deletedIp = targetIp || (rootPanel.recorders[delIdx] ? rootPanel.recorders[delIdx].ip : "");
                var deletedName = (rootPanel.recorders[delIdx] && rootPanel.recorders[delIdx].name) ? rootPanel.recorders[delIdx].name : "";

                HikvisionManager.logout(deletedIp);

                // 1. Delete all disk and memory cached thumbnails for this NVR
                ThumbnailProvider.deleteRecorderThumbnails(deletedIp);

                // 2. Unmute recorder in NvrStatusManager
                if (typeof NvrStatusManager !== "undefined" && NvrStatusManager) {
                    if (deletedName) NvrStatusManager.setRecorderMuted(deletedName, false);
                    NvrStatusManager.setRecorderMuted(deletedIp, false);
                }

                // 3. Clear playback caches for this deleted recorder
                if (typeof rootWindow !== "undefined" && rootWindow) {
                    if (rootWindow.monthAvailabilitiesCache) {
                        var mCache = Object.assign({}, rootWindow.monthAvailabilitiesCache);
                        for (var mk in mCache) {
                            if (mk.indexOf(deletedIp) !== -1) {
                                delete mCache[mk];
                            }
                        }
                        rootWindow.monthAvailabilitiesCache = mCache;
                    }
                    if (rootWindow.playbackSegmentsCache) {
                        var sCache = Object.assign({}, rootWindow.playbackSegmentsCache);
                        for (var sk in sCache) {
                            if (sk.indexOf(deletedIp) !== -1) {
                                delete sCache[sk];
                            }
                        }
                        rootWindow.playbackSegmentsCache = sCache;
                    }
                }

                // 4. Remove from active recorders list
                var arr = rootPanel.recorders.slice();
                arr.splice(delIdx, 1);
                rootPanel.recorders = arr;
                rootPanel.saveRecorders();

                // 5. Automatically remove corresponding NVR view layout(s)
                for (var j = layoutsCollectionModel.count - 1; j >= 0; --j) {
                    var l = layoutsCollectionModel.get(j);
                    var lIp = (typeof rootWindow !== "undefined" && rootWindow && rootWindow.resolveLayoutNvrIp)
                        ? rootWindow.resolveLayoutNvrIp(l)
                        : (l ? l.nvrIp : "");
                    if (l && l.isNvr && lIp === deletedIp) {
                        layoutsCollectionModel.remove(j);
                    }
                }

                // 6. Clean up any viewports in custom layouts that reference this NVR
                for (var m = 0; m < layoutsCollectionModel.count; ++m) {
                    var lay = layoutsCollectionModel.get(m);
                    if (!lay || lay.isNvr) continue;
                    for (var v = 0; v < lay.count; ++v) {
                        var vp = lay.get(v);
                        if (vp && vp.url) {
                            var u = String(vp.url);
                            if (u.indexOf("hikvision://" + deletedIp + "/") !== -1 ||
                                u.indexOf("@" + deletedIp + ":") !== -1 ||
                                u.indexOf("://" + deletedIp + ":") !== -1 ||
                                u.indexOf("@" + deletedIp + "/") !== -1 ||
                                u.indexOf("://" + deletedIp + "/") !== -1) {
                                vp.url = "";
                                vp.secondaryUrl = "";
                                vp.streamMode = 0;
                                vp.volume = 0;
                                vp.avFormatOptions = {};
                            }
                        }
                    }
                }

                // 7. Reset form fields if they match the deleted recorder
                if (rootPanel.editingIndex === delIdx || ipField.text.trim() === deletedIp) {
                    rootPanel.resetFormFields();
                }

                // 8. Flush settings to disk
                if (typeof rootWindow !== "undefined" && rootWindow && rootWindow.flushSettingsToDisk) {
                    rootWindow.flushSettingsToDisk();
                }
            }
        }
    }
}
