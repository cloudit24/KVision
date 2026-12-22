#ifndef VIDEODECODING_H
#define VIDEODECODING_H

#include <QObject>
#include <QStringList>

// What the settings page shows about GPU video decoding.
class VideoDecoding : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QStringList graphicsCards READ graphicsCards CONSTANT)     // e.g. ["Intel", "NVIDIA"]
    Q_PROPERTY(bool checked READ checked NOTIFY checkedChanged)           // probe finished
    Q_PROPERTY(QString hardwareDecoder READ hardwareDecoder NOTIFY checkedChanged) // "VA-API", "CUDA", ... or ""

public:
    explicit VideoDecoding(QObject *parent = nullptr);

    QStringList graphicsCards() const { return m_graphicsCards; }
    bool checked() const { return m_checked; }
    QString hardwareDecoder() const { return m_hardwareDecoder; }

    // Looks for a working GPU decoder in the background (opening the driver can take a moment).
    Q_INVOKABLE void check();
    // How live RTSP video was decoded in the last seconds: "gpu", "cpu", "mixed" or "" (no video).
    Q_INVOKABLE QString activity() const;

signals:
    void checkedChanged();

private:
    const QStringList m_graphicsCards;
    bool m_checking = false;
    bool m_checked = false;
    QString m_hardwareDecoder;
};

#endif // VIDEODECODING_H
