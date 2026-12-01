// SPDX-License-Identifier: GPL-3.0-or-later
// One level of a com.canonical.dbusmenu menu as a list model.
//
// QML creates one model per visible menu level: the root uses parentId 0, a submenu
// page uses the id of the row that opened it. Each level fetches only its own
// children (GetLayout with depth 1), so large app menus stay cheap.
#pragma once

#include <QAbstractListModel>
#include <QIcon>
#include <QList>
#include <QQmlParserStatus>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

class QDBusArgument;

class DBusMenuModel : public QAbstractListModel, public QQmlParserStatus
{
    Q_OBJECT
    QML_ELEMENT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QString service READ service WRITE setService NOTIFY serviceChanged)
    Q_PROPERTY(QString menuPath READ menuPath WRITE setMenuPath NOTIFY menuPathChanged)
    Q_PROPERTY(int parentId READ parentId WRITE setParentId NOTIFY parentIdChanged)
    Q_PROPERTY(bool loading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(bool hasCheckable READ hasCheckable NOTIFY layoutChanged)
    Q_PROPERTY(bool hasIcons READ hasIcons NOTIFY layoutChanged)
    Q_PROPERTY(int count READ count NOTIFY layoutChanged)

public:
    enum Roles {
        ItemIdRole = Qt::UserRole + 1,
        LabelRole,
        EnabledRole,
        IsSeparatorRole,
        IconRole,
        HasIconRole,
        ToggleTypeRole,   // "", "checkmark", "radio"
        CheckedRole,
        HasSubmenuRole,
        ShortcutRole,     // display text, e.g. "Ctrl+Q"
    };
    Q_ENUM(Roles)

    struct Entry {
        int id = 0;
        QString label;
        bool enabled = true;
        bool separator = false;
        QIcon icon;
        QString toggleType;
        bool checked = false;
        bool submenu = false;
        QString shortcut;
    };

    explicit DBusMenuModel(QObject *parent = nullptr);
    ~DBusMenuModel() override;

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void classBegin() override {}
    void componentComplete() override;

    QString service() const { return m_service; }
    void setService(const QString &service);
    QString menuPath() const { return m_menuPath; }
    void setMenuPath(const QString &path);
    int parentId() const { return m_parentId; }
    void setParentId(int id);
    bool isLoading() const { return m_loading; }
    bool hasCheckable() const;
    bool hasIcons() const;
    int count() const { return int(m_entries.size()); }

    // Sends "clicked" for the row. Rows with a submenu are opened by QML instead.
    Q_INVOKABLE void trigger(int row);
    // Tell the app this level is shown / hidden (some apps build menus lazily on "opened").
    Q_INVOKABLE void opened();
    Q_INVOKABLE void closed();
    // Re-fetch (e.g. when a popup is shown again later).
    Q_INVOKABLE void reload();

    // Exposed for tests.
    static QString stripMnemonic(const QString &label);
    static QString shortcutText(const QList<QStringList> &shortcut);
    static QList<Entry> parseChildren(const QDBusArgument &layout);

Q_SIGNALS:
    void serviceChanged();
    void menuPathChanged();
    void parentIdChanged();
    void loadingChanged();
    void layoutChanged();

private Q_SLOTS:
    void onLayoutUpdated(uint revision, int parent);
    void onItemsPropertiesUpdated();

private:
    void connectSignals();
    void disconnectSignals();
    void fetch();
    void sendEvent(int id, const QString &event);
    void setLoading(bool loading);

    QString m_service;
    QString m_menuPath;
    int m_parentId = 0;
    bool m_complete = false;
    bool m_loading = false;
    bool m_connected = false;
    QList<Entry> m_entries;
    QTimer m_refetchTimer;
    quint64 m_fetchSerial = 0;
};
