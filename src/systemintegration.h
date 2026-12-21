#ifndef SYSTEMINTEGRATION_H
#define SYSTEMINTEGRATION_H

#include <QObject>
#include <QString>

// Desktop integration for an unattended camera station:
//  - keepAwake: blocks screen blanking, the screensaver and idle suspend while KVision runs
//    (D-Bus on Linux, SetThreadExecutionState on Windows). Released on exit or when switched off.
//  - startAtLogin: an XDG autostart entry (~/.config/autostart/kvision.desktop) that opens
//    KVision full screen when the user logs in (Linux only).
class SystemIntegration : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool keepAwake READ keepAwake WRITE setKeepAwake NOTIFY keepAwakeChanged)
    Q_PROPERTY(bool keepAwakeActive READ keepAwakeActive NOTIFY keepAwakeChanged)
    Q_PROPERTY(bool startAtLogin READ startAtLogin WRITE setStartAtLogin NOTIFY startAtLoginChanged)
    Q_PROPERTY(bool startAtLoginSupported READ startAtLoginSupported CONSTANT)

public:
    explicit SystemIntegration(QObject *parent = nullptr);
    ~SystemIntegration() override;

    bool keepAwake() const { return m_keepAwake; }
    void setKeepAwake(bool on);
    // True when at least one inhibitor was granted by the desktop / system.
    bool keepAwakeActive() const;

    bool startAtLogin() const;
    void setStartAtLogin(bool on);
    static bool startAtLoginSupported();
    static QString autostartFilePath();

signals:
    void keepAwakeChanged();
    void startAtLoginChanged();

private:
    void acquire();
    void release();

    bool m_keepAwake = false;
    // Linux: cookies from org.freedesktop.ScreenSaver / org.gnome.SessionManager and the
    // logind inhibitor file descriptor (the lock is held while the fd stays open).
    quint32 m_screenSaverCookie = 0;
    QString m_screenSaverService;
    quint32 m_gnomeCookie = 0;
    int m_logindFd = -1;
    bool m_windowsActive = false;
};

#endif // SYSTEMINTEGRATION_H
