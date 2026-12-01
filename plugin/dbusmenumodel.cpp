// SPDX-License-Identifier: GPL-3.0-or-later
#include "dbusmenumodel.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusVariant>
#include <QDateTime>
#include <QImage>
#include <QLoggingCategory>
#include <QPixmap>

Q_LOGGING_CATEGORY(lcMenu, "statusbar.menu", QtWarningMsg)

static const QString kMenuInterface = QStringLiteral("com.canonical.dbusmenu");

DBusMenuModel::DBusMenuModel(QObject *parent)
    : QAbstractListModel(parent)
{
    // Apps tend to send bursts of LayoutUpdated / ItemsPropertiesUpdated.
    m_refetchTimer.setSingleShot(true);
    m_refetchTimer.setInterval(30);
    connect(&m_refetchTimer, &QTimer::timeout, this, &DBusMenuModel::fetch);
}

DBusMenuModel::~DBusMenuModel()
{
    disconnectSignals();
}

int DBusMenuModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_entries.size());
}

QHash<int, QByteArray> DBusMenuModel::roleNames() const
{
    return {
        {ItemIdRole, "itemId"},
        {LabelRole, "label"},
        {EnabledRole, "enabled"},
        {IsSeparatorRole, "isSeparator"},
        {IconRole, "icon"},
        {HasIconRole, "hasIcon"},
        {ToggleTypeRole, "toggleType"},
        {CheckedRole, "checked"},
        {HasSubmenuRole, "hasSubmenu"},
        {ShortcutRole, "shortcut"},
    };
}

QVariant DBusMenuModel::data(const QModelIndex &index, int role) const
{
    if (index.parent().isValid() || index.row() < 0 || index.row() >= m_entries.size())
        return {};
    const Entry &e = m_entries.at(index.row());
    switch (role) {
    case Qt::DisplayRole:
    case LabelRole: return e.label;
    case ItemIdRole: return e.id;
    case EnabledRole: return e.enabled;
    case IsSeparatorRole: return e.separator;
    case IconRole: return e.icon;
    case HasIconRole: return !e.icon.isNull();
    case ToggleTypeRole: return e.toggleType;
    case CheckedRole: return e.checked;
    case HasSubmenuRole: return e.submenu;
    case ShortcutRole: return e.shortcut;
    }
    return {};
}

bool DBusMenuModel::hasCheckable() const
{
    return std::any_of(m_entries.cbegin(), m_entries.cend(), [](const Entry &e) { return !e.toggleType.isEmpty(); });
}

bool DBusMenuModel::hasIcons() const
{
    return std::any_of(m_entries.cbegin(), m_entries.cend(), [](const Entry &e) { return !e.icon.isNull(); });
}

void DBusMenuModel::componentComplete()
{
    m_complete = true;
    reload();
}

void DBusMenuModel::setService(const QString &service)
{
    if (m_service == service)
        return;
    disconnectSignals();
    m_service = service;
    Q_EMIT serviceChanged();
    reload();
}

void DBusMenuModel::setMenuPath(const QString &path)
{
    if (m_menuPath == path)
        return;
    disconnectSignals();
    m_menuPath = path;
    Q_EMIT menuPathChanged();
    reload();
}

void DBusMenuModel::setParentId(int id)
{
    if (m_parentId == id)
        return;
    m_parentId = id;
    Q_EMIT parentIdChanged();
    reload();
}

void DBusMenuModel::setLoading(bool loading)
{
    if (m_loading != loading) {
        m_loading = loading;
        Q_EMIT loadingChanged();
    }
}

void DBusMenuModel::connectSignals()
{
    if (m_connected)
        return;
    auto bus = QDBusConnection::sessionBus();
    bus.connect(m_service, m_menuPath, kMenuInterface, QStringLiteral("LayoutUpdated"), this,
                SLOT(onLayoutUpdated(uint, int)));
    bus.connect(m_service, m_menuPath, kMenuInterface, QStringLiteral("ItemsPropertiesUpdated"), this,
                SLOT(onItemsPropertiesUpdated()));
    m_connected = true;
}

