import QtQuick
import QtQuick.Controls as QQC2
import org.kde.plasma.core as PlasmaCore
import "../theme"

// The single menu window of the bar (only one menu is open at a time, like macOS).
// Submenus drill down inside the same window (docs/DESIGN.md §13, decision 1).
PlasmaCore.Dialog {
    id: popup

    property Item button: null           // bar item the menu belongs to
    property string service: ""
    property string menuPath: ""
    property double closedAt: 0
    property int generation: 0           // bumps on every open/switch; guards deferred clears

    type: PlasmaCore.Dialog.AppletPopup
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint
    visualParent: button

    function openFor(btn, svc, path) {
        if (visible && button === btn) {
            close();
            return;
        }
        // The press on the bar item first deactivates (and so hides) the open menu; without
        // this guard the same click would open it again right away.
        if (!visible && button === btn && Date.now() - closedAt < 300)
            return;

        ++generation;
        const switching = visible;
        const props = { service: svc, menuPath: path, parentId: 0, popup: popup };
        button = btn;
        service = svc;
        menuPath = path;

        let page;
        if (switching) {
            // Moving to another bar item while a menu is open (macOS behavior): keep the window
            // and its current size until the new items arrive, so nothing shrinks or flickers.
            const current = stack.currentItem;
            props.placeholderWidth = current ? current.implicitWidth : 0;
            props.placeholderHeight = current ? current.implicitHeight : 0;
            stack.clear(QQC2.StackView.Immediate);
            page = stack.push(pageComponent, props, QQC2.StackView.Immediate);
            page.forceActiveFocus();
            return;
        }

        stack.clear(QQC2.StackView.Immediate);
        page = stack.push(pageComponent, props, QQC2.StackView.Immediate);
        // Show once the items arrived, so the window never opens empty and then jumps.
        if (page.isReady)
            show();
        else {
            page.ready.connect(show);
            showFallback.restart();
        }
    }

    // Native extras (battery, Wi-Fi …): show a dropdown component instead of an app menu.
    function openContent(btn, component, props) {
        if (visible && button === btn) {
            close();
            return;
        }
        if (!visible && button === btn && Date.now() - closedAt < 300)
            return;

        ++generation;
        button = btn;
        service = "";
        menuPath = "";
        stack.clear(QQC2.StackView.Immediate);
        const page = stack.push(component, Object.assign({ popup: popup }, props || {}), QQC2.StackView.Immediate);
        if (visible)
            page.forceActiveFocus();
        else
            Qt.callLater(show);   // let the page's layouts settle first
    }

    function show() {
        showFallback.stop();
        if (visible || !stack.currentItem)
            return;
        visible = true;
        requestActivate();
        stack.currentItem.forceActiveFocus();
    }

    function close() {
        visible = false;
    }

    // Close and drop the pages right away (their data source is about to go away).
    function dismissNow() {
        visible = false;
        ++generation;
        stack.clear(QQC2.StackView.Immediate);
    }

    function pushSubmenu(id, title) {
        const page = stack.push(pageComponent, { service: service, menuPath: menuPath, parentId: id,
                                                 title: title, popup: popup });
        page.forceActiveFocus();
    }

    function back() {
        if (stack.depth > 1) {
            stack.pop();
            stack.currentItem.forceActiveFocus();
        } else {
            close();
        }
    }

    onVisibleChanged: if (!visible) {
        closedAt = Date.now();
        showFallback.stop();
        // Clear after the window is really hidden: an empty mainItem on a visible
        // Dialog logs "trying to show an empty dialog".
        Qt.callLater(clearPages, generation);
    }

    function clearPages(gen) {
        if (!visible && gen === generation)   // not reopened in the meantime
            stack.clear(QQC2.StackView.Immediate);   // destroys pages → "closed" events
    }

    // Dialog's default property is mainItem, so helper objects are held in properties.
    property Timer showFallback: Timer {   // apps that never answer GetLayout still get a (placeholder) menu
        interval: 400
        onTriggered: popup.show()
    }
    property Component pageComponent: Component {
        MenuPage {}
    }

    mainItem: FocusScope {
        width: stack.currentItem ? stack.currentItem.implicitWidth : 0
        height: stack.currentItem ? stack.currentItem.implicitHeight : 0

        QQC2.StackView {
            id: stack
            anchors.fill: parent
            clip: true

            pushEnter: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "x"; from: stack.width * 0.3; to: 0; duration: Tokens.page; easing.type: Easing.OutQuint }
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.page; easing.type: Easing.OutQuint }
                }
            }
            pushExit: Transition {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Tokens.normal; easing.type: Easing.OutCubic }
            }
            popEnter: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "x"; from: -stack.width * 0.3; to: 0; duration: Tokens.page; easing.type: Easing.OutQuint }
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.page; easing.type: Easing.OutQuint }
                }
            }
            popExit: Transition {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Tokens.normal; easing.type: Easing.OutCubic }
            }
        }
    }
}
