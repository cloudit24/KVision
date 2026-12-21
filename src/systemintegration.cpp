#include "systemintegration.h"
#include "appedition.h"

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStandardPaths>
#include <QTextStream>

#ifdef KVISION_HAS_DBUS
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusUnixFileDescriptor>
#include <unistd.h>
#endif

#ifdef Q_OS_WIN
#include <windows.h>
#endif

namespace {
const char kAppName[] = "KVision";
const char kReason[] = "Live camera view";
// org.gnome.SessionManager.Inhibit flags: 4 = suspend, 8 = idle (screen blanking / screensaver).
const quint32 kGnomeInhibitSuspendAndIdle = 4 | 8;
}

SystemIntegration::SystemIntegration(QObject *parent)
    : QObject(parent)
{
}

SystemIntegration::~SystemIntegration()
{
    release();
}

void SystemIntegration::setKeepAwake(bool on)
{
    if (m_keepAwake == on) {
        return;
    }
    m_keepAwake = on;
    if (on) {
        acquire();
    } else {
        release();
    }
    emit keepAwakeChanged();
}

bool SystemIntegration::keepAwakeActive() const
{
    return m_screenSaverCookie != 0 || m_gnomeCookie != 0 || m_logindFd >= 0 || m_windowsActive;
}

void SystemIntegration::acquire()
{
#ifdef KVISION_HAS_DBUS
    QDBusConnection session = QDBusConnection::sessionBus();
    if (session.isConnected()) {
        // KDE, XFCE, LXQt, Cinnamon, MATE and GNOME (through its compatibility service).
        const QStringList paths = {QStringLiteral("/org/freedesktop/ScreenSaver"), QStringLiteral("/ScreenSaver")};
        for (const QString &path : paths) {
            QDBusInterface iface(QStringLiteral("org.freedesktop.ScreenSaver"), path,
                                 QStringLiteral("org.freedesktop.ScreenSaver"), session);
            if (!iface.isValid()) {
                continue;
            }
            QDBusReply<quint32> reply = iface.call(QStringLiteral("Inhibit"), QString::fromLatin1(kAppName),
                                                   QString::fromLatin1(kReason));
            if (reply.isValid()) {
                m_screenSaverCookie = reply.value();
                m_screenSaverService = path;
                break;
            }
        }

        // GNOME: also blocks automatic suspend, which the ScreenSaver interface does not.
        QDBusInterface gnome(QStringLiteral("org.gnome.SessionManager"), QStringLiteral("/org/gnome/SessionManager"),
                             QStringLiteral("org.gnome.SessionManager"), session);
        if (gnome.isValid()) {
            QDBusReply<quint32> reply = gnome.call(QStringLiteral("Inhibit"), QString::fromLatin1(kAppName), quint32(0),
                                                   QString::fromLatin1(kReason), kGnomeInhibitSuspendAndIdle);
            if (reply.isValid()) {
                m_gnomeCookie = reply.value();
            }
        }
    }

    // systemd-logind: blocks suspend and idle actions for every desktop (or none).
    QDBusConnection system = QDBusConnection::systemBus();
    if (system.isConnected()) {
        QDBusInterface logind(QStringLiteral("org.freedesktop.login1"), QStringLiteral("/org/freedesktop/login1"),
                              QStringLiteral("org.freedesktop.login1.Manager"), system);
        if (logind.isValid()) {
            QDBusReply<QDBusUnixFileDescriptor> reply = logind.call(
                QStringLiteral("Inhibit"), QStringLiteral("sleep:idle"), QString::fromLatin1(kAppName),
                QString::fromLatin1(kReason), QStringLiteral("block"));
            if (reply.isValid() && reply.value().isValid()) {
                m_logindFd = ::dup(reply.value().fileDescriptor());
            }
        }
    }

    qInfo().noquote() << QStringLiteral("[KeepAwake] %1 (screensaver: %2, gnome-session: %3, logind sleep/idle: %4)")
                             .arg(keepAwakeActive() ? QStringLiteral("active") : QStringLiteral("NOT active - no inhibitor service answered"))
                             .arg(m_screenSaverCookie ? QStringLiteral("yes") : QStringLiteral("no"))
                             .arg(m_gnomeCookie ? QStringLiteral("yes") : QStringLiteral("no"))
                             .arg(m_logindFd >= 0 ? QStringLiteral("yes") : QStringLiteral("no"));
#elif defined(Q_OS_WIN)
    m_windowsActive = SetThreadExecutionState(ES_CONTINUOUS | ES_DISPLAY_REQUIRED | ES_SYSTEM_REQUIRED) != 0;
    qInfo() << "[KeepAwake]" << (m_windowsActive ? "active" : "NOT active");
#endif
}

