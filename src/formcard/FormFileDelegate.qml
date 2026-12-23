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
   \qmltype FormFileDelegate
   \inqmlmodule org.kde.kirigamiaddons.formcard
   \brief A Form delegate that let the user select a file.

   \qml
   FormCard.FormHeader {
       title: "Information"
   }

   FormCard.FormCard {
       FormCard.FormFileDelegate {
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
       \brief A label containing primary text that appears next to the selected file or folder name.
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
       \brief The \l {FileDialog::acceptLabel} {acceptLabel} of the file dialog.
     */
    property alias acceptLabel: fileDialog.acceptLabel

    /*!
       \qmlproperty string rejectLabel
       \brief The \l {FileDialog::rejectLabel} {rejectLabel} of the file dialog.
     */
    property alias rejectLabel: fileDialog.rejectLabel

    /*!
       \brief The folder in which the file dialog is opened.

       It is also displayed as initial path when selectedFile is not set.
     */
    property url currentFolder

    /*!
       \qmlproperty string defaultSuffix
       \brief The \l {FileDialog::defaultSuffix} {defaultSuffix} of the file dialog.
     */
    property alias defaultSuffix: fileDialog.defaultSuffix

    /*!
       \qmlproperty enumeration fileMode
       \brief The \l {FileDialog::fileMode} {fileMode} of the file dialog.
     */
    property alias fileMode: fileDialog.fileMode

    /*!
       \qmlproperty list<string> nameFilters
       \brief The \l {FileDialog::nameFilters} {nameFilters} of the file dialog.
     */
    property alias nameFilters: fileDialog.nameFilters

    /*!
       \qmlproperty flags options
       \brief The \l {FileDialog::options} {options} of the file dialog.
     */
    property alias options: fileDialog.options

    /*!
       \brief The selected file.

       Set this property to change the path displayed. It is updated when the
       user selects a valid file.
     */
    property url selectedFile

    /*!
       \brief Whether the URL of a remote file can also be entered.

       Only the syntax of the URL is checked, not whether the file exists.

       \default false
       \since 1.17.0
     */
    property bool allowRemoteUrls: false

    /*!
       \brief Whether the parent folder of the file must already exist.

       Set this to false to also accept a file in a folder which will be
       created later. The delegate does not create the folder. This is only
       used when fileMode is FileDialog.SaveFile.

       \default true
       \since 1.17.0
     */
    property bool parentFolderMustExist: true

    /*!
       \qmlproperty list<url> selectedFiles
       \brief The \l {FileDialog::selectedFiles} {selectedFiles} of the file dialog.

       \note In case, {FileDialog::OpenFiles} is set, only the first url will be displayed.
     */
    property alias selectedFiles: fileDialog.selectedFiles

    /*!
       \qmlproperty var selectedNameFilter
       \brief The \l {FileDialog::selectedNameFilter} {selectedNameFilter} of the file dialog.
     */
    readonly property alias selectedNameFilter: fileDialog.selectedNameFilter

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
       \brief This signal is emitted when a valid file is selected
     */
    signal accepted();

    property bool _completed: false
    property bool _usesCurrentFolder: true

    function _updateText(): void {
        const hasFile = selectedFile.toString().length > 0;
        if (hasFile || _usesCurrentFolder) {
            textField.errorText = "";
            textField.text = FormCard.FileHelper.urlToPath(hasFile ? selectedFile : currentFolder);
        }
    }

    function _updateDialog(): void {
        const path = FormCard.FileHelper.urlToPath(selectedFile);
        const isLocal = path.length > 0 && !FormCard.FileHelper.isRemoteUrl(path);
        if (isLocal && selectedFile.toString() !== fileDialog.selectedFile.toString()
            && (fileMode === FileDialog.SaveFile || FormCard.FileHelper.fileExists(path))) {
            fileDialog.selectedFile = selectedFile;
        }
    }

    onSelectedFileChanged: if (_completed) {
        _usesCurrentFolder = false;
        textField.errorText = "";
        textField.text = FormCard.FileHelper.urlToPath(selectedFile);
        _updateDialog();
    }
    onCurrentFolderChanged: if (_completed) {
        _updateText();
    }
    Component.onCompleted: {
        _updateText();
        _updateDialog();
        _completed = true;
    }

    onActiveFocusChanged: { // propagate focus to the text field
        if (activeFocus && !Kirigami.Settings.isMobile) {
            textField.forceActiveFocus();
        }
    }

    onClicked: if (Kirigami.Settings.isMobile) {
        fileDialog.open();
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
                        if (FormCard.FileHelper.isRemoteUrl(path)) {
                            return root.allowRemoteUrls;
                        }
                        if (!FormCard.FileHelper.isAbsolutePath(path)) {
                            return false;
                        }
                        if (root.fileMode !== FileDialog.SaveFile) {
                            return FormCard.FileHelper.fileExists(path);
                        }
                        return !path.endsWith("/") && !FormCard.FileHelper.folderExists(path)
                            && (!root.parentFolderMustExist || FormCard.FileHelper.parentDirectoryExists(path));
                    }

                    function checkFile(): void {
                        if (textField.text.length === 0) {
                            errorText = "";
                            return;
                        }

                        if (isAcceptable(textField.text)) {
                            errorText = "";
                            FormFieldHelper.setPropertyValue(root, "selectedFile", FormCard.FileHelper.pathToUrl(textField.text));
                            root.accepted();
                        } else if (!pathCompletion.popupVisible) {
                            if (root.fileMode !== FileDialog.SaveFile) {
                                errorText = I18n.i18nc("@info:status", "The file doesn't exist.");
                            } else if (FormCard.FileHelper.folderExists(textField.text)) {
                                errorText = I18n.i18nc("@info:status", "The path is a folder.");
                            } else {
                                errorText = I18n.i18nc("@info:status", "The path doesn't exist.");
                            }
                        }
                    }

                    activeFocusOnTab: false

                    onAccepted: if (!pathCompletion.popupVisible) {
                        checkFile();
                    } else if (pathCompletion.hintCount) {
                        pathCompletion.selectFirstSuggestion(false);
                        checkFile();
                    } else {
                        pathCompletion.closePopup();
                        checkFile();
                    }

                    onEditingFinished: if (!pathCompletion.popupVisible) {
                        checkFile();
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

                    Keys.onDownPressed: pathCompletion.focusNextSuggestion()
                    Keys.onTabPressed: (event) => {
                        if (pathCompletion.popupVisible) {
                            if (pathCompletion.hintCount) {
                                pathCompletion.selectFirstSuggestion(true);
                                checkFile();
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
                    text: I18n.i18nc("@action:button", "Select file")
                    onClicked: fileDialog.open()
                }
            }

            Controls.Label {
                visible: Kirigami.Settings.isMobile
                text: textField.text.length > 0 ? textField.text : I18n.i18nc("@info:placeholderwrapMode", "No file selected")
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

    FileDialog {
        id: fileDialog

        Binding on currentFolder {
            when: root.currentFolder.toString().length > 0
            value: root.currentFolder
        }

        onAccepted: {
            textField.text = FormCard.FileHelper.urlToPath(selectedFile);
            textField.checkFile();
        }
        nameFilters: ["*"]
    }

    Private.FormPathCompletion {
        id: pathCompletion

        textField: textField
        includeFiles: true
        nameFilters: fileDialog.nameFilters
        onSuggestionClicked: (isFolder) => {
            if (isFolder) {
                textField.checkFile();
            }
        }
    }
}
