#include "videodecoding.h"

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QThread>

// After the Qt headers: these pull in X11, whose macros break them.
#include "qmlavdecoder.h"
#include "qmlavhwoutput.h"

namespace {
const int kActivityWindowMs = 3000;

QByteArray readSysfs(const QString &path)
{
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? file.readAll().trimmed() : QByteArray();
}

// PCI display controllers (class 0x03xxxx), by vendor.
QStringList findGraphicsCards()
{
    QStringList cards;
#ifdef Q_OS_LINUX
    const QDir pci(QStringLiteral("/sys/bus/pci/devices"));
    for (const QString &device : pci.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString path = pci.filePath(device);
        if (!readSysfs(path + QStringLiteral("/class")).startsWith("0x03")) {
            continue;
        }
        const QByteArray vendor = readSysfs(path + QStringLiteral("/vendor"));
        const QString name = vendor == "0x8086" ? QStringLiteral("Intel")
                           : vendor == "0x1002" ? QStringLiteral("AMD")
                           : vendor == "0x10de" ? QStringLiteral("NVIDIA")
                                                : QString::fromLatin1(vendor);
        if (!cards.contains(name)) {
            cards << name;
        }
    }
#endif
    return cards;
}
}

VideoDecoding::VideoDecoding(QObject *parent)
    : QObject(parent)
    , m_graphicsCards(findGraphicsCards())
{
}

void VideoDecoding::check()
{
    if (m_checking || m_checked) {
        return;
    }
    m_checking = true;
    QThread *thread = QThread::create([this]() {
        const QString decoder = QmlAVHWDevice::displayName(QmlAVHWDevice::autoType());
        QMetaObject::invokeMethod(this, [this, decoder]() {
            m_hardwareDecoder = decoder;
            m_checking = false;
            m_checked = true;
            qInfo().noquote() << "[GPU] Cards:" << m_graphicsCards.join(QStringLiteral(", "))
                              << "| decoder:" << (decoder.isEmpty() ? QStringLiteral("none, using CPU") : decoder);
            emit checkedChanged();
        }, Qt::QueuedConnection);
    });
    connect(thread, &QThread::finished, thread, &QObject::deleteLater);
    thread->start();
}

QString VideoDecoding::activity() const
{
    const bool gpu = QmlAVVideoDecoder::decodedWithin(true, kActivityWindowMs);
    const bool cpu = QmlAVVideoDecoder::decodedWithin(false, kActivityWindowMs);
    return gpu && cpu ? QStringLiteral("mixed") : gpu ? QStringLiteral("gpu") : cpu ? QStringLiteral("cpu") : QString();
}