void SystemIntegration::release()
{
#ifdef KVISION_HAS_DBUS
    if (m_screenSaverCookie != 0) {
        QDBusInterface iface(QStringLiteral("org.freedesktop.ScreenSaver"), m_screenSaverService,
                             QStringLiteral("org.freedesktop.ScreenSaver"), QDBusConnection::sessionBus());
        iface.call(QStringLiteral("UnInhibit"), m_screenSaverCookie);
        m_screenSaverCookie = 0;
    }
    if (m_gnomeCookie != 0) {
        QDBusInterface gnome(QStringLiteral("org.gnome.SessionManager"), QStringLiteral("/org/gnome/SessionManager"),
                             QStringLiteral("org.gnome.SessionManager"), QDBusConnection::sessionBus());
        gnome.call(QStringLiteral("Uninhibit"), m_gnomeCookie);
        m_gnomeCookie = 0;
    }
    if (m_logindFd >= 0) {
        ::close(m_logindFd);
        m_logindFd = -1;
    }
#elif defined(Q_OS_WIN)
    if (m_windowsActive) {
        SetThreadExecutionState(ES_CONTINUOUS);
        m_windowsActive = false;
    }
#endif
}

bool SystemIntegration::startAtLoginSupported()
{
#if defined(Q_OS_LINUX)
    return true;
#else
    return false;
#endif
}

QString SystemIntegration::autostartFilePath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
           + QStringLiteral("/autostart/kvision.desktop");
}

bool SystemIntegration::startAtLogin() const
{
    return startAtLoginSupported() && QFileInfo::exists(autostartFilePath());
}

void SystemIntegration::setStartAtLogin(bool on)
{
    if (!startAtLoginSupported() || startAtLogin() == on) {
        return;
    }
    const QString path = autostartFilePath();
    if (!on) {
        if (!QFile::remove(path)) {
            qWarning() << "[Autostart] Could not remove" << path;
        }
        emit startAtLoginChanged();
        return;
    }

    // Same command the installer writes; quoted per the Desktop Entry spec when needed.
    QString exec;
    const QString flatpakId = qEnvironmentVariable("FLATPAK_ID");
    const QString appImage = qEnvironmentVariable("APPIMAGE");
    if (!flatpakId.isEmpty()) {
        exec = QStringLiteral("flatpak run %1").arg(flatpakId);
    } else {
        QString binary = appImage.isEmpty() ? QCoreApplication::applicationFilePath() : appImage;
        if (binary.contains(QLatin1Char(' '))) {
            binary = QLatin1Char('"') + binary + QLatin1Char('"');
        }
        exec = binary;
    }
    exec += QStringLiteral(" --full-screen");

    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        qWarning() << "[Autostart] Could not write" << path << file.errorString();
        return;
    }
    QTextStream out(&file);
    out << "[Desktop Entry]\n"
        << "Type=Application\n"
        << "Name=KVision" << appEditionSuffix() << "\n"
        << "Comment=Open KVision" << appEditionSuffix() << " full screen at login\n"
        << "Exec=" << exec << "\n"
        << "Icon=kvision\n"
        << "Terminal=false\n"
        << "X-GNOME-Autostart-enabled=true\n"
        << "X-GNOME-Autostart-Delay=5\n";
    file.close();
    qInfo() << "[Autostart] Wrote" << path;
    emit startAtLoginChanged();
}
