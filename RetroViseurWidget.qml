import QtQuick
import QtMultimedia
import Quickshell.Io
import Quickshell.Widgets
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets

PluginComponent {
    id: root

    layerNamespacePlugin: "retro-viseur"

    function asBool(v, defaultValue) {
        if (v === undefined || v === null)
            return defaultValue;
        if (typeof v === "boolean")
            return v;
        if (typeof v === "string")
            return v.toLowerCase() === "true";
        return !!v;
    }

    property bool mirrorSetting: asBool(pluginData.mirror, true)
    property int savedCameraIndex: pluginData.cameraIndex !== undefined ? pluginData.cameraIndex : 0
    property bool expanded: false

    popoutWidth: (pluginData.popupWidth || 300) * (expanded ? 1.5 : 1)
    popoutHeight: 0

    IpcHandler {
        target: "retroViseur"

        function toggle(): string {
            root.triggerPopout();
            return "RETRO_VISEUR_TOGGLED";
        }
    }

    horizontalBarPill: Component {
        DIcon {
            name: "video_camera_front"
            size: root.iconSize
            color: Theme.primary
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    verticalBarPill: Component {
        DIcon {
            name: "video_camera_front"
            size: root.iconSize
            color: Theme.primary
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }

    popoutContent: Component {
        Item {
            id: content

            property var parentPopout: null
            readonly property bool camActive: parentPopout ? parentPopout.shouldBeVisible : false
            readonly property var devices: mediaDevices.videoInputs
            property int camIndex: Math.min(root.savedCameraIndex, Math.max(0, devices.length - 1))

            implicitHeight: videoFrame.height

            onCamActiveChanged: {
                if (!camActive)
                    zoomWrap.zoomLevel = 1;
            }

            MediaDevices {
                id: mediaDevices
            }

            CaptureSession {
                camera: Camera {
                    id: cam
                    active: content.camActive && content.devices.length > 0
                    cameraDevice: content.devices.length > 0 ? content.devices[content.camIndex] : undefined
                }
                videoOutput: videoOut
            }

            ClippingRectangle {
                id: videoFrame
                width: parent.width
                height: Math.round(width * 9 / 16)
                radius: Theme.cornerRadius
                color: "black"
                border.width: 1
                border.color: Theme.outlineMedium

                Item {
                    id: zoomWrap
                    anchors.fill: parent

                    property real zoomLevel: 1
                    property real zoomFactor: 2
                    property real originX: width / 2
                    property real originY: height / 2

                    function toggleZoom(px, py) {
                        if (zoomLevel > 1) {
                            zoomLevel = 1;
                        } else {
                            originX = px;
                            originY = py;
                            zoomLevel = zoomFactor;
                        }
                    }

                    transform: Scale {
                        origin.x: zoomWrap.originX
                        origin.y: zoomWrap.originY
                        xScale: zoomWrap.zoomLevel
                        yScale: zoomWrap.zoomLevel

                        Behavior on xScale {
                            NumberAnimation {
                                duration: Theme.mediumDuration
                                easing.type: Theme.standardEasing
                            }
                        }

                        Behavior on yScale {
                            NumberAnimation {
                                duration: Theme.mediumDuration
                                easing.type: Theme.standardEasing
                            }
                        }
                    }

                    VideoOutput {
                        id: videoOut
                        anchors.fill: parent
                        fillMode: VideoOutput.PreserveAspectCrop
                        transform: Scale {
                            origin.x: videoOut.width / 2
                            xScale: root.mirrorSetting ? -1 : 1
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.spacingS
                    visible: content.devices.length === 0

                    DIcon {
                        name: "videocam_off"
                        size: Theme.iconSizeLarge
                        color: Theme.surfaceVariantText
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    StyledText {
                        text: "Aucune caméra détectée"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }

                HoverHandler {
                    id: frameHover
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    onDoubleClicked: mouse => {
                        zoomWrap.toggleZoom(mouse.x, mouse.y);
                    }
                }

                Row {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingXS
                    opacity: frameHover.hovered ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.shortDuration
                        }
                    }

                    DActionButton {
                        iconName: "flip"
                        iconSize: Theme.iconSizeSmall
                        iconColor: Theme.surfaceText
                        onClicked: {
                            if (root.pluginService)
                                root.pluginService.savePluginData(root.pluginId, "mirror", !root.mirrorSetting);
                        }
                    }

                    DActionButton {
                        iconName: "flip_camera_android"
                        iconSize: Theme.iconSizeSmall
                        iconColor: Theme.surfaceText
                        visible: content.devices.length > 1
                        onClicked: {
                            const next = (content.camIndex + 1) % content.devices.length;
                            content.camIndex = next;
                            if (root.pluginService)
                                root.pluginService.savePluginData(root.pluginId, "cameraIndex", next);
                        }
                    }
                }

                DActionButton {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: Theme.spacingS
                    iconName: root.expanded ? "close_fullscreen" : "open_in_full"
                    iconSize: Theme.iconSizeSmall
                    iconColor: Theme.surfaceText
                    opacity: frameHover.hovered ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.shortDuration
                        }
                    }

                    onClicked: {
                        root.expanded = !root.expanded;
                    }
                }
            }
        }
    }
}
