// SPDX-License-Identifier: GPL-3.0-or-later
// Client side of one StatusNotifierItem (one app icon).
#pragma once

#include <QIcon>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantMap>

class QWindow;

class StatusNotifierItem : public QObject
{
    Q_OBJECT
public:
    StatusNotifierItem(const QString &entry, QObject *parent = nullptr);

    QString entry() const { return m_entry; }      // watcher key "<service><path>"
    QString service() const { return m_service; }
    QString path() const { return m_path; }
    bool isReady() const { return m_ready; }

    QString id() const { return m_id; }
    QString title() const { return m_title; }
    QString category() const { return m_category; }
    QString status() const { return m_status; }
    QIcon icon() const { return m_icon; }
    QIcon attentionIcon() const { return m_attentionIcon; }
    // What QML should show: the theme icon name when there is one, else the QIcon.
    QVariant iconSource() const;
    QVariant attentionIconSource() const;
    bool iconIsSymbolic() const { return m_themeIconName.endsWith(QLatin1String("-symbolic")); }
    QIcon overlayIcon() const { return m_overlayIcon; }
    QString iconName() const { return m_iconName; }
    QString toolTipTitle() const { return m_toolTipTitle; }
    QString toolTipText() const { return m_toolTipText; }
    bool itemIsMenu() const { return m_itemIsMenu; }
    QString menuPath() const { return m_menuPath; }
    int iconRevision() const { return m_iconRevision; }
    bool iconIsMonochrome() const { return m_iconIsMonochrome; }
    // Set for "template with accent" icons (see SniTypes::splitTemplate), else null.
    QIcon iconMask() const { return m_iconMask; }
    QIcon iconAccent() const { return m_iconAccent; }

    // `window` is the panel window the click came from. On Wayland it is used to get
    // an xdg-activation token so the app is allowed to raise its window.
    void activate(int x, int y, QWindow *window);
    void secondaryActivate(int x, int y, QWindow *window);
    void contextMenu(int x, int y);
    void scroll(int delta, const QString &orientation);

Q_SIGNALS:
    void ready();     // first successful property fetch
    void changed();   // any later property change
    // The app does not implement Activate (e.g. ayatana/libappindicator items, which only
    // have a menu). The UI then opens the item's menu instead.
    void activateUnsupported();

private Q_SLOTS:
    void scheduleRefresh();
    void onNewStatus(const QString &status);
    void onPropertiesChanged(const QString &iface, const QVariantMap &changed, const QStringList &invalidated);

private:
    void refresh();
    void apply(const QVariantMap &props);
    void call(const QString &method, const QVariantList &args, bool quiet = false);
    void callWithActivationToken(const QString &method, const QVariantList &args, QWindow *window);

    QString m_entry, m_service, m_path;
    QString m_interface;
    bool m_ready = false;
    bool m_triedFallbackInterface = false;
    QTimer m_refreshTimer;

    QString m_id, m_title, m_category, m_status;
    QString m_iconName, m_toolTipTitle, m_toolTipText, m_menuPath;
    QString m_themeIconName, m_themeAttentionIconName;
    QIcon m_icon, m_attentionIcon, m_overlayIcon;
    QIcon m_iconMask, m_iconAccent;
    bool m_itemIsMenu = false;
    bool m_iconIsMonochrome = false;
    int m_iconRevision = 0;
};
