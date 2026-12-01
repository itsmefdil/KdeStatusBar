// SPDX-License-Identifier: GPL-3.0-or-later
// List model of app icons (StatusNotifierItems) for QML.
#pragma once

#include <QAbstractListModel>
#include <QHash>
#include <QList>
#include <QtQml/qqmlregistration.h>

#include <QWindow>
class SniWatcherClient;
class StatusNotifierItem;

class SniItemsModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(bool watcherAvailable READ watcherAvailable NOTIFY watcherAvailableChanged)

public:
    enum Roles {
        EntryRole = Qt::UserRole + 1,
        ItemIdRole,
        TitleRole,
        CategoryRole,
        StatusRole,
        IconRole,           // theme icon name (string) or QIcon; both work as Kirigami.Icon.source
        AttentionIconRole,  // same, or undefined when the app has no attention icon
        OverlayIconRole,
        IconRevisionRole,
        IconIsMonochromeRole,  // grayscale icon: safe to tint with the panel text color
        IconIsSymbolicRole,    // theme "-symbolic" icon: Kirigami recolors it itself
        IconMaskRole,          // template-with-accent icons: gray part (tint it) …
        IconAccentRole,        // … and colored part (show as is); null otherwise
        ToolTipTitleRole,
        ToolTipTextRole,
        ItemIsMenuRole,
        HasMenuRole,
        MenuPathRole,
        ServiceRole,
        ItemKeyRole,        // stable key for settings: Id, or Title when an app has no Id
    };
    Q_ENUM(Roles)

    explicit SniItemsModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const { return int(m_items.size()); }
    bool watcherAvailable() const;

    // Actions address items by `entry` (not row) so they work through any proxy model.
    // x/y are global screen coordinates (best effort on Wayland).
    // Pass `Window.window` from QML so Wayland activation tokens can be requested.
    Q_INVOKABLE void activate(const QString &entry, int x, int y, QWindow *window = nullptr);
    Q_INVOKABLE void secondaryActivate(const QString &entry, int x, int y, QWindow *window = nullptr);
    Q_INVOKABLE void contextMenu(const QString &entry, int x, int y);
    Q_INVOKABLE void scroll(const QString &entry, int delta, const QString &orientation);

    static QString keyFor(const QString &id, const QString &title);

Q_SIGNALS:
    void countChanged();
    void watcherAvailableChanged();
    // Activate is not implemented by the app: show its menu instead.
    void activateUnsupported(const QString &entry);

private:
    void reset(const QStringList &entries);
    void add(const QString &entry);
    void remove(const QString &entry);
    void onItemReady(StatusNotifierItem *item);
    void onItemChanged(StatusNotifierItem *item);
    StatusNotifierItem *itemAt(int row) const;
    StatusNotifierItem *readyItem(const QString &entry) const;

    SniWatcherClient *m_watcher;
    QHash<QString, StatusNotifierItem *> m_all;   // every known entry, ready or not
    QList<StatusNotifierItem *> m_items;          // ready ones, in model order
};
