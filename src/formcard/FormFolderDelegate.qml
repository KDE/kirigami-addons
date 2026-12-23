// SPDX-FileCopyrightText: 2024 Tomasz Bojczuk <seelook@gmail.com>
// SPDX-FileCopyrightText: 2025 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.1-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import org.kde.kirigamiaddons.private
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

import './private' as Private

/*!
   \qmltype FormFolderDelegate
   \inqmlmodule org.kde.kirigamiaddons.formcard
   \brief A Form delegate that let the user select a folder.

   \qml
   FormCard.FormHeader {
       title: "Information"
   }

   FormCard.FormCard {
       FormCard.FormFolderDelegate {
           label: "Important document"
           currentFolder: StandardPaths.standardLocations(StandardPaths.DocumentsLocation)[0]
       }
   }
   \endqml

   \since 1.9.0
 */
AbstractFormDelegate {
    id: root

    /*!
       \brief A label containing primary text that appears next to the selected folder or folder name.
     */
    required property string label

    /*!
       \brief A label containing secondary text that appears under the
       inherited text property.

       This provides additional information shown in a faint gray color.

       \default ""
       \since 1.12.0
     */
    property string description: ""

    /*!
       \qmlproperty string acceptLabel
       \brief The \l {FolderDialog::acceptLabel} {acceptLabel} of the folder dialog.
     */
    property alias acceptLabel: folderDialog.acceptLabel

    /*!
       \qmlproperty string rejectLabel
       \brief The \l {FolderDialog::rejectLabel} {rejectLabel} of the folder dialog.
     */
    property alias rejectLabel: folderDialog.rejectLabel

    /*!
       \brief The folder in which the folder dialog is opened.

       It is also used as initial value when selectedFolder is not set.
     */
    property url currentFolder

    /*!
       \qmlproperty flags options
       \brief The \l {FolderDialog::options} {options} of the folder dialog.
     */
    property alias options: folderDialog.options

    /*!
       \brief The selected folder.

       Set this property to change the path displayed. It is updated when the
       user selects a valid folder, or clears the path.
     */
    property url selectedFolder

    /*!
       \brief Whether the selected folder must already exist.

       Set this to false to also accept the absolute path of a folder which
       will be created later. The delegate does not create the folder.

       \default true
       \since 1.17.0
     */
    property bool mustExist: true

    /*!
       \qmlproperty var status
       \brief This property holds the type of the statusMessage.

       Accepted values:
       \value Kirigami.MessageType.Information (blue color)
       \value Kirigami.MessageType.Positive (green color)
       \value Kirigami.MessageType.Warning (orange color)
       \value Kirigami.MessageType.Error (red color)

       \default Kirigami.MessageType.Information
       \since 1.17.0
     */
    property var status: Kirigami.MessageType.Information

    /*!
       \brief This property holds the current status message.

       When set, it replaces the built-in error shown for an invalid path.

       \default ""
       \since 1.17.0
     */
    property string statusMessage: ""

    /*!
       \qmlproperty string path
       \brief The text currently entered, which might not be a valid path.

       \sa acceptableInput
       \since 1.17.0
     */
    readonly property alias path: textField.text

    /*!
       \brief Whether the path currently entered is valid.

       This is updated while the user is typing, before accepted() is emitted.

       \since 1.17.0
     */
    readonly property bool acceptableInput: textField.isAcceptable(textField.text)

    /*!
       \brief This signal is emitted whenever the user edits the path.

       \since 1.17.0
     */
    signal textEdited();

    /*!
       \brief This signal is emitted when a valid folder is selected
     */
    signal accepted();

    property bool _completed: false
    property bool _usesCurrentFolder: false

    function _useCurrentFolder(): void {
        _usesCurrentFolder = true;
        FormFieldHelper.setPropertyValue(root, "selectedFolder", currentFolder);
    }

    function _updateText(): void {
        textField.errorText = "";
        textField.text = FormCard.FileHelper.urlToPath(selectedFolder);
    }

    onSelectedFolderChanged: if (_completed) {
        _usesCurrentFolder = selectedFolder.toString() === currentFolder.toString();
        _updateText();
    }
    onCurrentFolderChanged: if (_completed && (_usesCurrentFolder || selectedFolder.toString() === currentFolder.toString())) {
        _useCurrentFolder();
    }
    Component.onCompleted: {
        if (selectedFolder.toString().length === 0 && currentFolder.toString().length > 0) {
            _useCurrentFolder();
        }
        _updateText();
        _completed = true;
    }

    onActiveFocusChanged: { // propagate focus to the text field
        if (activeFocus && !Kirigami.Settings.isMobile) {
            textField.forceActiveFocus();
        }
    }

    onClicked: if (Kirigami.Settings.isMobile) {
        folderDialog.open();
    } else {
        textField.forceActiveFocus()
    }
    background.visible: Kirigami.Settings.isMobile
    Accessible.role: Accessible.EditableText

    contentItem: RowLayout {
        spacing: 0

        Kirigami.Icon {
            visible: root.icon.name !== ""
            source: root.icon.name
            color: root.icon.color
            Layout.rightMargin: (root.icon.name !== "") ? Private.FormCardUnits.horizontalSpacing : 0
            implicitWidth: (root.icon.name !== "") ? Kirigami.Units.iconSizes.smallMedium : 0
            implicitHeight: (root.icon.name !== "") ? Kirigami.Units.iconSizes.smallMedium : 0
        }

        ColumnLayout {
            spacing: Private.FormCardUnits.verticalSpacing

            Controls.Label {
                Layout.fillWidth: true
                text: label
                elide: Text.ElideRight
                color: root.enabled ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
                wrapMode: Text.Wrap
                maximumLineCount: 2
                Accessible.ignored: true
            }

            RowLayout {
                id: innerRow

                spacing: Kirigami.Units.smallSpacing
                visible: !Kirigami.Settings.isMobile

                Layout.fillWidth: true

                Controls.TextField {
                    id: textField
                    objectName: "pathField"

                    property string errorText: ""

                    function isAcceptable(path: string): bool {
                        return FormCard.FileHelper.isAbsolutePath(path)
                            && (FormCard.FileHelper.folderExists(path) || (!root.mustExist && !FormCard.FileHelper.fileExists(path)));
                    }

                    function checkFolder(): void {
                        if (textField.text.length === 0) {
                            errorText = "";
                            FormFieldHelper.setPropertyValue(root, "selectedFolder", "");
                            return;
                        }

                        if (isAcceptable(textField.text)) {
                            errorText = "";
                            FormFieldHelper.setPropertyValue(root, "selectedFolder", FormCard.FileHelper.pathToUrl(textField.text));
                            root.accepted();
                        } else if (!pathCompletion.popupVisible) {
                            errorText = root.mustExist
                                ? I18n.i18nc("@info:status", "The folder doesn't exist.")
                                : I18n.i18nc("@info:status", "The path isn't a valid folder.");
                        }
                    }

                    activeFocusOnTab: false

                    onEditingFinished: if (!pathCompletion.popupVisible) {
                        checkFolder();
                    }

                    onTextEdited: {
                        root._usesCurrentFolder = false;
                        if (text.length > 0) {
                            pathCompletion.updateSuggestions();
                        } else {
                            pathCompletion.closePopup();
                        }
                        root.textEdited();
                    }

                    onAccepted: if (!pathCompletion.popupVisible) {
                        checkFolder();
                    } else if (pathCompletion.hintCount) {
                        pathCompletion.selectFirstSuggestion(false);
                        checkFolder();
                    } else {
                        pathCompletion.closePopup();
                        checkFolder();
                    }

                    Keys.onDownPressed: pathCompletion.focusNextSuggestion()
                    Keys.onTabPressed: (event) => {
                        if (pathCompletion.popupVisible) {
                            if (pathCompletion.hintCount) {
                                pathCompletion.selectFirstSuggestion(false);
                                checkFolder();
                            }
                        } else {
                            event.accepted = false;
                        }
                    }

                    Accessible.name: root.label
                    Layout.fillWidth: true
                }

                Controls.Button {
                    icon.name: "document-open-folder-symbolic"
                    display: Controls.Button.IconOnly
                    text: I18n.i18nc("@action:button", "Select folder")
                    onClicked: folderDialog.open()
                }
            }

            Controls.Label {
                visible: Kirigami.Settings.isMobile
                text: textField.text.length > 0 ? textField.text : I18n.i18nc("@info:placeholderwrapMode", "No folder selected")
                color: Kirigami.Theme.disabledTextColor
                wrapMode: Text.Wrap
            }

            Private.FormInlineMessage {
                id: formErrorHandler
                objectName: "statusMessage"

                visible: text.length > 0
                Layout.topMargin: visible ? Kirigami.Units.smallSpacing : 0
                Layout.fillWidth: true
                text: root.statusMessage || textField.errorText
                type: root.statusMessage ? root.status : Kirigami.MessageType.Error
            }

            Controls.Label {
                id: internalDescriptionItem

                Layout.fillWidth: true
                text: root.description
                color: Kirigami.Theme.disabledTextColor
                visible: root.description !== ""
                wrapMode: Text.Wrap
            }
        }

        FormArrow {
            id: formArrow

            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            direction: Qt.RightArrow
            visible: root.background.visible
        }
    }

    FolderDialog {
        id: folderDialog

        Binding on currentFolder {
            when: root.currentFolder.toString().length > 0
            value: root.currentFolder
        }

        onAccepted: {
            textField.text = FormCard.FileHelper.urlToPath(selectedFolder);
            textField.checkFolder();
        }
    }

    Private.FormPathCompletion {
        id: pathCompletion

        textField: textField
    }
}
