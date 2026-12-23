// SPDX-FileCopyrightText: 2025 Carl Schwan <carl@carlschwan.eu>
// SPDX-License-Identifier: LGPL-2.1-or-later

#include "filehelper_p.h"

#include <QFileInfo>
#include <QUrl>
#include <QDir>

// Android's file dialogs return content URIs instead of file URLs
static bool isContentUri(const QString &path)
{
    return path.startsWith(QLatin1StringView("content://"));
}

// Convert what a user can type to a path: ~, ~/folder and file:///folder
static QString expandPath(const QString &path)
{
    if (path == QLatin1Char('~') || path.startsWith(QLatin1StringView("~/"))) {
        return QDir::homePath() + QStringView(path).mid(1);
    }
    if (path.startsWith(QLatin1StringView("file://"))) {
        return QUrl(path).toLocalFile();
    }
    return path;
}

FileHelper::FileHelper(QObject *parent)
    : QObject(parent)
{}

bool FileHelper::fileExists(const QString &fileName)
{
    QFileInfo info(expandPath(fileName));
    return info.exists() && !info.isDir();
}

bool FileHelper::folderExists(const QString &fileName)
{
    QFileInfo info(expandPath(fileName));
    return info.exists() && info.isDir();
}

bool FileHelper::parentDirectoryExists(const QString &fileName)
{
    QFileInfo info(expandPath(fileName));
    const auto dir = info.absoluteDir();
    return dir.exists();
}

QUrl FileHelper::folderForFileName(const QString &fileName)
{
    QFileInfo info(expandPath(fileName));
    return QUrl::fromLocalFile(info.absoluteDir().path());
}

bool FileHelper::isAbsolutePath(const QString &path)
{
    return isContentUri(path) || QFileInfo(expandPath(path)).isAbsolute();
}

bool FileHelper::isRemoteUrl(const QString &path)
{
    const QUrl url(path);
    return path.contains(QLatin1StringView("://")) && url.isValid() && !url.isLocalFile() && !isContentUri(path) && !url.host().isEmpty();
}

QString FileHelper::urlToPath(const QUrl &url)
{
    return url.isLocalFile() ? url.toLocalFile() : url.toString();
}

QUrl FileHelper::pathToUrl(const QString &path)
{
    return isContentUri(path) || isRemoteUrl(path) ? QUrl(path) : QUrl::fromLocalFile(expandPath(path));
}
