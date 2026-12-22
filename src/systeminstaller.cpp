#include "systeminstaller.h"
#include "appedition.h"

#include <QCoreApplication>
#include <QDebug>
#include <QFile>
#include <QFileInfo>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QStandardPaths>

namespace {
const char kPackagedInstaller[] = "/usr/share/kvision/install_deb.sh";
const int kDownloadTimeoutMs = 30000;

// pkexec exit codes: 126 = the user dismissed the prompt, 127 = not authorised or no prompt available.
const int kPkexecDismissed = 126;
}

SystemInstaller::SystemInstaller(QObject *parent)
    : QObject(parent)
    , m_binary(QCoreApplication::applicationFilePath()) // read now: an update replaces the file on disk
{
#ifdef Q_OS_LINUX
    const bool fromDeb = m_binary == QLatin1String("/usr/bin/kvision")
                         && (QFileInfo::exists(QStringLiteral("/var/lib/dpkg/info/kvision.list"))
                             || QFileInfo::exists(QStringLiteral("/var/lib/dpkg/info/kvision:amd64.list")));
    m_supported = fromDeb && !QStandardPaths::findExecutable(QStringLiteral("pkexec")).isEmpty();
#endif

    m_process.setProcessChannelMode(QProcess::MergedChannels);
    connect(&m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            qWarning() << "[Installer] Could not start pkexec:" << m_process.errorString();
            setState(QStringLiteral("failed"));
        }
    });
    connect(&m_process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this,
            [this](int exitCode, QProcess::ExitStatus exitStatus) {
        const QString output = QString::fromLocal8Bit(m_process.readAll()).trimmed();
        m_tempDir.reset();
        if (exitStatus == QProcess::NormalExit && exitCode == 0) {
            qInfo().noquote() << "[Installer]" << m_task << "finished";
            setState(QStringLiteral("done"));
        } else if (exitStatus == QProcess::NormalExit && exitCode == kPkexecDismissed) {
            setState(QStringLiteral("cancelled"));
        } else {
            qWarning().noquote() << "[Installer]" << m_task << "failed with exit code" << exitCode << "\n" << output.right(2000);
            setState(QStringLiteral("failed"));
        }
    });
}

void SystemInstaller::setState(const QString &state)
{
    m_state = state;
    emit stateChanged();
}

void SystemInstaller::installUpdate(const QString &tag)
{
    static const QRegularExpression validTag(QStringLiteral("^v[0-9]+(\\.[0-9]+)*-[a-z]+\\.[0-9]+$"));
    if (busy() || !m_supported || !validTag.match(tag).hasMatch()) {
        return;
    }
    const QString url = QStringLiteral("https://github.com/%1/releases/download/%2/install.sh").arg(appRepository(), tag);
    m_task = QStringLiteral("update");
    m_manualCommand = QStringLiteral("curl -fsSL %1 | sh").arg(url);
    setState(QStringLiteral("downloading"));

    QNetworkRequest request{QUrl(url)};
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setTransferTimeout(kDownloadTimeoutMs);
    QNetworkReply *reply = m_network.get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        const QByteArray script = reply->readAll();
        if (reply->error() != QNetworkReply::NoError || !script.startsWith("#!/bin/sh")) {
            qWarning() << "[Installer] Download failed:" << reply->errorString();
            setState(QStringLiteral("failed"));
            return;
        }
        m_tempDir = std::make_unique<QTemporaryDir>(); // private to this user (mode 0700)
        QFile file(m_tempDir->filePath(QStringLiteral("install.sh")));
        if (!m_tempDir->isValid() || !file.open(QIODevice::WriteOnly) || file.write(script) != script.size()) {
            qWarning() << "[Installer] Could not save the installer:" << file.errorString();
            setState(QStringLiteral("failed"));
            return;
        }
        file.close();
        runAsRoot(file.fileName(), {QStringLiteral("--no-station")});
    });
}

void SystemInstaller::installGpuDriver()
{
    if (busy() || !m_supported) {
        return;
    }
    m_task = QStringLiteral("gpu");
    m_manualCommand = QStringLiteral("sh %1 --gpu-driver").arg(QLatin1String(kPackagedInstaller));
    runAsRoot(QLatin1String(kPackagedInstaller), {QStringLiteral("--gpu-driver")});
}

void SystemInstaller::setRemotePort(int port, bool open)
{
    if (busy() || !m_supported) {
        return;
    }
    const QString option = open ? QStringLiteral("--open-port") : QStringLiteral("--close-port");
    m_task = QStringLiteral("remote-port");
    m_manualCommand = QStringLiteral("sh %1 %2 %3").arg(QLatin1String(kPackagedInstaller), option).arg(port);
    runAsRoot(QLatin1String(kPackagedInstaller), {option, QString::number(port)});
}

void SystemInstaller::runAsRoot(const QString &script, const QStringList &options)
{
    setState(QStringLiteral("installing"));
    m_process.start(QStringLiteral("pkexec"), QStringList{QStringLiteral("/bin/sh"), script} + options);
}

void SystemInstaller::relaunchAfterExit()
{
    // Wait for this process to end: it holds the single-instance lock.
    const QString script = QStringLiteral("while kill -0 %1 2>/dev/null; do sleep 0.3; done; exec \"$0\" \"$@\"")
                               .arg(QCoreApplication::applicationPid());
    QProcess::startDetached(QStringLiteral("/bin/sh"),
                            QStringList{QStringLiteral("-c"), script, m_binary} + QCoreApplication::arguments().mid(1));
}
