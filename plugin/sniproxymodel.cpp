// SPDX-License-Identifier: GPL-3.0-or-later
#include "sniproxymodel.h"
#include "sniitemsmodel.h"

SniProxyModel::SniProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    setDynamicSortFilter(true);
    // Status changes (Active <-> Passive) move items between sections.
    setFilterRole(SniItemsModel::StatusRole);
    connect(this, &QAbstractItemModel::rowsInserted, this, &SniProxyModel::countChanged);
    connect(this, &QAbstractItemModel::rowsRemoved, this, &SniProxyModel::countChanged);
    connect(this, &QAbstractItemModel::modelReset, this, &SniProxyModel::countChanged);
    connect(this, &QAbstractItemModel::layoutChanged, this, &SniProxyModel::countChanged);
    sort(0);
}

void SniProxyModel::setItems(QAbstractItemModel *model)
{
    if (sourceModel() == model)
        return;
    setSourceModel(model);
    sort(0);
    Q_EMIT itemsChanged();
    Q_EMIT countChanged();
}

void SniProxyModel::setSection(Section section)
{
    if (m_section == section)
        return;
    beginFilterUpdate();
    m_section = section;
    endFilterUpdate();
    Q_EMIT sectionChanged();
}

void SniProxyModel::setItemOrder(const QStringList &order)
{
    if (m_order == order)
        return;
    m_order = order;
    Q_EMIT itemOrderChanged();
    invalidate();
}

void SniProxyModel::setHiddenItems(const QStringList &hidden)
{
    if (m_hidden == hidden)
        return;
    beginFilterUpdate();
    m_hidden = hidden;
    endFilterUpdate();
    Q_EMIT hiddenItemsChanged();
}

void SniProxyModel::setNeverItems(const QStringList &never)
{
    if (m_never == never)
        return;
    beginFilterUpdate();
    m_never = never;
    endFilterUpdate();
    Q_EMIT neverItemsChanged();
}

// Qt 6.10 replaced invalidateFilter() with begin/endFilterChange() around the change.
void SniProxyModel::beginFilterUpdate()
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    beginFilterChange();
#endif
}

void SniProxyModel::endFilterUpdate()
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
    invalidateFilter();
#endif
    Q_EMIT countChanged();
}

int SniProxyModel::categoryRank(const QString &category)
{
    static const QStringList order{QStringLiteral("ApplicationStatus"), QStringLiteral("Communications"),
                                   QStringLiteral("SystemServices"), QStringLiteral("Hardware")};
    const int i = int(order.indexOf(category));
    return i < 0 ? int(order.size()) : i;
}

bool SniProxyModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const
{
    if (m_section == All)
        return true;
    const QModelIndex idx = sourceModel()->index(sourceRow, 0, sourceParent);
    const QString key = idx.data(SniItemsModel::ItemKeyRole).toString();
    if (m_never.contains(key))
        return false;
    const bool hidden = m_hidden.contains(key)
        || idx.data(SniItemsModel::StatusRole).toString() == QLatin1String("Passive");
    return m_section == Overflow ? hidden : !hidden;
}

bool SniProxyModel::lessThan(const QModelIndex &left, const QModelIndex &right) const
{
    const QString lk = left.data(SniItemsModel::ItemKeyRole).toString();
    const QString rk = right.data(SniItemsModel::ItemKeyRole).toString();
    const int li = int(m_order.indexOf(lk));
    const int ri = int(m_order.indexOf(rk));
    // Saved positions first, in saved order; new items after, by category then title.
    if (li >= 0 || ri >= 0) {
        if (li < 0) return false;
        if (ri < 0) return true;
        return li < ri;
    }
    const int lc = categoryRank(left.data(SniItemsModel::CategoryRole).toString());
    const int rc = categoryRank(right.data(SniItemsModel::CategoryRole).toString());
    if (lc != rc)
        return lc < rc;
    return QString::localeAwareCompare(left.data(SniItemsModel::TitleRole).toString(),
                                       right.data(SniItemsModel::TitleRole).toString()) < 0;
}
