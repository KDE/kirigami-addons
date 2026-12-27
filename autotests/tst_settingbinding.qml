// SPDX-FileCopyrightText: 2026 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.0-or-later

import QtQuick
import QtTest
import org.kde.kirigami.addons.test
import org.kde.kirigamiaddons.formcard as FormCard
import org.kde.kirigamiaddons.settings as Settings

Column {
    width: 400
    height: 400

    FormCard.FormSwitchDelegate {
        id: switchDelegate
        width: parent.width
        Settings.Setting.config: SettingsConfig
        Settings.Setting.name: "notifications"
    }

    FormCard.FormComboBoxDelegate {
        id: comboBox
        width: parent.width
        model: ["en", "de", "fr"]
        Settings.Setting.config: SettingsConfig
        Settings.Setting.name: "language"
    }

    TestCase {
        name: "SettingBinding"
        when: windowShown

        function test_switch(): void {
            SettingsConfig.notifications = false;
            compare(switchDelegate.checked, false);
            mouseClick(switchDelegate);
            compare(SettingsConfig.notifications, true);
        }

        function test_comboBox(): void {
            SettingsConfig.language = "fr";
            compare(comboBox.currentIndex, 2);
            comboBox.currentIndex = 1;
            comboBox.activated(1);
            compare(SettingsConfig.language, "de");
        }
    }
}
