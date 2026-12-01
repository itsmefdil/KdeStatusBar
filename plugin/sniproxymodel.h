// SPDX-License-Identifier: GPL-3.0-or-later
// Orders and filters SniItemsModel by the user's settings (docs/DESIGN.md §8):
// the bar uses one proxy for visible items and one for the overflow (hidden) items.
#pragma once

#include <QSortFilterProxyModel>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

class SniProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QAbstractItemModel *items READ sourceModel WRITE setItems NOTIFY itemsChanged)
    Q_PROPERTY(Section section READ section WRITE setSection NOTIFY sectionChanged)
    Q_PROPERTY(QStringList itemOrder READ itemOrder WRITE setItemOrder NOTIFY itemOrderChanged)
    Q_PROPERTY(QStringList hiddenItems READ hiddenItems WRITE setHiddenItems NOTIFY hiddenItemsChanged)
    Q_PROPERTY(QStringList neverItems READ neverItems WRITE setNeverItems NOTIFY neverItemsChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
    enum Section {
        Visible,    // shown in the bar
        Overflow,   // behind the chevron: user-hidden and Passive items
        All,        // everything, including "Never" (settings page)
    };
    Q_ENUM(Section)

    explicit SniProxyModel(QObject *parent = nullptr);

    void setItems(QAbstractItemModel *model);
    Section section() const { return m_section; }
    void setSection(Section section);
    QStringList itemOrder() const { return m_order; }
    void setItemOrder(const QStringList &order);
    QStringList hiddenItems() const { return m_hidden; }
    void setHiddenItems(const QStringList &hidden);
    QStringList neverItems() const { return m_never; }
    void setNeverItems(const QStringList &never);
    int count() const { return rowCount(); }

    // Category rank used when an item has no saved position (macOS-like: app status first).
    static int categoryRank(const QString &category);

Q_SIGNALS:
    void itemsChanged();
    void sectionChanged();
    void itemOrderChanged();
    void hiddenItemsChanged();
    void neverItemsChanged();
    void countChanged();

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;
    bool lessThan(const QModelIndex &left, const QModelIndex &right) const override;

private:
    void beginFilterUpdate();
    void endFilterUpdate();

    Section m_section = Visible;
    QStringList m_order, m_hidden, m_never;
};
