// SPDX-License-Identifier: GPL-3.0-or-later
// D-Bus types used by the StatusNotifierItem spec, plus small helpers.
#pragma once

#include <QByteArray>
#include <QDBusArgument>
#include <QIcon>
#include <QImage>
#include <QList>
#include <QMetaType>
#include <QString>

// One entry of IconPixmap / AttentionIconPixmap / OverlayIconPixmap: a(iiay).
// Pixel data is ARGB32 in network byte order (big endian).
struct SniPixmap {
    int width = 0;
    int height = 0;
    QByteArray data;
};
using SniPixmapList = QList<SniPixmap>;

// ToolTip: (sa(iiay)ss) = icon name, icon pixmaps, title, description.
struct SniToolTip {
    QString iconName;
    SniPixmapList pixmaps;
    QString title;
    QString text;
};

Q_DECLARE_METATYPE(SniPixmap)
Q_DECLARE_METATYPE(SniToolTip)

QDBusArgument &operator<<(QDBusArgument &arg, const SniPixmap &p);
const QDBusArgument &operator>>(const QDBusArgument &arg, SniPixmap &p);
QDBusArgument &operator<<(QDBusArgument &arg, const SniToolTip &t);
const QDBusArgument &operator>>(const QDBusArgument &arg, SniToolTip &t);

namespace SniTypes {

void registerTypes();

// A watcher entry is "<service><object path>", e.g. ":1.70/StatusNotifierItem" or
// "org.kde.StatusNotifierItem-449312-1/StatusNotifierItem". A bare service name means
// the default path "/StatusNotifierItem".
struct Address {
    QString service;
    QString path;
};
Address parseAddress(const QString &entry);

// Extract a pixmap list / tooltip from a GetAll() value (arrives as QDBusArgument).
SniPixmapList toPixmapList(const QVariant &value);
SniToolTip toToolTip(const QVariant &value);

// Convert one pixmap to a QImage; null image when the data is malformed.
QImage toImage(const SniPixmap &pixmap);

// Name of the system-theme icon to use for `name`, preferring its "-symbolic" variant, or
// an empty string when the icon is not in the system theme (private IconThemePath icons,
// absolute paths, pixmaps). Theme names are passed to Kirigami.Icon as strings, which
// recolors symbolic icons properly (ColorScheme-Text follows the theme, accents stay).
QString themeIconName(const QString &name, const QString &themePath);

// Build an icon from, in order: a theme icon name (looked up in themePath first when
// given), then the pixmaps. Returns a null QIcon when nothing usable exists.
QIcon resolveIcon(const QString &name, const QString &themePath, const SniPixmapList &pixmaps);

// True when the icon is (nearly) grayscale, i.e. a "template" icon that can be tinted
// with the panel text color without losing information.
bool isMonochrome(const QIcon &icon);
bool isMonochrome(const QImage &image);

// A "template with accent" icon: mostly grayscale with a small colored part (e.g. Telegram's
// dark plane with a blue unread dot). `mask` holds the grayscale pixels (to be tinted),
// `accent` the colored ones (shown as they are). `valid` is false for colorful icons.
struct TemplateParts {
    bool valid = false;
    QImage mask;
    QImage accent;
};
TemplateParts splitTemplate(const QImage &image);
TemplateParts splitTemplate(const QIcon &icon);

} // namespace SniTypes
