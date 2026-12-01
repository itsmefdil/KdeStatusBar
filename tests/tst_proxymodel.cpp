// SPDX-License-Identifier: GPL-3.0-or-later
#include "sniitemsmodel.h"   // role enum only
#include "sniproxymodel.h"

#include <QStandardItemModel>
#include <QTest>

class TestProxyModel : public QObject
{
    Q_OBJECT

    QStandardItemModel source;

    void add(const QString &key, const QString &title, const QString &category, const QString &status = QStringLiteral("Active"))
    {
        auto *item = new QStandardItem;
        item->setData(key, SniItemsModel::ItemKeyRole);
        item->setData(title, SniItemsModel::TitleRole);
        item->setData(category, SniItemsModel::CategoryRole);
        item->setData(status, SniItemsModel::StatusRole);
        source.appendRow(item);
    }

    static QStringList keys(const SniProxyModel &m)
    {
        QStringList out;
        for (int i = 0; i < m.rowCount(); ++i)
            out << m.index(i, 0).data(SniItemsModel::ItemKeyRole).toString();
        return out;
    }

private Q_SLOTS:
    void init()
    {
        source.clear();
        add("slack", "Slack", "Communications");
        add("telegram", "Telegram", "Communications");
        add("discover", "Discover", "SystemServices");
        add("fdm", "Free Download Manager", "ApplicationStatus");
        add("idle", "Idle App", "ApplicationStatus", "Passive");
    }

    void defaultOrder_byCategoryThenTitle()
    {
        SniProxyModel m;
        m.setItems(&source);
        QCOMPARE(keys(m), QStringList({"fdm", "slack", "telegram", "discover"}));
    }

    void savedOrderWins_newItemsAfter()
    {
        SniProxyModel m;
        m.setItems(&source);
        m.setItemOrder({"telegram", "discover"});
        QCOMPARE(keys(m), QStringList({"telegram", "discover", "fdm", "slack"}));
    }

    void sections()
    {
        SniProxyModel visible, overflow, all;
        for (auto *m : {&visible, &overflow, &all}) {
            m->setItems(&source);
            m->setHiddenItems({"slack"});
            m->setNeverItems({"discover"});
        }
        overflow.setSection(SniProxyModel::Overflow);
        all.setSection(SniProxyModel::All);
        QCOMPARE(keys(visible), QStringList({"fdm", "telegram"}));
        QCOMPARE(keys(overflow), QStringList({"idle", "slack"}));   // Passive goes to overflow too
        QCOMPARE(all.rowCount(), 5);
    }

    void statusChangeMovesItem()
    {
        SniProxyModel visible;
        visible.setItems(&source);
        QCOMPARE(visible.count(), 4);
        source.item(4)->setData(QStringLiteral("Active"), SniItemsModel::StatusRole);
        QCOMPARE(visible.count(), 5);
    }
};

QTEST_MAIN(TestProxyModel)
#include "tst_proxymodel.moc"
