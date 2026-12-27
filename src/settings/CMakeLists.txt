# SPDX-FileCopyrightText: 2023 Carl Schwan <carl@carlschwan.eu>
# SPDX-License-Identifier: BSD-2-Clause

add_subdirectory(private)

ecm_add_qml_module(settingsplugin
    URI "org.kde.kirigamiaddons.settings"
    VERSION 1.0
    GENERATE_PLUGIN_SOURCE
    DEPENDENCIES org.kde.kirigamiaddons.private "org.kde.kirigamiaddons.settings.private"
)

ecm_generate_qdoc(settingsplugin kirigamiaddonssettings.qdocconf)

ecm_target_qml_sources(settingsplugin SOURCES
    SettingAction.qml # deprecated
    CategorizedSettings.qml # deprecated

    ConfigurationView.qml
    ConfigurationModule.qml
    SpellcheckingConfigurationModule.qml
    ShortcutsConfigurationModule.qml
)

target_sources(settingsplugin PRIVATE
    setting.cpp
    setting.h
)

target_link_libraries(settingsplugin PRIVATE
    Qt6::Quick
    Qt6::Qml
    KF6::ConfigCore
)

ecm_finalize_qml_module(settingsplugin DESTINATION ${KDE_INSTALL_QMLDIR} EXPORT KirigamiAddonsTargets)
