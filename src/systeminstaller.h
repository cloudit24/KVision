#ifndef SYSTEMINSTALLER_H
#define SYSTEMINSTALLER_H

#include <QNetworkAccessManager>
#include <QObject>
#include <QProcess>
#include <QTemporaryDir>
#include <memory>

// Runs the release installer (tools/install_deb.sh) from inside the app:
//  - installUpdate(tag): downloads install.sh of that release and installs its package
//  - installGpuDriver(): runs the packaged copy with --gpu-driver
//  - setRemotePort(): opens or closes the remote-control port in the firewall, for the local network
// Root rights come from pkexec, so the desktop shows its own password prompt; KVision never sees the
// password. Only available for installs made from the .deb package (see supported()).
class SystemInstaller : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool supported READ supported CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString task READ task NOTIFY stateChanged)   // "" | "update" | "gpu" | "remote-port"
    Q_PROPERTY(QString state READ state NOTIFY stateChanged) // "idle" | "downloading" | "installing" | "done" | "cancelled" | "failed"
    Q_PROPERTY(QString manualCommand READ manualCommand NOTIFY stateChanged)

public:
    explicit SystemInstaller(QObject *parent = nullptr);

    bool supported() const { return m_supported; }
    bool busy() const { return m_state == QLatin1String("downloading") || m_state == QLatin1String("installing"); }
    QString task() const { return m_task; }
    QString state() const { return m_state; }
    // Terminal command that does the same job, shown when the in-app install fails.
    QString manualCommand() const { return m_manualCommand; }

    Q_INVOKABLE void installUpdate(const QString &tag);
    Q_INVOKABLE void installGpuDriver();
    Q_INVOKABLE void setRemotePort(int port, bool open);
    // Starts KVision again once this process has exited. The caller saves settings and quits.
    Q_INVOKABLE void relaunchAfterExit();

signals:
    void stateChanged();

private:
    void setState(const QString &state);
    void runAsRoot(const QString &script, const QStringList &options);

    const QString m_binary;
    bool m_supported = false;
    QString m_task;
    QString m_state = QStringLiteral("idle");
    QString m_manualCommand;
    QNetworkAccessManager m_network;
    QProcess m_process;
    std::unique_ptr<QTemporaryDir> m_tempDir;
};

#endif // SYSTEMINSTALLER_H
