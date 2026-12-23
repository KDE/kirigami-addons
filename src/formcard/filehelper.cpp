// SPDX-FileCopyrightText: 2025 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.1-or-later

#include "filehelper_p.h"

#include <QFileInfo>
#include <QUrl>
#include <QDir>

FileHelper::FileHelper(QObject *parent)
    : QObject(parent)
{}

bool FileHelper::fileExists(const QString &fileName)
{
    QFileInfo info(fileName);
    return info.exists() && !info.isDir();
}

bool FileHelper::folderExists(const QString &fileName)
{
    QFileInfo info(fileName);
    return info.exists() && info.isDir();
}

bool FileHelper::parentDirectoryExists(const QString &fileName)
{
    QFileInfo info(fileName);
    const auto dir = info.absoluteDir();
    return dir.exists();
}

QUrl FileHelper::folderForFileName(const QString &fileName)
{
    QFileInfo info(fileName);
    return QUrl::fromLocalFile(info.absoluteDir().path());
}

// Android's file dialogs return content URIs instead of file URLs
static bool isContentUri(const QString &path)
{
    return path.startsWith(QLatin1StringView("content://"));
}

bool FileHelper::isAbsolutePath(const QString &path)
{
    return isContentUri(path) || QFileInfo(path).isAbsolute();
}

QString FileHelper::urlToPath(const QUrl &url)
{
    return url.isLocalFile() ? url.toLocalFile() : url.toString();
}

QUrl FileHelper::pathToUrl(const QString &path)
{
    return isContentUri(path) ? QUrl(path) : QUrl::fromLocalFile(path);
}
