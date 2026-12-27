// SPDX-FileCopyrightText: 2026 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.1-or-later

#include "setting.h"

#include <QQmlInfo>
#include <QQuickItem>

using namespace Qt::StringLiterals;

Setting::Setting(QObject *parent)
    : QObject(parent)
{
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(500);
    connect(&m_saveTimer, &QTimer::timeout, this, &Setting::save);
}

Setting::~Setting()
{
    // The window can be closed while a text field is still being edited.
    if (m_pendingText.isValid()) {
        write(m_pendingText);
        save();
    } else if (m_saveTimer.isActive()) {
        save();
    }
}

Setting *Setting::qmlAttachedProperties(QObject *object)
{
    return new Setting(object);
}

KCoreConfigSkeleton *Setting::config() const
{
    return m_config;
}

void Setting::setConfig(KCoreConfigSkeleton *config)
{
    if (m_config == config) {
        return;
    }
    if (m_config) {
        if (m_saveTimer.isActive()) {
            save();
        }
        m_config->disconnect(this);
    }
    m_config = config;
    bind();
    Q_EMIT configChanged();
}

QString Setting::name() const
{
    return m_name;
}

void Setting::setName(const QString &name)
{
    if (m_name == name) {
        return;
    }
    if (m_config) {
        m_config->disconnect(this);
    }
    m_name = name;
    bind();
    Q_EMIT nameChanged();
}

QVariant Setting::radioValue() const
{
    return m_radioValue;
}

void Setting::setRadioValue(const QVariant &radioValue)
{
    if (m_radioValue == radioValue) {
        return;
    }
    m_radioValue = radioValue;
    updateControl();
    Q_EMIT radioValueChanged();
}

void Setting::bind()
{
    m_property = {};
    m_pendingText.clear();
    if (!m_config || m_name.isEmpty()) {
        return;
    }

    const auto metaObject = m_config->metaObject();
    m_property = metaObject->property(metaObject->indexOfProperty(m_name.toUtf8().constData()));
    if (!m_property.isValid() || !m_property.isWritable()) {
        qmlWarning(parent()) << metaObject->className() << " has no writable property named " << m_name;
        m_property = {};
        return;
    }

    if (!m_controlDetected) {
        m_controlDetected = true;
        detectControl();
    }

    if (m_property.hasNotifySignal()) {
        connect(m_config, m_property.notifySignal(), this, staticMetaObject.method(staticMetaObject.indexOfSlot("updateControl()")));
    }
    connect(m_config, &KCoreConfigSkeleton::configChanged, this, &Setting::updateEnabled);

    updateControl();
    updateEnabled();
}

void Setting::detectControl()
{
    const auto metaObject = parent()->metaObject();
    const auto hasSignal = [metaObject](const char *signal) {
        return metaObject->indexOfSignal(signal) >= 0;
    };

    // All the form delegates are buttons, so check for buttons last.
    if (hasSignal("valueModified()")) {
        m_type = ControlType::Value;
        connectControl("valueModified()", "commitLater()");
    } else if (hasSignal("moved()")) {
        m_type = ControlType::Value;
        connectControl("moved()", "commitLater()");
    } else if (hasSignal("activated(int)")) {
        m_type = ControlType::ComboBox;
        connectControl("activated(int)", "commit()");
        // The index can only be found once the model is loaded.
        connectControl("countChanged()", "updateControlLater()");
        connectControl("modelChanged()", "updateControlLater()");
    } else if (hasSignal("editingFinished()")) {
        m_type = ControlType::Text;
        connectControl("editingFinished()", "commit()");
        connectControl("textEdited()", "storePendingText()");
    } else if (hasSignal("toggled()") && parent()->property("checkable").toBool()) {
        m_type = ControlType::Checkable;
        connectControl("toggled()", "commit()");
    } else {
        qmlWarning(parent()) << "Setting is not supported on this type";
    }

    if (const auto item = qobject_cast<QQuickItem *>(parent())) {
        connect(item, &QQuickItem::enabledChanged, this, &Setting::updateEnabled);
    }
}

void Setting::connectControl(const char *signal, const char *slot)
{
    const auto metaObject = parent()->metaObject();
    const int signalIndex = metaObject->indexOfSignal(signal);
    if (signalIndex >= 0) {
        connect(parent(), metaObject->method(signalIndex), this, staticMetaObject.method(staticMetaObject.indexOfSlot(slot)));
    }
}