void DBusMenuModel::disconnectSignals()
{
    if (!m_connected)
        return;
    auto bus = QDBusConnection::sessionBus();
    bus.disconnect(m_service, m_menuPath, kMenuInterface, QStringLiteral("LayoutUpdated"), this,
                   SLOT(onLayoutUpdated(uint, int)));
    bus.disconnect(m_service, m_menuPath, kMenuInterface, QStringLiteral("ItemsPropertiesUpdated"), this,
                   SLOT(onItemsPropertiesUpdated()));
    m_connected = false;
}

void DBusMenuModel::onLayoutUpdated(uint, int parent)
{
    // Many apps always report parent 0 regardless of what changed.
    if (parent == m_parentId || parent == 0)
        m_refetchTimer.start();
}

void DBusMenuModel::onItemsPropertiesUpdated()
{
    m_refetchTimer.start();
}

void DBusMenuModel::reload()
{
    if (!m_complete || m_service.isEmpty() || m_menuPath.isEmpty())
        return;
    connectSignals();

    // AboutToShow first: apps like Electron fill submenus only when asked.
    auto msg = QDBusMessage::createMethodCall(m_service, m_menuPath, kMenuInterface, QStringLiteral("AboutToShow"));
    msg << m_parentId;
    setLoading(true);
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg, 500), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *w) {
        w->deleteLater();
        fetch();   // also when AboutToShow is not implemented
    });
}

void DBusMenuModel::fetch()
{
    auto msg = QDBusMessage::createMethodCall(m_service, m_menuPath, kMenuInterface, QStringLiteral("GetLayout"));
    msg << m_parentId << 1 << QStringList();
    const quint64 serial = ++m_fetchSerial;
    setLoading(true);
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, serial](QDBusPendingCallWatcher *w) {
        w->deleteLater();
        if (serial != m_fetchSerial)
            return;   // a newer fetch is in flight
        setLoading(false);
        const QDBusMessage reply = w->reply();
        if (reply.type() == QDBusMessage::ErrorMessage || reply.arguments().size() < 2) {
            qCWarning(lcMenu) << "GetLayout failed for" << m_service << m_menuPath << reply.errorMessage();
            return;
        }
        const QList<Entry> entries = parseChildren(reply.arguments().at(1).value<QDBusArgument>());
        beginResetModel();
        m_entries = entries;
        endResetModel();
        Q_EMIT layoutChanged();
    });
}

void DBusMenuModel::sendEvent(int id, const QString &event)
{
    if (m_service.isEmpty() || m_menuPath.isEmpty())
        return;
    auto msg = QDBusMessage::createMethodCall(m_service, m_menuPath, kMenuInterface, QStringLiteral("Event"));
    msg << id << event << QVariant::fromValue(QDBusVariant(0)) << uint(QDateTime::currentSecsSinceEpoch());
    QDBusConnection::sessionBus().asyncCall(msg);
}

void DBusMenuModel::trigger(int row)
{
    if (row < 0 || row >= m_entries.size())
        return;
    const Entry &e = m_entries.at(row);
    if (e.enabled && !e.separator && !e.submenu)
        sendEvent(e.id, QStringLiteral("clicked"));
}

void DBusMenuModel::opened()
{
    sendEvent(m_parentId, QStringLiteral("opened"));
}

void DBusMenuModel::closed()
{
    sendEvent(m_parentId, QStringLiteral("closed"));
}

// "_File" -> "File", "Save __As" -> "Save _As" (dbusmenu uses '_' for mnemonics).
QString DBusMenuModel::stripMnemonic(const QString &label)
{
    QString out;
    out.reserve(label.size());
    for (qsizetype i = 0; i < label.size(); ++i) {
        if (label.at(i) == QLatin1Char('_')) {
            if (i + 1 < label.size() && label.at(i + 1) == QLatin1Char('_')) {
                out += QLatin1Char('_');
                ++i;
            }
            continue;
        }
        out += label.at(i);
    }
    return out;
}

