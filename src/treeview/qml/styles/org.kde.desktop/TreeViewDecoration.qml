//  SPDX-FileCopyrightText: 2020 Marco Martin <mart@kde.org>
//  SPDX-License-Identifier: LGPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Templates as T2
import org.kde.kitemmodels
import org.kde.qqc2desktopstyle.private as StylePrivate

RowLayout {
    id: root

    required property int index
    required property int kDescendantLevel
    required property var kDescendantHasSiblings
    required property bool kDescendantExpandable
    required property bool kDescendantExpanded
    required property T2.ItemDelegate parentDelegate
    required property KDescendantsProxyModel model

    Layout.topMargin: -parentDelegate.topPadding
    Layout.bottomMargin: -parentDelegate.bottomPadding

    Repeater {
        model: kDescendantLevel - 1
        delegate: StylePrivate.StyleItem {
            Layout.preferredWidth: controlRoot.width
            Layout.fillHeight: true
            visible: true
            elementType: "itembranchindicator"
            properties: {
                "isItem": false,
                "hasSibling": kDescendantHasSiblings[modelData]
            }
        }
    }

    Item {
        Layout.preferredWidth: styleitem.pixelMetric("treeviewindentation")
        Layout.fillHeight: true

        // Only the expander is disabled on leaves. Keep the same palette for all branch lines.
        StylePrivate.StyleItem {
            id: styleitem
            anchors.fill: parent
            control: controlRoot
            hover: controlRoot.hovered
            elementType: "itembranchindicator"
            on: kDescendantExpanded
            properties: {
                "isItem": true,
                "hasChildren": root.kDescendantExpandable,
                "hasSibling": root.kDescendantHasSiblings[root.kDescendantHasSiblings.length - 1]
            }
        }
        T2.Button {
            id: controlRoot
            anchors.fill: parent
            enabled: root.kDescendantExpandable
            onClicked: root.model.toggleChildren(root.parentDelegate.index)
        }
    }
}
