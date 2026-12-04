// SPDX-FileCopyrightText: 2024 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.1-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigamiaddons.private
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard


/*!
   \qmltype FormCardDialog
   \inqmlmodule org.kde.kirigamiaddons.formcard.templates
   \brief A dialog designed to use FormCard delegates as its content.

   \qml
   import org.kde.kirigamiaddons.formcard as FormCard
   import QtQuick.Controls

   FormCard.FormCardDialog {
       title: "Add Thingy"
       autoSeparators: true

       standardButtons: Dialog.Ok | Dialog.Cancel
       FormCard.FormTextFieldDelegate {
           label: i18nc("@label:textbox Notebook name", "Name:")
       }

       FormCard.FormButtonDelegate {
           text: i18nc("@action:button", "Color")
           icon.name: "color-picker"
       }

       FormCard.FormButtonDelegate {
           text: i18nc("@action:button", "Icon")
           icon.name: "preferences-desktop-emoticons"
       }
   }
   \endqml

   \image formcarddialog.png

   \since 1.1.0
 */
QQC2.Dialog {
    id: root

    default property alias content: columnLayout.data

    /*!
       \brief Whether to insert a FormDelegateSeparator between visible delegates.

       This also works for delegates created by a Repeater. Do not add explicit
       separators when this property is enabled.

       \default false
       \since 1.16.0
     */
    property bool autoSeparators: false

    readonly property list<Item> _visibleDelegates: columnLayout.visibleChildren.filter(child => child.height !== 0)

    /*! \internal \brief Horizontal padding used by the dialog heading and buttons. */
    property real _horizontalContentPadding: 0

    /*! \internal \brief Vertical padding used by the dialog heading and buttons. */
    property real _verticalContentPadding: 0

    /*! \internal \brief The font used for the dialog title. */
    property alias _titleFont: heading.font

    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    z: Kirigami.OverlayZStacking.z

    parent: QQC2.Overlay.overlay ?? applicationWindow().overlay

    implicitWidth: if (parent.width > 576) {
        return Math.min(parent.width - Kirigami.Units.gridUnit * 2, Math.max(Kirigami.Units.gridUnit * 20, header.implicitWidth))
    } else {
        return parent.width - Kirigami.Units.gridUnit * 2;
    }

    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             contentHeight + topPadding + bottomPadding
                             + (implicitHeaderHeight > 0 ? implicitHeaderHeight + spacing : 0)
                             + (implicitFooterHeight > 0 ? implicitFooterHeight + spacing : 0))

    modal: true
    focus: true

    padding: 0

    header: RowLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            id: heading
            text: root.title
            elide: QQC2.Label.ElideRight
            leftPadding: root._horizontalContentPadding
            rightPadding: root._horizontalContentPadding
            topPadding: root._verticalContentPadding
            bottomPadding: root._verticalContentPadding

            Layout.fillWidth: true
        }

        QQC2.ToolButton {
            id: closeButton

            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: root._horizontalContentPadding
            Layout.topMargin: root._horizontalContentPadding
            Layout.bottomMargin: root._verticalContentPadding

            icon.name: hovered ? "window-close" : "window-close-symbolic"
            text: I18n.i18nc("@action:button close dialog", "Close")
            display: QQC2.AbstractButton.IconOnly
            visible: root.standardButtons & QQC2.Dialog.Cancel
            enabled: visible && root.standardButton(QQC2.Dialog.Cancel).enabled

            onClicked: root.reject()
        }
    }

    // The content scrolls when the dialog is taller than its parent, instead of going under the footer.
    contentItem: Item {
        implicitWidth: scrollView.implicitWidth
        implicitHeight: scrollView.implicitHeight

        QQC2.ScrollView {
            id: scrollView

            anchors.fill: parent

            implicitWidth: columnLayout.implicitWidth
            implicitHeight: columnLayout.implicitHeight
            contentWidth: availableWidth
            clip: true
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            Connections {
                target: scrollView.Window.window

                function onActiveFocusItemChanged(): void {
                    const item = target.activeFocusItem;
                    let ancestor = item?.parent;
                    while (ancestor && ancestor !== columnLayout) {
                        ancestor = ancestor.parent;
                    }
                    if (!ancestor) {
                        return;
                    }

                    const flickable = scrollView.contentItem;
                    const top = item.mapToItem(flickable, 0, 0).y;
                    const bottom = top + item.height;
                    if (top < 0 || item.height > flickable.height) {
                        flickable.contentY += top;
                    } else if (bottom > flickable.height) {
                        flickable.contentY += bottom - flickable.height;
                    }
                }
            }

            // Single child of the ScrollView, so it still computes the content size.
            Item {
                implicitWidth: columnLayout.implicitWidth
                implicitHeight: columnLayout.implicitHeight
                width: scrollView.availableWidth
                // At least the height of the dialog, for the items that fill it.
                height: Math.max(implicitHeight, scrollView.availableHeight)

                ColumnLayout {
                    id: columnLayout

                    anchors.fill: parent
                    spacing: root.autoSeparators && separatorRepeater.count > 0 ? separatorRepeater.itemAt(0).implicitHeight : 0
                }

                // Outside of the ColumnLayout, so the separators aren't laid out as delegates.
                Repeater {
                    id: separatorRepeater

                    model: root.autoSeparators ? Math.max(0, root._visibleDelegates.length - 1) : 0

                    FormCard.FormDelegateSeparator {
                        required property int index

                        objectName: "automaticSeparator"

                        above: root._visibleDelegates[index] ?? null
                        below: root._visibleDelegates[index + 1] ?? null
                        hMargins: Kirigami.Units.largeSpacing

                        x: columnLayout.x + hMargins
                        width: Math.max(0, columnLayout.width - 2 * hMargins)
                        height: implicitHeight
                        y: above ? columnLayout.y + above.y + above.height + (columnLayout.spacing - height) / 2 : 0
                    }
                }
            }
        }

        // Overlaid on the edges, so showing them doesn't move the content.
        Kirigami.Separator {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            visible: scrollView.QQC2.ScrollBar.vertical.size < 1
        }

        Kirigami.Separator {
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
            }
            visible: scrollView.QQC2.ScrollBar.vertical.size < 1
        }
    }

    footer: QQC2.DialogButtonBox {
        leftPadding: root._horizontalContentPadding
        rightPadding: root._horizontalContentPadding
        bottomPadding: root._verticalContentPadding
        topPadding: root._verticalContentPadding
        spacing: Kirigami.Units.mediumSpacing

        standardButtons: root.standardButtons
        visible: count > 0
    }
}
