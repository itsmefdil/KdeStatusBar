// SPDX-License-Identifier: GPL-3.0-or-later
#include "statusnotifieritem.h"
#include "dbustypes.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusVariant>
#include <QLoggingCategory>
#include <QPixmap>
#include <QWindow>

#include <KWaylandExtras>
#include <KWindowSystem>

Q_LOGGING_CATEGORY(lcSni, "statusbar.sni", QtWarningMsg)

static const QString kKdeInterface = QStringLiteral("org.kde.StatusNotifierItem");
static const QString kFdoInterface = QStringLiteral("org.freedesktop.StatusNotifierItem");
static const QString kPropsInterface = QStringLiteral("org.freedesktop.DBus.Properties");

StatusNotifierItem::StatusNotifierItem(const QString &entry, QObject *parent)
    : QObject(parent)
    , m_entry(entry)
    , m_interface(kKdeInterface)
{
    SniTypes::registerTypes();
    const auto address = SniTypes::parseAddress(entry);
    m_service = address.service;
    m_path = address.path;

    // Apps often emit several New* signals in a row (icon + tooltip + status);
    // coalesce them into one GetAll round trip.
    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(30);
    connect(&m_refreshTimer, &QTimer::timeout, this, &StatusNotifierItem::refresh);

    auto bus = QDBusConnection::sessionBus();
    for (const QString &iface : {kKdeInterface, kFdoInterface}) {
        for (const char *sig : {"NewIcon", "NewAttentionIcon", "NewOverlayIcon", "NewTitle", "NewToolTip", "NewMenu"})
            bus.connect(m_service, m_path, iface, QString::fromLatin1(sig), this, SLOT(scheduleRefresh()));
        bus.connect(m_service, m_path, iface, QStringLiteral("NewStatus"), this, SLOT(onNewStatus(QString)));
    }
    bus.connect(m_service, m_path, kPropsInterface, QStringLiteral("PropertiesChanged"), this,
                SLOT(onPropertiesChanged(QString, QVariantMap, QStringList)));

    refresh();
}

void StatusNotifierItem::scheduleRefresh()
{
    m_refreshTimer.start();
}

void StatusNotifierItem::onNewStatus(const QString &status)
{
    if (status != m_status) {
        m_status = status;
        if (m_ready)
            Q_EMIT changed();
    }
}

void StatusNotifierItem::onPropertiesChanged(const QString &iface, const QVariantMap &, const QStringList &)
{
    if (iface == m_interface)
        scheduleRefresh();
}

void StatusNotifierItem::refresh()
{
    auto msg = QDBusMessage::createMethodCall(m_service, m_path, kPropsInterface, QStringLiteral("GetAll"));
    msg << m_interface;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *w) {
        w->deleteLater();
        QDBusPendingReply<QVariantMap> reply = *w;
        if (reply.isError() || reply.value().isEmpty()) {
            // A few implementations only answer on the freedesktop interface name.
            if (!m_ready && !m_triedFallbackInterface) {
                m_triedFallbackInterface = true;
                m_interface = kFdoInterface;
                refresh();
                return;
            }
            qCWarning(lcSni) << "GetAll failed for" << m_entry << reply.error().message();
            return;
        }
        apply(reply.value());
    });
}

