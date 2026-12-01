// SPDX-License-Identifier: GPL-3.0-or-later
#include "dbusmenumodel.h"

#include <QTest>

class TestDBusMenu : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void stripMnemonic_data()
    {
        QTest::addColumn<QString>("in");
        QTest::addColumn<QString>("out");
        QTest::newRow("plain") << "Quit" << "Quit";
        QTest::newRow("leading") << "_Quit" << "Quit";
        QTest::newRow("middle") << "Show _Window" << "Show Window";
        QTest::newRow("escaped") << "Save __As" << "Save _As";
        QTest::newRow("trailing") << "Odd_" << "Odd";
    }
    void stripMnemonic()
    {
        QFETCH(QString, in);
        QFETCH(QString, out);
        QCOMPARE(DBusMenuModel::stripMnemonic(in), out);
    }

    void shortcutText()
    {
        QCOMPARE(DBusMenuModel::shortcutText({}), QString());
        using Keys = QList<QStringList>;
        const auto keys = [](const char *joined) { return QString::fromLatin1(joined).split(QLatin1Char(' ')); };
        QCOMPARE(DBusMenuModel::shortcutText(Keys{keys("Control q")}), QStringLiteral("Ctrl+Q"));
        QCOMPARE(DBusMenuModel::shortcutText(Keys{keys("Control Shift n"), keys("F2")}), QStringLiteral("Ctrl+Shift+N"));
        QCOMPARE(DBusMenuModel::shortcutText(Keys{keys("Super space")}), QStringLiteral("Meta+space"));
    }

    void emptyModelIsSafe()
    {
        DBusMenuModel model;
        QCOMPARE(model.rowCount(), 0);
        model.trigger(0);    // out of range: no crash, no call
        model.trigger(-1);
        QVERIFY(!model.data(model.index(0), DBusMenuModel::LabelRole).isValid());
    }
};

QTEST_MAIN(TestDBusMenu)
#include "tst_dbusmenu.moc"
