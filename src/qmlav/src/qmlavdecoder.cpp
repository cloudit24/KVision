#include "qmlavdecoder.h"
#include "qmlavdemuxer.h"
#include "qmlavoptions.h"
#include "qmlavframe.h"
#include "qmlavhwoutput.h"

extern "C" {
#include <libavformat/avformat.h>
#include <libavcodec/avcodec.h>
#include <libavutil/hwcontext.h>
}

#include <atomic>
#include <chrono>

#define PACKETS_LIMIT 64
#define VIDEO_FRAMES_LIMIT 8
#define AUDIO_FRAMES_LIMIT 32

namespace {
// Time of the last decoded video frame of all streams, [0] = CPU, [1] = GPU
std::atomic<int64_t> lastVideoFrameMs[2] = {{0}, {0}};

int64_t steadyNowMs()
{
    return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}
}

QmlAVDecoder::QmlAVDecoder(QmlAVMediaContextHolder *context, Type type)
    : m_avCodecCtx(nullptr)
    , m_type(type)
    , m_context(context)
    , m_avStream(nullptr)
    , m_threadTask(&QmlAVDecoder::worker)
{
    qRegisterMetaType<std::shared_ptr<QmlAVFrame>>();

    m_thread = m_threadTask.getLiveController();
    m_threadTask.argsQueue()->setProducerLimit(PACKETS_LIMIT);
}

QmlAVDecoder::~QmlAVDecoder()
{
    m_thread.requestInterrupt(true);
    avcodec_free_context(&m_avCodecCtx);
}

bool QmlAVDecoder::open(const AVStream *avStream, const QmlAVOptions &avOptions)
{
    int ret;

    if (m_avCodecCtx) {
        return false;
    }

    const AVCodec *codec = avOptions.avCodec(avStream->codecpar);
    if (codec) {
        m_avCodecCtx = avcodec_alloc_context3(codec);
        if (!m_avCodecCtx) {
            logWarning() << "Unable allocate codec context";
            return false;
        }

        ret = avcodec_parameters_to_context(m_avCodecCtx, avStream->codecpar);
        if (ret < 0) {
            logWarning() << QString("Unable fill codec context: \"%1\" (%2)").arg(av_err2str(ret)).arg(ret);
            return false;
        }

        m_avCodecCtx->thread_count = 1; // Prevent thread explosion on high-core-count machines

        if (!initVideoDecoder(avOptions)) {
            return false;
        }

        AVDictionaryPtr opts = static_cast<AVDictionaryPtr>(avOptions);
        ret = avcodec_open2(m_avCodecCtx, codec, opts);
        if (ret  < 0) {
            logWarning() << QString("Unable initialize codec context: \"%1\" (%2)").arg(av_err2str(ret)).arg(ret);
            return false;
        }

        logDebug() << "avcodec_open2() options ignored: " << QmlAV::Quote << opts.toString();

        m_avStream = avStream;

        return true;
    }

    return false;
}

bool QmlAVDecoder::isOpen() const
{
    return m_avCodecCtx && avcodec_is_open(m_avCodecCtx) && m_thread.isRunning();
}

QString QmlAVDecoder::name() const
{
    return isOpen() ? m_avCodecCtx->codec->name : "";
}

bool QmlAVDecoder::decodeAVPacket(const AVPacketPtr &avPacket)
{
    if (isOpen()) {
        m_threadTask(this, avPacket);
        return true;
    }

    return false;
}

QmlAVLoopController QmlAVDecoder::worker(const AVPacketPtr &avPacket)
{
    AVFramePtr avFrame;

    assert(m_avCodecCtx);

    // Get available frame from the decoder
    int ret = avcodec_receive_frame(m_avCodecCtx, avFrame);
    if (ret < 0) {
        // Those two return values are special and mean there is no output
        // frame available, but there were no errors during decoding.
        if (ret != AVERROR_EOF && ret != AVERROR(EAGAIN)) {
            logWarning() << QString("Unable to read decoded frame: \"%1\" (%2)").arg(av_err2str(ret)).arg(ret);
        }

        // Submit the packet to the decoder
        ret = avcodec_send_packet(m_avCodecCtx, avPacket);
        if (ret < 0) {
            logWarning() << QString("Unable send packet to decoder: \"%1\" (%2)").arg(av_err2str(ret)).arg(ret);
        } else {
            m_counters.packetsDecoded++;
        }

        return QmlAVLoopController::Continue;
    } else {
        if (m_frameQueueLimit.addValue(frameQueueLength())) {

            auto f = makeFrame(avFrame, m_context->shared_from_this());
            if (f && f->isValid()) {
                m_counters.framesDecoded++;
                m_context->demuxer->frameHandler(f);

                if (!m_context->clock.realTime) {
                    // Primitive syncing for local playback
                    auto presentTime = m_context->demuxer->startTime() + f->pts() - f->startPts();
                    return QmlAVLoopController(QmlAVLoopController::Retry, presentTime - Clock::now());
                }
            }
        } else {
            m_counters.framesDiscarded++;
            logDebug() << QString("Exceeding %1 frame queue limit: ").arg(typeName()) << m_frameQueueLimit;
        }
    }

    return QmlAVLoopController::Retry;
}

