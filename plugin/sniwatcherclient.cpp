// SPDX-License-Identifier: GPL-3.0-or-later
#include "sniwatcherclient.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusVariant>
#include <QLoggingCategory>

Q_LOGGING_CATEGORY(lcWatcher, "statusbar.watcher", QtWarningMsg)

static const QString kWatcherService = QStringLiteral("org.kde.StatusNotifierWatcher");
static const QString kWatcherPath = QStringLiteral("/StatusNotifierWatcher");
static const QString kWatcherInterface = QStringLiteral("org.kde.StatusNotifierWatcher");

SniWatcherClient::SniWatcherClient(QObject *parent)
    : QObject(parent)
{
    // Each instance needs its own name: plasmashell's built-in tray already owns
    // org.kde.StatusNotifierHost-<pid>, and the panel may hold several of our widgets.
    static int instance = 0;
    m_hostService = QStringLiteral("org.kde.StatusNotifierHost-%1-kdestatusbar%2")
                        .arg(QCoreApplication::applicationPid())
                        .arg(++instance);
    QDBusConnection::sessionBus().registerService(m_hostService);

    // kded6 owns the watcher; if it restarts, every item re-registers with the new one.
    m_serviceWatcher.setConnection(QDBusConnection::sessionBus());
    m_serviceWatcher.addWatchedService(kWatcherService);
    m_serviceWatcher.setWatchMode(QDBusServiceWatcher::WatchForOwnerChange);
    connect(&m_serviceWatcher, &QDBusServiceWatcher::serviceOwnerChanged, this,
            [this](const QString &, const QString &, const QString &newOwner) {
                if (newOwner.isEmpty()) {
                    setConnected(false);
                    Q_EMIT itemsReset({});
                } else {
                    connectToWatcher();
                }
            });

    auto bus = QDBusConnection::sessionBus();
    bus.connect(kWatcherService, kWatcherPath, kWatcherInterface, QStringLiteral("StatusNotifierItemRegistered"),
                this, SLOT(onRegistered(QString)));
    bus.connect(kWatcherService, kWatcherPath, kWatcherInterface, QStringLiteral("StatusNotifierItemUnregistered"),
                this, SLOT(onUnregistered(QString)));

    if (bus.interface()->isServiceRegistered(kWatcherService))
        connectToWatcher();
    else
        qCWarning(lcWatcher) << "No StatusNotifierWatcher on the session bus (is kded6 running?)";
}

SniWatcherClient::~SniWatcherClient()
{
    QDBusConnection::sessionBus().unregisterService(m_hostService);
}

void SniWatcherClient::setConnected(bool connected)
{
    if (m_connected != connected) {
        m_connected = connected;
        Q_EMIT connectedChanged();
    }
}

void SniWatcherClient::connectToWatcher()
{
    auto bus = QDBusConnection::sessionBus();

    auto reg = QDBusMessage::createMethodCall(kWatcherService, kWatcherPath, kWatcherInterface,
                                              QStringLiteral("RegisterStatusNotifierHost"));
    reg << m_hostService;
    bus.asyncCall(reg);

    auto get = QDBusMessage::createMethodCall(kWatcherService, kWatcherPath, QStringLiteral("org.freedesktop.DBus.Properties"),
                                              QStringLiteral("Get"));
    get << kWatcherInterface << QStringLiteral("RegisteredStatusNotifierItems");
    auto *watcher = new QDBusPendingCallWatcher(bus.asyncCall(get), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *w) {
        w->deleteLater();
        QDBusPendingReply<QDBusVariant> reply = *w;
        if (reply.isError()) {
            qCWarning(lcWatcher) << "Cannot read registered items:" << reply.error().message();
            return;
        }
        setConnected(true);
        Q_EMIT itemsReset(reply.value().variant().toStringList());
    });
}

void SniWatcherClient::onRegistered(const QString &entry)
{
    Q_EMIT itemRegistered(entry);
}

void SniWatcherClient::onUnregistered(const QString &entry)
{
    Q_EMIT itemUnregistered(entry);
}