// [["Control", "q"]] -> "Ctrl+Q". Only the first key sequence is shown.
QString DBusMenuModel::shortcutText(const QList<QStringList> &shortcut)
{
    if (shortcut.isEmpty())
        return {};
    QStringList parts;
    for (const QString &key : shortcut.first()) {
        if (key == QLatin1String("Control"))
            parts << QStringLiteral("Ctrl");
        else if (key == QLatin1String("Super"))
            parts << QStringLiteral("Meta");
        else if (key.size() == 1)
            parts << key.toUpper();
        else
            parts << key;
    }
    return parts.join(QLatin1Char('+'));
}

static QVariantMap readProperties(const QDBusArgument &arg)
{
    QVariantMap props;
    arg.beginMap();
    while (!arg.atEnd()) {
        QString key;
        QDBusVariant value;
        arg.beginMapEntry();
        arg >> key >> value;
        arg.endMapEntry();
        props.insert(key, value.variant());
    }
    arg.endMap();
    return props;
}

static QList<QStringList> readShortcut(const QVariant &value)
{
    QList<QStringList> result;
    if (!value.canConvert<QDBusArgument>())
        return result;
    const QDBusArgument arg = value.value<QDBusArgument>();
    arg.beginArray();
    while (!arg.atEnd()) {
        QStringList keys;
        arg >> keys;
        result << keys;
    }
    arg.endArray();
    return result;
}

static DBusMenuModel::Entry toEntry(int id, const QVariantMap &p)
{
    DBusMenuModel::Entry e;
    e.id = id;
    e.separator = p.value(QStringLiteral("type")).toString() == QLatin1String("separator");
    e.label = DBusMenuModel::stripMnemonic(p.value(QStringLiteral("label")).toString());
    e.enabled = p.value(QStringLiteral("enabled"), true).toBool();
    e.toggleType = p.value(QStringLiteral("toggle-type")).toString();
    e.checked = p.value(QStringLiteral("toggle-state"), 0).toInt() == 1;
    e.submenu = p.value(QStringLiteral("children-display")).toString() == QLatin1String("submenu");
    e.shortcut = DBusMenuModel::shortcutText(readShortcut(p.value(QStringLiteral("shortcut"))));

    const QString iconName = p.value(QStringLiteral("icon-name")).toString();
    if (!iconName.isEmpty())
        e.icon = QIcon::fromTheme(iconName);
    if (e.icon.isNull()) {
        const QByteArray png = p.value(QStringLiteral("icon-data")).toByteArray();
        if (!png.isEmpty()) {
            QImage image;
            if (image.loadFromData(png))
                e.icon = QIcon(QPixmap::fromImage(image));
        }
    }
    return e;
}

// layout = (ia{sv}av): the parent node; its children are (ia{sv}av) structs wrapped in variants.
QList<DBusMenuModel::Entry> DBusMenuModel::parseChildren(const QDBusArgument &layout)
{
    QList<Entry> entries;
    int parentId = 0;
    layout.beginStructure();
    layout >> parentId;
    readProperties(layout);
    layout.beginArray();
    while (!layout.atEnd()) {
        QDBusVariant childVariant;
        layout >> childVariant;
        const QDBusArgument child = childVariant.variant().value<QDBusArgument>();
        int id = 0;
        child.beginStructure();
        child >> id;
        const QVariantMap props = readProperties(child);
        // Grandchildren are skipped (we fetch one level at a time), but if an app sends
        // them anyway without setting children-display, they still mark a submenu.
        bool hasChildren = false;
        child.beginArray();
        while (!child.atEnd()) {
            QDBusVariant ignored;
            child >> ignored;
            hasChildren = true;
        }
        child.endArray();
        child.endStructure();

        if (!props.value(QStringLiteral("visible"), true).toBool())
            continue;
        Entry e = toEntry(id, props);
        e.submenu = e.submenu || hasChildren;
        entries << e;
    }
    layout.endArray();
    layout.endStructure();

    // Drop leading, trailing and doubled separators (common after hiding items).
    QList<Entry> cleaned;
    for (const Entry &e : std::as_const(entries)) {
        if (e.separator && (cleaned.isEmpty() || cleaned.last().separator))
            continue;
        cleaned << e;
    }
    while (!cleaned.isEmpty() && cleaned.last().separator)
        cleaned.removeLast();
    return cleaned;
}
