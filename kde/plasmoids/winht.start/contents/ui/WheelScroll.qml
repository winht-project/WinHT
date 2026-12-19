import QtQuick

/**
 * Faster mouse wheel scrolling for a Flickable. Qt's own step is a few lines per
 * notch and feels slow next to other programs. Kirigami's wheel handler, which
 * Plasma's own scroll areas use, filters the wheel before the Flickable sees it
 * and scrolls a set distance per notch. It is made at run time so that a Kirigami
 * without it leaves the Start menu working, as it was.
 *     WheelScroll { view: home }
 */
QtObject {
    id: boost

    required property Flickable view
    // How far one notch of the wheel scrolls, in pixels.
    property real step: 120

    Component.onCompleted: {
        try {
            const handler = Qt.createQmlObject(`
                import QtQuick
                import org.kde.kirigami as Kirigami
                Kirigami.WheelHandler {}`, boost, "WheelScroll");
            handler.target = boost.view;
            handler.verticalStepSize = boost.step;
            handler.filterMouseEvents = true;
            // The Start menu has its own keys.
            handler.keyNavigationEnabled = false;
        } catch (error) {
            console.warn("WheelScroll: no Kirigami handler:", error);
        }
    }
}
