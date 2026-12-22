#ifndef REMOTECONTROL_H
#define REMOTECONTROL_H

#include <QDateTime>
#include <QHash>
#include <QSet>
#include <QStringList>
#include <QTcpServer>
#include <QVariantMap>

class QTcpSocket;

// Small web server that lets an administrator control KVision from a browser on the local network.
//  - Off until started with a user name and password hash (see hashPassword()).
//  - HTTP Digest sign-in: the password is never sent over the network and never stored.
//  - Answers private-network addresses only; five wrong passwords block that address for a minute.
// It only forwards command names; RootWindow.qml decides what each command does.
class RemoteControl : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(QStringList addresses READ addresses NOTIFY runningChanged) // "http://192.168.1.20:8787"

public:
    explicit RemoteControl(QObject *parent = nullptr);

    bool running() const { return m_server.isListening(); }
    QStringList addresses() const;

    Q_INVOKABLE QString hashPassword(const QString &username, const QString &password) const;
    Q_INVOKABLE bool start(int port, const QString &username, const QString &passwordHash);
    Q_INVOKABLE void stop();
    // State shown on the web page; sent as JSON.
    Q_INVOKABLE void setStatus(const QVariantMap &status) { m_status = status; }

signals:
    void runningChanged();
    // The page asked for fresh state: the handler calls setStatus() before it returns.
    void statusRequested();
    void commandReceived(const QString &name, const QString &value);

private:
    struct Request {
        QByteArray method;
        QByteArray target;
        QHash<QByteArray, QByteArray> headers;
        QByteArray body;
    };
    struct Nonce {
        qint64 createdMs = 0;
        QSet<QByteArray> usedCounts;
    };
    struct Failures {
        int count = 0;
        qint64 blockedUntilMs = 0;
    };
    enum class Auth { Ok, Missing, Stale, Wrong };

    void onConnection();
    void onReadyRead(QTcpSocket *socket);
    void handle(QTcpSocket *socket, const Request &request);
    Auth authenticate(const Request &request);
    QByteArray challenge(bool stale);
    static void respond(QTcpSocket *socket, int code, const QByteArray &type, const QByteArray &body,
                        const QByteArray &extraHeaders = QByteArray());

    QTcpServer m_server;
    QString m_username;
    QByteArray m_passwordHash;
    QVariantMap m_status;
    QHash<QByteArray, Nonce> m_nonces;
    QHash<QString, Failures> m_failures;
    int m_connections = 0;
};

#endif // REMOTECONTROL_H