void Setting::updateControl()
{
    if (!m_config || !m_property.isValid()) {
        return;
    }

    const QVariant value = configValue();
    // Wait for radioValue, as checking a radio button unchecks the other ones.
    const bool isRadio = parent()->property("autoExclusive").toBool();
    switch (m_type) {
    case ControlType::Checkable:
        if (m_radioValue.isValid()) {
            QVariant radioValue = m_radioValue;
            radioValue.convert(value.metaType());
            parent()->setProperty("checked", radioValue == value);
        } else if (!isRadio) {
            parent()->setProperty("checked", value);
        }
        break;
    case ControlType::Value:
        parent()->setProperty("value", value);
        break;
    case ControlType::ComboBox: {
        if (parent()->property("count").toInt() == 0) {
            break;
        }
        int index = -1;
        if (storesIndex()) {
            index = value.toInt();
        } else {
            QMetaObject::invokeMethod(parent(), "indexOfValue", Q_RETURN_ARG(int, index), Q_ARG(QVariant, value));
        }
        parent()->setProperty("currentIndex", index);
        break;
    }
    case ControlType::Text:
        m_pendingText.clear();
        parent()->setProperty("text", value.toString());
        break;
    case ControlType::Unsupported:
        break;
    }
}

void Setting::updateControlLater()
{
    QMetaObject::invokeMethod(this, &Setting::updateControl, Qt::QueuedConnection);
}

void Setting::updateEnabled()
{
    const auto item = qobject_cast<QQuickItem *>(parent());
    if (!item) {
        return;
    }

    // Also called when a binding of the application enables the control again.
    if (isImmutable()) {
        if (item->isEnabled()) {
            m_disabledControl = true;
            item->setEnabled(false);
        }
    } else if (m_disabledControl) {
        m_disabledControl = false;
        item->setEnabled(true);
    }
}

void Setting::commit()
{
    if (!m_config || !m_property.isValid()) {
        return;
    }

    switch (m_type) {
    case ControlType::Checkable: {
        const QVariant checked = parent()->property("checked");
        if (!m_radioValue.isValid()) {
            write(checked);
        } else if (checked.toBool()) {
            write(m_radioValue);
        }
        break;
    }
    case ControlType::Value:
        write(parent()->property("value"));
        break;
    case ControlType::ComboBox:
        write(parent()->property(storesIndex() ? "currentIndex" : "currentValue"));
        break;
    case ControlType::Text:
        m_pendingText.clear();
        write(parent()->property("text"));
        break;
    case ControlType::Unsupported:
        return;
    }

    save();
}

// Only save once the user stops dragging or pressing the buttons.
void Setting::commitLater()
{
    if (!m_config || !m_property.isValid()) {
        return;
    }
    write(parent()->property("value"));
    m_saveTimer.start();
}

void Setting::storePendingText()
{
    const QVariant acceptable = parent()->property("acceptableInput");
    m_pendingText = !acceptable.isValid() || acceptable.toBool() ? parent()->property("text") : QVariant();
}

void Setting::write(const QVariant &value)
{
    if (m_config && m_property.isValid() && !m_property.write(m_config, value)) {
        qWarning() << "Unable to write" << value << "to the setting" << m_name;
    }
}

void Setting::save()
{
    m_saveTimer.stop();
    if (m_config && !m_config->save()) {
        qWarning() << "Unable to save the setting" << m_name;
    }
}

QVariant Setting::configValue() const
{
    const QVariant value = m_property.read(m_config);
    // QML represents enum values as integers.
    return m_property.metaType().flags() & QMetaType::IsEnumeration ? QVariant(value.toInt()) : value;
}

bool Setting::storesIndex() const
{
    return parent()->property("valueRole").toString().isEmpty() && m_property.metaType().id() != QMetaType::QString;
}

bool Setting::isImmutable() const
{
    if (!m_config || !m_property.isValid()) {
        return false;
    }
    auto item = m_config->findItem(m_name);
    if (!item) {
        // The generated properties always start with a lowercase letter.
        item = m_config->findItem(m_name.at(0).toUpper() + QStringView(m_name).mid(1));
    }
    return item && item->isImmutable();
}

#include "moc_setting.cpp"
