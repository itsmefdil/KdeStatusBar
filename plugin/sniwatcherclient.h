// SPDX-License-Identifier: GPL-3.0-or-later
// Registers this process as a StatusNotifierHost and reports item (un)registrations.
#pragma once

#include <QDBusServiceWatcher>
#include <QObject>
#include <QStringList>

class SniWatcherClient : public QObject
{
    Q_OBJECT
public:
    explicit SniWatcherClient(QObject *parent = nullptr);
    ~SniWatcherClient() override;

    bool isConnected() const { return m_connected; }

Q_SIGNALS:
    // Emitted with the full list whenever we (re)connect to the watcher.
    void itemsReset(const QStringList &entries);
    void itemRegistered(const QString &entry);
    void itemUnregistered(const QString &entry);
    void connectedChanged();

private Q_SLOTS:
    void onRegistered(const QString &entry);
    void onUnregistered(const QString &entry);

private:
    void connectToWatcher();
    void setConnected(bool connected);

    QString m_hostService;
    QDBusServiceWatcher m_serviceWatcher;
    bool m_connected = false;
};
