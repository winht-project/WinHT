import QtQuick
import QtQuick.Effects

// A quarter of the size, as it is blurred anyway.
Item {
    id: blur
    property Item picture: null
    ShaderEffectSource {
        id: small
        anchors.fill: parent
        visible: false
        sourceItem: blur.picture
        textureSize: Qt.size(Math.max(1, Math.round(blur.width / 4)), Math.max(1, Math.round(blur.height / 4)))
    }
    MultiEffect {
        width: Math.round(blur.width / 4); height: Math.round(blur.height / 4)
        source: small
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 32
        transformOrigin: Item.TopLeft
        scale: 4
        layer.enabled: true
        layer.smooth: true
    }
}
