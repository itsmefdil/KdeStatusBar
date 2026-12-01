// SPDX-License-Identifier: GPL-3.0-or-later
// Dev tool: print the root menu (and first-level submenus) of every registered tray app,
// parsed through DBusMenuModel exactly as the widget sees it.
#include "dbusmenumodel.h"
#include "dbustypes.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusReply>
#include <QDBusVariant>
#include <QGuiApplication>
#include <QSignalSpy>
#include <QTextStream>

static QTextStream out(stdout);

static void dumpLevel(const QString &service, const QString &path, int parentId, int depth)
{
    DBusMenuModel model;
    model.setService(service);
    model.setMenuPath(path);
    model.setParentId(parentId);
    QSignalSpy spy(&model, &DBusMenuModel::layoutChanged);
    model.componentComplete();
    if (!spy.wait(2000)) {
        out << QString(depth * 2, QLatin1Char(' ')) << "(no reply)\n";
        return;
    }
    for (int row = 0; row < model.rowCount(); ++row) {
        const auto idx = model.index(row);
        const QString indent(depth * 2 + 2, QLatin1Char(' '));
        if (idx.data(DBusMenuModel::IsSeparatorRole).toBool()) {
            out << indent << "----\n";
            continue;
        }
        out << indent << idx.data(DBusMenuModel::LabelRole).toString();
        const QString toggle = idx.data(DBusMenuModel::ToggleTypeRole).toString();
        if (!toggle.isEmpty())
            out << "  [" << toggle << (idx.data(DBusMenuModel::CheckedRole).toBool() ? " on]" : " off]");
        if (!idx.data(DBusMenuModel::EnabledRole).toBool())
            out << "  (disabled)";
        if (idx.data(DBusMenuModel::HasIconRole).toBool())
            out << "  (icon)";
        const QString sc = idx.data(DBusMenuModel::ShortcutRole).toString();
        if (!sc.isEmpty())
            out << "  " << sc;
        const bool sub = idx.data(DBusMenuModel::HasSubmenuRole).toBool();
        out << (sub ? "  >" : "") << "\n";
        out.flush();
        if (sub && depth < 1)
            dumpLevel(service, path, idx.data(DBusMenuModel::ItemIdRole).toInt(), depth + 1);
    }
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    SniTypes::registerTypes();
    auto bus = QDBusConnection::sessionBus();

    auto get = QDBusMessage::createMethodCall(QStringLiteral("org.kde.StatusNotifierWatcher"),
                                              QStringLiteral("/StatusNotifierWatcher"),
                                              QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Get"));
    get << QStringLiteral("org.kde.StatusNotifierWatcher") << QStringLiteral("RegisteredStatusNotifierItems");
    const QDBusReply<QDBusVariant> items = bus.call(get);

    for (const QString &entry : items.value().variant().toStringList()) {
        const auto a = SniTypes::parseAddress(entry);
        auto props = QDBusMessage::createMethodCall(a.service, a.path, QStringLiteral("org.freedesktop.DBus.Properties"),
                                                    QStringLiteral("GetAll"));
        props << QStringLiteral("org.kde.StatusNotifierItem");
        const QDBusReply<QVariantMap> p = bus.call(props);
        const QString id = p.value().value(QStringLiteral("Id")).toString();
        const QVariant menu = p.value().value(QStringLiteral("Menu"));
        const QString menuPath = menu.canConvert<QDBusObjectPath>() ? menu.value<QDBusObjectPath>().path() : menu.toString();
        out << "== " << id << "  (" << a.service << " " << menuPath << ")\n";
        out.flush();
        if (menuPath.isEmpty() || menuPath == QLatin1String("/"))
            out << "  (no menu)\n";
        else
            dumpLevel(a.service, menuPath, 0, 0);
    }
    return 0;
}
