import QtQuick
import Quickshell
import Quickshell.Wayland

// Platform split: layer-shell on Wayland and a non-focusable panel on X11.
Scope {
    id: root

    required property var modelData

    LazyLoader {
        active: Backend.isWayland

        PanelWindow {
            id: sidebarWindow

            screen: root.modelData
            visible: Backend.sidebarVisible

            anchors {
                left: true
                top: true
                bottom: true
            }

            implicitWidth: Theme.sidebarWidth + 6
            color: "transparent"

            LazyLoader {
                active: Backend.isWayland

                IdleInhibitor {
                    enabled: Backend.caffeineActive
                    window: sidebarWindow
                }
            }

            SidebarBody {
                hostWindow: sidebarWindow
                screen: sidebarWindow.screen
            }
        }
    }


    LazyLoader {
        active: !Backend.isWayland

        X11Sidebar {
            screen: root.modelData
        }
    }
}
