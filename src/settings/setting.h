// SPDX-FileCopyrightText: 2026 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.1-or-later

#pragma once

#include <QMetaProperty>
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

#include <KCoreConfigSkeleton>

struct KCoreConfigSkeletonSettingsForeign {
    Q_GADGET
    QML_ANONYMOUS
    QML_FOREIGN(KCoreConfigSkeleton)
};

/*!
   \qmltype Setting
   \inqmlmodule org.kde.kirigamiaddons.settings
   \brief Attached type binding a control to a KConfigXT entry.

   The control shows the value of the entry, changes made by the user are
   saved, and the control is disabled when the entry is immutable.

   \qml
   FormCard.FormSwitchDelegate {
       text: i18nc("@option:check", "Show week numbers")
       Settings.Setting.config: Config
       Settings.Setting.name: "showWeekNumbers"
   }
   \endqml

   The switch, check, radio, spin box, slider, combo box, text field, password
   field and text area delegates are supported, as well as the equivalent Qt
   Quick Controls. The config class needs to be generated with
   \c GENERATE_PROPERTIES and \c MUTATORS.

   Combo boxes store the value of their \c valueRole. Without a \c valueRole,
   the text is stored for string entries and the index for all other entries.

   \since 1.17.0
 */
class Setting : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("Setting is only available as an attached property")
    QML_ATTACHED(Setting)

    /*!
       \qmlattachedproperty KCoreConfigSkeleton Setting::config
       \brief The config object containing the entry.
     */
    Q_PROPERTY(KCoreConfigSkeleton *config READ config WRITE setConfig NOTIFY configChanged FINAL)

    /*!
       \qmlattachedproperty string Setting::name
       \brief The name of the config property to bind to.
     */
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY nameChanged FINAL)

    /*!
       \qmlattachedproperty var Setting::radioValue
       \brief The value represented by a radio button.

       The radio button is checked when the entry has this value.
     */
    Q_PROPERTY(QVariant radioValue READ radioValue WRITE setRadioValue NOTIFY radioValueChanged FINAL)

public:
    explicit Setting(QObject *parent);
    ~Setting() override;

    static Setting *qmlAttachedProperties(QObject *object);

    KCoreConfigSkeleton *config() const;
    void setConfig(KCoreConfigSkeleton *config);

    QString name() const;
    void setName(const QString &name);

    QVariant radioValue() const;
    void setRadioValue(const QVariant &radioValue);

Q_SIGNALS:
    void configChanged();
    void nameChanged();
    void radioValueChanged();

private Q_SLOTS:
    void updateControl();
    void updateControlLater();
    void updateEnabled();
    void commit();
    void commitLater();
    void storePendingText();

private:
    enum class ControlType {
        Unsupported,
        Checkable,
        Value,
        ComboBox,
        Text,
    };

    void bind();
    void detectControl();
    void connectControl(const char *signal, const char *slot);
    void write(const QVariant &value);
    void save();
    QVariant configValue() const;
    bool storesIndex() const;
    bool isImmutable() const;

    QPointer<KCoreConfigSkeleton> m_config;
    QString m_name;
    QVariant m_radioValue;
    QMetaProperty m_property;
    ControlType m_type = ControlType::Unsupported;
    QTimer m_saveTimer;
    QVariant m_pendingText;
    bool m_controlDetected = false;
    bool m_disabledControl = false;
};
