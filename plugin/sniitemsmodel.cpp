// SPDX-License-Identifier: GPL-3.0-or-later
#include "sniitemsmodel.h"
#include "sniwatcherclient.h"
#include "statusnotifieritem.h"

#include <QSet>

SniItemsModel::SniItemsModel(QObject *parent)
    : QAbstractListModel(parent)
    , m_watcher(new SniWatcherClient(this))
{
    connect(m_watcher, &SniWatcherClient::itemsReset, this, &SniItemsModel::reset);
    connect(m_watcher, &SniWatcherClient::itemRegistered, this, &SniItemsModel::add);
    connect(m_watcher, &SniWatcherClient::itemUnregistered, this, &SniItemsModel::remove);
    connect(m_watcher, &SniWatcherClient::connectedChanged, this, &SniItemsModel::watcherAvailableChanged);
}

bool SniItemsModel::watcherAvailable() const
{
    return m_watcher->isConnected();
}

int SniItemsModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_items.size());
}

QHash<int, QByteArray> SniItemsModel::roleNames() const
{
    return {
        {EntryRole, "entry"},
        {ItemIdRole, "itemId"},
        {TitleRole, "title"},
        {CategoryRole, "category"},
        {StatusRole, "status"},
        {IconRole, "icon"},
        {AttentionIconRole, "attentionIcon"},
        {OverlayIconRole, "overlayIcon"},
        {IconRevisionRole, "iconRevision"},
        {IconIsMonochromeRole, "iconIsMonochrome"},
        {IconIsSymbolicRole, "iconIsSymbolic"},
        {IconMaskRole, "iconMask"},
        {IconAccentRole, "iconAccent"},
        {ToolTipTitleRole, "toolTipTitle"},
        {ToolTipTextRole, "toolTipText"},
        {ItemIsMenuRole, "itemIsMenu"},
        {HasMenuRole, "hasMenu"},
        {MenuPathRole, "menuPath"},
        {ServiceRole, "service"},
        {ItemKeyRole, "itemKey"},
    };
}

QVariant SniItemsModel::data(const QModelIndex &index, int role) const
{
    const StatusNotifierItem *item = itemAt(index.row());
    if (!item || index.parent().isValid())
        return {};
    switch (role) {
    case Qt::DisplayRole:
    case TitleRole: return item->title();
    case EntryRole: return item->entry();
    case ItemIdRole: return item->id();
    case CategoryRole: return item->category();
    case StatusRole: return item->status();
    case IconRole: return item->iconSource();
    case AttentionIconRole: return item->attentionIconSource();
    case OverlayIconRole: return item->overlayIcon();
    case IconRevisionRole: return item->iconRevision();
    case IconIsMonochromeRole: return item->iconIsMonochrome();
    case IconIsSymbolicRole: return item->iconIsSymbolic();
    case IconMaskRole: return item->iconMask().isNull() ? QVariant() : QVariant(item->iconMask());
    case IconAccentRole: return item->iconAccent().isNull() ? QVariant() : QVariant(item->iconAccent());
    case ToolTipTitleRole: return item->toolTipTitle();
    case ToolTipTextRole: return item->toolTipText();
    case ItemIsMenuRole: return item->itemIsMenu();
    case HasMenuRole: return !item->menuPath().isEmpty();
    case MenuPathRole: return item->menuPath();
    case ServiceRole: return item->service();
    case ItemKeyRole: return keyFor(item->id(), item->title());
    }
    return {};
}

StatusNotifierItem *SniItemsModel::itemAt(int row) const
{
    return (row >= 0 && row < m_items.size()) ? m_items.at(row) : nullptr;
}

void SniItemsModel::reset(const QStringList &entries)
{
    const QSet<QString> wanted(entries.cbegin(), entries.cend());
    const QStringList known = m_all.keys();
    for (const QString &entry : known) {
        if (!wanted.contains(entry))
            remove(entry);
    }
    for (const QString &entry : entries)
        add(entry);
}

void SniItemsModel::add(const QString &entry)
{
    if (entry.isEmpty() || m_all.contains(entry))
        return;
    auto *item = new StatusNotifierItem(entry, this);
    m_all.insert(entry, item);
    // Rows are only inserted once the properties arrived, so QML never sees an empty icon.
    connect(item, &StatusNotifierItem::ready, this, [this, item] { onItemReady(item); });
    connect(item, &StatusNotifierItem::changed, this, [this, item] { onItemChanged(item); });
    connect(item, &StatusNotifierItem::activateUnsupported, this, [this, item] {
        Q_EMIT activateUnsupported(item->entry());
    });
}

void SniItemsModel::remove(const QString &entry)
{
    StatusNotifierItem *item = m_all.take(entry);
    if (!item)
        return;
    const int row = int(m_items.indexOf(item));
    if (row >= 0) {
        beginRemoveRows({}, row, row);
        m_items.removeAt(row);
        endRemoveRows();
        Q_EMIT countChanged();
    }
    item->deleteLater();
}

void SniItemsModel::onItemReady(StatusNotifierItem *item)
{
    const int row = int(m_items.size());
    beginInsertRows({}, row, row);
    m_items.append(item);
    endInsertRows();
    Q_EMIT countChanged();
}

void SniItemsModel::onItemChanged(StatusNotifierItem *item)
{
    const int row = int(m_items.indexOf(item));
    if (row >= 0)
        Q_EMIT dataChanged(index(row), index(row));
}

StatusNotifierItem *SniItemsModel::readyItem(const QString &entry) const
{
    StatusNotifierItem *item = m_all.value(entry);
    return item && item->isReady() ? item : nullptr;
}

QString SniItemsModel::keyFor(const QString &id, const QString &title)
{
    return id.isEmpty() ? title : id;
}

void SniItemsModel::activate(const QString &entry, int x, int y, QWindow *window)
{
    if (auto *item = readyItem(entry))
        item->activate(x, y, window);
}

void SniItemsModel::secondaryActivate(const QString &entry, int x, int y, QWindow *window)
{
    if (auto *item = readyItem(entry))
        item->secondaryActivate(x, y, window);
}

void SniItemsModel::contextMenu(const QString &entry, int x, int y)
{
    if (auto *item = readyItem(entry))
        item->contextMenu(x, y);
}

void SniItemsModel::scroll(const QString &entry, int delta, const QString &orientation)
{
    if (auto *item = readyItem(entry))
        item->scroll(delta, orientation);
}
