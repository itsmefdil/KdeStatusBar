// SPDX-License-Identifier: GPL-3.0-or-later
#include "dbustypes.h"

#include <QDBusMetaType>
#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QHash>
#include <QPixmap>
#include <QtEndian>

#include <algorithm>

QDBusArgument &operator<<(QDBusArgument &arg, const SniPixmap &p)
{
    arg.beginStructure();
    arg << p.width << p.height << p.data;
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, SniPixmap &p)
{
    arg.beginStructure();
    arg >> p.width >> p.height >> p.data;
    arg.endStructure();
    return arg;
}

QDBusArgument &operator<<(QDBusArgument &arg, const SniToolTip &t)
{
    arg.beginStructure();
    arg << t.iconName << t.pixmaps << t.title << t.text;
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, SniToolTip &t)
{
    arg.beginStructure();
    arg >> t.iconName >> t.pixmaps >> t.title >> t.text;
    arg.endStructure();
    return arg;
}

namespace SniTypes {

void registerTypes()
{
    static bool done = false;
    if (done)
        return;
    done = true;
    qDBusRegisterMetaType<SniPixmap>();
    qDBusRegisterMetaType<SniPixmapList>();
    qDBusRegisterMetaType<SniToolTip>();
}

Address parseAddress(const QString &entry)
{
    const int slash = entry.indexOf(QLatin1Char('/'));
    if (slash < 0)
        return {entry, QStringLiteral("/StatusNotifierItem")};
    return {entry.left(slash), entry.mid(slash)};
}

SniPixmapList toPixmapList(const QVariant &value)
{
    if (value.canConvert<QDBusArgument>())
        return qdbus_cast<SniPixmapList>(value.value<QDBusArgument>());
    return value.value<SniPixmapList>();
}

SniToolTip toToolTip(const QVariant &value)
{
    if (value.canConvert<QDBusArgument>())
        return qdbus_cast<SniToolTip>(value.value<QDBusArgument>());
    return value.value<SniToolTip>();
}

QImage toImage(const SniPixmap &pixmap)
{
    const qsizetype expected = qsizetype(pixmap.width) * pixmap.height * 4;
    if (pixmap.width <= 0 || pixmap.height <= 0 || pixmap.data.size() < expected)
        return {};

    QImage image(pixmap.width, pixmap.height, QImage::Format_ARGB32);
    const auto *src = reinterpret_cast<const uchar *>(pixmap.data.constData());
    for (int y = 0; y < pixmap.height; ++y) {
        auto *dst = reinterpret_cast<quint32 *>(image.scanLine(y));
        for (int x = 0; x < pixmap.width; ++x)
            dst[x] = qFromBigEndian<quint32>(src + (qsizetype(y) * pixmap.width + x) * 4);
    }
    return image;
}

// Apps like Electron ship their icons in a private directory (IconThemePath), either flat
// or laid out like an icon theme (hicolor/22x22/apps/name.png). Collect every match.
static QStringList findInThemePath(const QString &name, const QString &themePath)
{
    static QHash<QString, QStringList> cache;
    const QString key = themePath + QLatin1Char('\n') + name;
    if (auto it = cache.constFind(key); it != cache.constEnd())
        return *it;

    QStringList found;
    static const QStringList exts{QStringLiteral("svg"), QStringLiteral("svgz"),
                                  QStringLiteral("png"), QStringLiteral("xpm")};
    QDirIterator it(themePath, QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
        const QFileInfo info(it.next());
        if (info.completeBaseName() == name && exts.contains(info.suffix().toLower()))
            found << info.absoluteFilePath();
    }
    cache.insert(key, found);
    return found;
}

QString themeIconName(const QString &name, const QString &themePath)
{
    if (name.isEmpty() || QFileInfo(name).isAbsolute())
        return {};
    if (!themePath.isEmpty() && !findInThemePath(name, themePath).isEmpty())
        return {};   // the app's own copy wins
    // Symbolic variants are drawn for bars: one color that follows the theme.
    if (!name.endsWith(QLatin1String("-symbolic"))) {
        const QString symbolic = name + QStringLiteral("-symbolic");
        if (QIcon::hasThemeIcon(symbolic))
            return symbolic;
    }
    return QIcon::hasThemeIcon(name) ? name : QString();
}

QIcon resolveIcon(const QString &name, const QString &themePath, const SniPixmapList &pixmaps)
{
    if (!name.isEmpty()) {
        // An absolute path is allowed by some implementations.
        if (QFileInfo(name).isAbsolute() && QFileInfo::exists(name))
            return QIcon(name);

        if (!themePath.isEmpty()) {
            const QStringList files = findInThemePath(name, themePath);
            if (!files.isEmpty()) {
                QIcon icon;
                for (const QString &file : files)
                    icon.addFile(file);
                return icon;
            }
        }
        const QString themed = themeIconName(name, {});
        if (!themed.isEmpty())
            return QIcon::fromTheme(themed);
    }

    QIcon icon;
    for (const SniPixmap &p : pixmaps) {
        const QImage image = toImage(p);
        if (!image.isNull())
            icon.addPixmap(QPixmap::fromImage(image));
    }
    return icon;
}

static bool isColored(QRgb px)
{
    const int hi = std::max({qRed(px), qGreen(px), qBlue(px)});
    const int lo = std::min({qRed(px), qGreen(px), qBlue(px)});
    return hi - lo > 40;
}

TemplateParts splitTemplate(const QImage &source)
{
    TemplateParts parts;
    if (source.isNull())
        return parts;
    const QImage image = source.convertToFormat(QImage::Format_ARGB32);
    parts.mask = QImage(image.size(), QImage::Format_ARGB32);
    parts.accent = QImage(image.size(), QImage::Format_ARGB32);
    parts.mask.fill(Qt::transparent);
    parts.accent.fill(Qt::transparent);

    int opaque = 0;
    int colored = 0;
    for (int y = 0; y < image.height(); ++y) {
        const auto *in = reinterpret_cast<const QRgb *>(image.constScanLine(y));
        auto *mask = reinterpret_cast<QRgb *>(parts.mask.scanLine(y));
        auto *accent = reinterpret_cast<QRgb *>(parts.accent.scanLine(y));
        for (int x = 0; x < image.width(); ++x) {
            const QRgb px = in[x];
            if (qAlpha(px) == 0)
                continue;
            if (qAlpha(px) >= 64)
                ++opaque;
            if (isColored(px)) {
                accent[x] = px;
                if (qAlpha(px) >= 64)
                    ++colored;
            } else {
                mask[x] = qRgba(255, 255, 255, qAlpha(px));
            }
        }
    }
    // Mostly gray (≥ 60%) with some color: a template plus accent. Measured on real tray
    // icons: Slack's "#" + status dot is 26% colored, Telegram's plane + unread dot 35%,
    // full-color badges/logos are far above. Fully gray icons are handled by isMonochrome().
    parts.valid = opaque > 0 && colored > 0 && colored * 10 <= opaque * 4;
    return parts;
}

TemplateParts splitTemplate(const QIcon &icon)
{
    if (icon.isNull())
        return {};
    // One reasonably large image is enough; Kirigami.Icon scales it down smoothly.
    return splitTemplate(icon.pixmap(QSize(48, 48)).toImage());
}

bool isMonochrome(const QImage &source)
{
    if (source.isNull())
        return false;
    const QImage image = source.convertToFormat(QImage::Format_ARGB32);
    int opaque = 0;
    int colored = 0;
    for (int y = 0; y < image.height(); ++y) {
        const auto *line = reinterpret_cast<const QRgb *>(image.constScanLine(y));
        for (int x = 0; x < image.width(); ++x) {
            const QRgb px = line[x];
            if (qAlpha(px) < 64)
                continue;
            ++opaque;
            if (isColored(px))
                ++colored;
        }
    }
    // A few tinted anti-aliasing pixels are fine; real color is not.
    return opaque > 0 && colored * 20 <= opaque;
}

bool isMonochrome(const QIcon &icon)
{
    if (icon.isNull())
        return false;
    return isMonochrome(icon.pixmap(QSize(22, 22)).toImage());
}

} // namespace SniTypes
