// SPDX-FileCopyrightText: 2026 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import QtQuick.Dialogs
import QtTest
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

Item {
    id: root

    width: 600
    height: 400

    readonly property url fixtureUrl: Qt.resolvedUrl("data/pathcompletion")
    readonly property string fixturePath: FormCard.FileHelper.urlToPath(fixtureUrl)

    Component {
        id: folderComponent
        FormCard.FormFolderDelegate {
            width: root.width
            label: "Folder"
        }
    }

    Component {
        id: fileComponent
        FormCard.FormFileDelegate {
            width: root.width
            label: "File"
        }
    }

    SignalSpy {
        id: acceptedSpy
        signalName: "accepted"
    }

    SignalSpy {
        id: editedSpy
        signalName: "textEdited"
    }

    TestCase {
        name: "FormPathDelegates"
        when: windowShown

        function create(component: Component, properties: var): var {
            const field = createTemporaryObject(component, root, properties);
            verify(!!field, "Component exists");
            acceptedSpy.target = field;
            editedSpy.target = field;
            acceptedSpy.clear();
            editedSpy.clear();
            return field;
        }

        function test_urlConversion_data(): list<var> {
            return ["/tmp/a#b", "/tmp/a?b", "/tmp/100%", "/tmp/a%20b", "/tmp/a b", "/tmp/é"].map(path => ({ tag: path, path: path }));
        }
        function test_urlConversion(data: var): void {
            const field = create(folderComponent, { mustExist: false });
            const input = findChild(field, "pathField");
            input.text = data.path;
            input.checkFolder();
            compare(acceptedSpy.count, 1);
            compare(FormCard.FileHelper.urlToPath(field.selectedFolder), data.path);
            compare(input.text, data.path);
        }

        function test_folderInitialValue(): void {
            let field = create(folderComponent, {});
            compare(findChild(field, "pathField").text, "");
            verify(!field.acceptableInput);

            field = create(folderComponent, { selectedFolder: root.fixtureUrl });
            compare(findChild(field, "pathField").text, root.fixturePath);
            verify(field.acceptableInput);
            field.selectedFolder = "";
            compare(findChild(field, "pathField").text, "");

            field = create(folderComponent, { currentFolder: root.fixtureUrl });
            compare(findChild(field, "pathField").text, root.fixturePath);
            compare(field.selectedFolder, root.fixtureUrl);
            field.currentFolder = Qt.resolvedUrl("data");
            compare(field.selectedFolder, field.currentFolder);
            compare(acceptedSpy.count, 0);
        }

        function test_currentFolderKeepsSelection(): void {
            const field = create(folderComponent, { selectedFolder: root.fixtureUrl, currentFolder: Qt.resolvedUrl("data") });
            compare(findChild(field, "pathField").text, root.fixturePath);
            field.currentFolder = Qt.resolvedUrl(".");
            compare(field.selectedFolder, root.fixtureUrl);
        }

        function test_mustExist_data(): list<var> {
            return [
                { tag: "existing", mustExist: true, path: root.fixturePath, valid: true },
                { tag: "missing", mustExist: true, path: root.fixturePath + "/new/sub", valid: false },
                { tag: "create", mustExist: false, path: root.fixturePath + "/new/sub", valid: true },
                { tag: "file", mustExist: false, path: root.fixturePath + "/alpha-file.txt", valid: false },
                { tag: "relative", mustExist: false, path: "new", valid: false }
            ];
        }
        function test_mustExist(data: var): void {
            const field = create(folderComponent, { mustExist: data.mustExist });
            const input = findChild(field, "pathField");
            input.text = data.path;
            compare(field.acceptableInput, data.valid);
            input.checkFolder();
            compare(acceptedSpy.count, data.valid ? 1 : 0);
            compare(input.errorText.length === 0, data.valid);
        }

        function test_edit_data(): list<var> {
            return [{ tag: "folder", component: folderComponent }, { tag: "file", component: fileComponent }];
        }
        function test_edit(data: var): void {
            const field = create(data.component, {});
            const input = findChild(field, "pathField");
            input.forceActiveFocus();
            keyClick("x");
            compare(input.text, "x");
            compare(field.path, "x");
            compare(editedSpy.count, 1);
            verify(!field.acceptableInput);
        }

        function test_clearFolder(): void {
            const field = create(folderComponent, { selectedFolder: root.fixtureUrl });
            const input = findChild(field, "pathField");
            input.text = "";
            input.checkFolder();
            compare(field.selectedFolder.toString(), "");
            compare(acceptedSpy.count, 0);
        }

        function test_statusMessage_data(): list<var> {
            return test_edit_data();
        }
        function test_statusMessage(data: var): void {
            const field = create(data.component, { status: Kirigami.MessageType.Warning });
            const input = findChild(field, "pathField");
            const message = findChild(field, "statusMessage");
            verify(!!message, "Object exists");
            verify(!message.visible);
            input.text = "missing";
            input.editingFinished();
            verify(message.visible);
            compare(message.type, Kirigami.MessageType.Error);
            field.statusMessage = "Custom";
            compare(message.text, "Custom");
            compare(message.type, Kirigami.MessageType.Warning);
        }

        function test_homeFolder(): void {
            const home = FormCard.FileHelper.urlToPath(StandardPaths.writableLocation(StandardPaths.HomeLocation));
            const folder = create(folderComponent, { mustExist: false });
            const folderInput = findChild(folder, "pathField");
            folderInput.text = "~/missing-folder";
            verify(folder.acceptableInput);
            folderInput.checkFolder();
            compare(FormCard.FileHelper.urlToPath(folder.selectedFolder), home + "/missing-folder");
            compare(folder.path, home + "/missing-folder");

            const file = create(fileComponent, { fileMode: FileDialog.SaveFile });
            const fileInput = findChild(file, "pathField");
            fileInput.text = "~/missing-file.txt";
            fileInput.checkFile();
            compare(FormCard.FileHelper.urlToPath(file.selectedFile), home + "/missing-file.txt");
        }

        function test_remoteUrl_data(): list<var> {
            return [
                { tag: "open", mode: FileDialog.OpenFile, url: "https://example.org/a%20b.ics?x=1#y", allow: true, valid: true },
                { tag: "save", mode: FileDialog.SaveFile, url: "https://example.org/a.ics", allow: true, valid: true },
                { tag: "disabled", mode: FileDialog.SaveFile, url: "https://example.org/a.ics", allow: false, valid: false },
                { tag: "incomplete", mode: FileDialog.SaveFile, url: "https://", allow: true, valid: false }
            ];
        }
        function test_remoteUrl(data: var): void {
            const field = create(fileComponent, { fileMode: data.mode, allowRemoteUrls: data.allow });
            const input = findChild(field, "pathField");
            input.text = data.url;
            compare(field.acceptableInput, data.valid);
            input.checkFile();
            compare(acceptedSpy.count, data.valid ? 1 : 0);
            if (data.valid) {
                const expected = Qt.url(data.url);
                compare(field.selectedFile, expected);
            }
        }

        function test_parentFolder_data(): list<var> {
            return [
                { tag: "required", mustExist: true, path: "/missing/a.txt", valid: false },
                { tag: "optional", mustExist: false, path: "/missing/a.txt", valid: true },
                { tag: "no-name", mustExist: false, path: "/missing/", valid: false },
                { tag: "folder", mustExist: false, path: root.fixturePath, valid: false }
            ];
        }
        function test_parentFolder(data: var): void {
            const field = create(fileComponent, { fileMode: FileDialog.SaveFile, parentFolderMustExist: data.mustExist });
            findChild(field, "pathField").text = data.path;
            compare(field.acceptableInput, data.valid);
        }

        function test_file(): void {
            const file = Qt.resolvedUrl("data/pathcompletion/alpha-file.txt");
            let field = create(fileComponent, { selectedFile: file });
            compare(findChild(field, "pathField").text, root.fixturePath + "/alpha-file.txt");
            verify(field.acceptableInput);

            field = create(fileComponent, { fileMode: FileDialog.SaveFile, currentFolder: root.fixtureUrl });
            const input = findChild(field, "pathField");
            compare(input.text, root.fixturePath);
            verify(!field.acceptableInput);
            input.text = root.fixturePath + "/new#1.txt";
            verify(field.acceptableInput);
            input.checkFile();
            compare(acceptedSpy.count, 1);
            compare(FormCard.FileHelper.urlToPath(field.selectedFile), root.fixturePath + "/new#1.txt");
            compare(input.text, root.fixturePath + "/new#1.txt");
        }
    }
}
