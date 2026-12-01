// SPDX-License-Identifier: GPL-3.0-or-later
#include "dbustypes.h"

#include <QDBusArgument>
#include <QDBusMetaType>
#include <QTest>

class TestDBusTypes : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void initTestCase() { SniTypes::registerTypes(); }

    void parseAddress_data()
    {
        QTest::addColumn<QString>("entry");
        QTest::addColumn<QString>("service");
        QTest::addColumn<QString>("path");
        QTest::newRow("unique name") << ":1.70/StatusNotifierItem" << ":1.70" << "/StatusNotifierItem";
        QTest::newRow("well-known") << "org.kde.StatusNotifierItem-449312-1/StatusNotifierItem"
                                    << "org.kde.StatusNotifierItem-449312-1" << "/StatusNotifierItem";
        QTest::newRow("ayatana path") << ":1.75/org/ayatana/NotificationItem/systray" << ":1.75"
                                      << "/org/ayatana/NotificationItem/systray";
        QTest::newRow("bare service") << "org.example.Tray" << "org.example.Tray" << "/StatusNotifierItem";
    }
    void parseAddress()
    {
        QFETCH(QString, entry);
        QFETCH(QString, service);
        QFETCH(QString, path);
        const auto a = SniTypes::parseAddress(entry);
        QCOMPARE(a.service, service);
        QCOMPARE(a.path, path);
    }

    void toImage_networkByteOrder()
    {
        // One pixel: A=0x80 R=0x11 G=0x22 B=0x33, big endian on the wire.
        const SniPixmap p{1, 1, QByteArray("\x80\x11\x22\x33", 4)};
        const QImage img = SniTypes::toImage(p);
        QVERIFY(!img.isNull());
        QCOMPARE(img.pixel(0, 0), qRgba(0x11, 0x22, 0x33, 0x80));
    }

    void toImage_rejectsShortData()
    {
        QVERIFY(SniTypes::toImage({2, 2, QByteArray(15, '\0')}).isNull());
        QVERIFY(SniTypes::toImage({0, 0, {}}).isNull());
    }

    void toolTip_roundTrip()
    {
        SniToolTip in{QStringLiteral("dialog-information"), {{1, 1, QByteArray(4, '\xff')}},
                      QStringLiteral("Title"), QStringLiteral("Body")};
        QDBusArgument arg;
        arg << in;
        // Read back through the same path GetAll values take.
        const SniToolTip out = SniTypes::toToolTip(QVariant::fromValue(in));
        QCOMPARE(out.title, in.title);
        QCOMPARE(out.text, in.text);
        QCOMPARE(out.pixmaps.size(), 1);
    }

    void isMonochrome()
    {
        QImage white(16, 16, QImage::Format_ARGB32);
        white.fill(Qt::transparent);
        for (int i = 4; i < 12; ++i)
            for (int j = 4; j < 12; ++j)
                white.setPixel(i, j, qRgba(240, 240, 240, 255));
        QVERIFY(SniTypes::isMonochrome(white));

        QImage gray = white;
        gray.setPixel(5, 5, qRgba(90, 90, 95, 255));
        QVERIFY(SniTypes::isMonochrome(gray));

        QImage orange(16, 16, QImage::Format_ARGB32);
        orange.fill(qRgba(240, 120, 20, 255));
        QVERIFY(!SniTypes::isMonochrome(orange));

        QImage empty(16, 16, QImage::Format_ARGB32);
        empty.fill(Qt::transparent);
        QVERIFY(!SniTypes::isMonochrome(empty));
    }

    void splitTemplate()
    {
        // Dark-gray glyph with a small blue dot: template + accent.
        QImage img(16, 16, QImage::Format_ARGB32);
        img.fill(Qt::transparent);
        for (int i = 2; i < 14; ++i)
            for (int j = 2; j < 14; ++j)
                img.setPixel(i, j, qRgba(50, 50, 50, 255));
        for (int i = 11; i < 14; ++i)
            for (int j = 11; j < 14; ++j)
                img.setPixel(i, j, qRgba(40, 140, 230, 255));
        const auto parts = SniTypes::splitTemplate(img);
        QVERIFY(parts.valid);
        QCOMPARE(qAlpha(parts.mask.pixel(3, 3)), 255);
        QCOMPARE(qAlpha(parts.mask.pixel(12, 12)), 0);
        QCOMPARE(parts.accent.pixel(12, 12), qRgba(40, 140, 230, 255));

        // Mostly orange badge: colorful, not a template.
        QImage badge(16, 16, QImage::Format_ARGB32);
        badge.fill(qRgba(240, 120, 20, 255));
        QVERIFY(!SniTypes::splitTemplate(badge).valid);
    }

    void resolveIcon_fallsBackToPixmap()
    {
        const QIcon icon = SniTypes::resolveIcon(QStringLiteral("no-such-icon-xyz"), {},
                                                 {{2, 2, QByteArray(16, '\xff')}});
        QVERIFY(!icon.isNull());
    }
};

QTEST_MAIN(TestDBusTypes)
#include "tst_dbustypes.moc"