QmlAVVideoDecoder::QmlAVVideoDecoder(QmlAVMediaContextHolder *context)
    : QmlAVDecoder(context)
{   
    m_frameQueueLimit.setLimit(VIDEO_FRAMES_LIMIT);
}

QmlAVVideoDecoder::~QmlAVVideoDecoder()
{
    if (m_avCodecCtx) {
        av_buffer_unref(&m_avCodecCtx->hw_device_ctx);
    }
}

bool QmlAVVideoDecoder::initVideoDecoder(const QmlAVOptions &avOptions)
{
    if (!m_avCodecCtx) {
        return false;
    }

    m_avCodecCtx->get_format = negotiatePixelFormatCb;

    AVHWDeviceType avHWDeviceType = avOptions.avHWDeviceType();
    if (avHWDeviceType != AV_HWDEVICE_TYPE_NONE) {
        AVDictionaryPtr opts;
        AVBufferRef *avHWDeviceCtx = nullptr;

        m_hwOutput = avOptions.hwOutput();
        if (m_hwOutput && m_hwOutput->type() == QmlAVHWOutput::TypeVAAPI_GLX) {
            // NOTE: The X11 windowing subsystem can also be initialized in the "QmlAVHWOutput_VAAPI_GLX" module manually
            opts.set("connection_type", "x11");
        }

        // TODO: Use parameters to initialize the HW device. See ffmpeg_hw.c (-hwaccel_device, -init_hw_device options)
        if (!m_hwOutput) {
            avHWDeviceCtx = QmlAVHWDevice::acquire(avHWDeviceType);
        } else if (av_hwdevice_ctx_create(&avHWDeviceCtx, avHWDeviceType, nullptr, opts, 0) < 0) {
            avHWDeviceCtx = nullptr;
        }

        if (!avHWDeviceCtx) {
            logWarning() << "Failed to create specified HW device - falling back to software decoding";
            m_hwOutput.reset();
            return true;
        }

        // NOTE: This field should be set before avcodec_open2() is called and must not be written to thereafter
        m_avCodecCtx->hw_device_ctx = av_buffer_ref(avHWDeviceCtx);
        // Decoded frames wait in our queue, so the fixed-size GPU frame pool needs room for them
        m_avCodecCtx->extra_hw_frames = VIDEO_FRAMES_LIMIT + 2;

        av_buffer_unref(&avHWDeviceCtx);
    }

    return true;
}

// NOTE: The default FFmpeg implementation for this callback can be seen as equal or even superior.
// See libavcodec/decode.c: avcodec_default_get_format()
AVPixelFormat QmlAVVideoDecoder::negotiatePixelFormatCb(AVCodecContext *avCodecCtx, const AVPixelFormat *avCodecPixelFormats)
{
    if (avCodecCtx->hw_device_ctx) {
        AVHWDeviceContext *hwDeviceCtx = reinterpret_cast<AVHWDeviceContext *>(avCodecCtx->hw_device_ctx->data);

        for (int i = 0; const AVCodecHWConfig *config = avcodec_get_hw_config(avCodecCtx->codec, i); ++i) {
            if (config->methods & AV_CODEC_HW_CONFIG_METHOD_HW_DEVICE_CTX &&
                config->device_type == hwDeviceCtx->type) {

                for (int i = 0; avCodecPixelFormats[i] != AV_PIX_FMT_NONE; ++i) {
                    if (avCodecPixelFormats[i] == config->pix_fmt) {
                        return avCodecPixelFormats[i];
                    }
                }
            }
        }
    }

    // Choose the first suitable entry if the HW format matching failed or the HW device context was not provided
    for (int i = 0; avCodecPixelFormats[i] != AV_PIX_FMT_NONE; ++i) {
        if (QmlAVPixelFormat(avCodecPixelFormats[i]).isQtNative()) {
            return avCodecPixelFormats[i];
        }
    }

    // NOTE: If we do reach this point, the codec will modify "avCodecPixelFormats[]" until it is satisfied
    return *avCodecPixelFormats;
}

bool QmlAVVideoDecoder::decodedWithin(bool hardware, int64_t ms)
{
    const int64_t last = lastVideoFrameMs[hardware ? 1 : 0];
    return last != 0 && steadyNowMs() - last <= ms;
}

const std::shared_ptr<QmlAVFrame> QmlAVVideoDecoder::makeFrame(const AVFramePtr &avFrame, const std::shared_ptr<QmlAVMediaContextHolder> &context) const
{
    lastVideoFrameMs[avFrame->hw_frames_ctx ? 1 : 0] = steadyNowMs();
    return std::make_shared<QmlAVVideoFrame>(avFrame, context);
}

QmlAVAudioDecoder::QmlAVAudioDecoder(QmlAVMediaContextHolder *context)
    : QmlAVDecoder(context)
{
    m_frameQueueLimit.setLimit(AUDIO_FRAMES_LIMIT);
}

const std::shared_ptr<QmlAVFrame> QmlAVAudioDecoder::makeFrame(const AVFramePtr &avFrame, const std::shared_ptr<QmlAVMediaContextHolder> &context) const
{
    return std::make_shared<QmlAVAudioFrame>(avFrame, context);
}