void StatusNotifierItem::apply(const QVariantMap &p)
{
    m_id = p.value(QStringLiteral("Id")).toString();
    m_title = p.value(QStringLiteral("Title")).toString();
    m_category = p.value(QStringLiteral("Category")).toString();
    m_status = p.value(QStringLiteral("Status")).toString();
    m_itemIsMenu = p.value(QStringLiteral("ItemIsMenu")).toBool();

    const QVariant menu = p.value(QStringLiteral("Menu"));
    m_menuPath = menu.canConvert<QDBusObjectPath>() ? menu.value<QDBusObjectPath>().path() : menu.toString();
    if (m_menuPath == QLatin1String("/"))
        m_menuPath.clear();

    const QString themePath = p.value(QStringLiteral("IconThemePath")).toString();
    m_iconName = p.value(QStringLiteral("IconName")).toString();
    m_themeIconName = SniTypes::themeIconName(m_iconName, themePath);
    m_icon = SniTypes::resolveIcon(m_iconName, themePath,
                                   SniTypes::toPixmapList(p.value(QStringLiteral("IconPixmap"))));
    const QString attentionName = p.value(QStringLiteral("AttentionIconName")).toString();
    m_themeAttentionIconName = SniTypes::themeIconName(attentionName, themePath);
    m_attentionIcon = SniTypes::resolveIcon(attentionName, themePath,
                                            SniTypes::toPixmapList(p.value(QStringLiteral("AttentionIconPixmap"))));
    m_overlayIcon = SniTypes::resolveIcon(p.value(QStringLiteral("OverlayIconName")).toString(), themePath,
                                          SniTypes::toPixmapList(p.value(QStringLiteral("OverlayIconPixmap"))));
    m_iconIsMonochrome = SniTypes::isMonochrome(m_icon);
    m_iconMask = {};
    m_iconAccent = {};
    if (!m_iconIsMonochrome && m_themeIconName.isEmpty()) {
        const SniTypes::TemplateParts parts = SniTypes::splitTemplate(m_icon);
        if (parts.valid) {
            m_iconMask = QIcon(QPixmap::fromImage(parts.mask));
            m_iconAccent = QIcon(QPixmap::fromImage(parts.accent));
        }
    }
    ++m_iconRevision;

    const SniToolTip tip = SniTypes::toToolTip(p.value(QStringLiteral("ToolTip")));
    m_toolTipTitle = tip.title.isEmpty() ? m_title : tip.title;
    m_toolTipText = tip.text;

    if (!m_ready) {
        m_ready = true;
        Q_EMIT ready();
    } else {
        Q_EMIT changed();
    }
}

QVariant StatusNotifierItem::iconSource() const
{
    if (!m_themeIconName.isEmpty())
        return m_themeIconName;
    return m_icon;
}

QVariant StatusNotifierItem::attentionIconSource() const
{
    if (!m_themeAttentionIconName.isEmpty())
        return m_themeAttentionIconName;
    return m_attentionIcon.isNull() ? QVariant() : QVariant(m_attentionIcon);
}

void StatusNotifierItem::call(const QString &method, const QVariantList &args, bool quiet)
{
    auto msg = QDBusMessage::createMethodCall(m_service, m_path, m_interface, method);
    msg.setArguments(args);
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, method, quiet](QDBusPendingCallWatcher *w) {
        w->deleteLater();
        if (!w->isError())
            return;
        if (!quiet)
            qCInfo(lcSni) << method << "failed for" << m_id << w->error().message();
        // Like the built-in tray: an app without Activate wants its menu instead.
        if (method == QLatin1String("Activate"))
            Q_EMIT activateUnsupported();
    });
}

void StatusNotifierItem::callWithActivationToken(const QString &method, const QVariantList &args, QWindow *window)
{
    if (!KWindowSystem::isPlatformWayland() || !window) {
        call(method, args);
        return;
    }
    // Same order as the built-in tray: hand over the token first, then activate.
    KWaylandExtras::xdgActivationToken(window, QString()).then(this, [this, method, args](const QString &token) {
        if (!token.isEmpty())
            call(QStringLiteral("ProvideXdgActivationToken"), {token}, true);   // optional, many apps lack it
        call(method, args);
    });
}

void StatusNotifierItem::activate(int x, int y, QWindow *window)
{
    callWithActivationToken(QStringLiteral("Activate"), {x, y}, window);
}

void StatusNotifierItem::secondaryActivate(int x, int y, QWindow *window)
{
    callWithActivationToken(QStringLiteral("SecondaryActivate"), {x, y}, window);
}

void StatusNotifierItem::contextMenu(int x, int y)
{
    call(QStringLiteral("ContextMenu"), {x, y});
}

void StatusNotifierItem::scroll(int delta, const QString &orientation)
{
    call(QStringLiteral("Scroll"), {delta, orientation});
}
