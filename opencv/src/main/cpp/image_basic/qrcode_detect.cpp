#include "common.h"

#include <opencv2/opencv.hpp>

using namespace cv;

static const char *TAG_QR_DETECT = "[opencv_qr_detect]";

// NAPI: bool DetectQr(ArrayBuffer luminances, int width, int height)
//  - luminances: 灰度/Y 分量数据（通常长度为 width * height 字节）
//  - width/height: 图像尺寸
// 返回值: true 表示检测到二维码候选区域，false 表示未检测到
napi_value DetectQr(napi_env env, napi_callback_info info)
{
    napi_value argv[3] = { nullptr };
    size_t argc = 3;
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);

    if (argc < 3) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, GLOBAL_RESMGR, TAG_QR_DETECT, "DetectQr invalid argc: %zu", argc);
        napi_value ret;
        napi_get_undefined(env, &ret);
        return ret;
    }

    // 解析 ArrayBuffer
    void *data = nullptr;
    size_t byteLen = 0;
    napi_status status = napi_get_arraybuffer_info(env, argv[0], &data, &byteLen);
    if (status != napi_ok || data == nullptr || byteLen == 0) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, GLOBAL_RESMGR, TAG_QR_DETECT, "DetectQr get_arraybuffer_info failed");
        napi_value ret;
        napi_get_boolean(env, false, &ret);
        return ret;
    }

    int32_t width = 0;
    int32_t height = 0;
    napi_get_value_int32(env, argv[1], &width);
    napi_get_value_int32(env, argv[2], &height);

    if (width <= 0 || height <= 0) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, GLOBAL_RESMGR, TAG_QR_DETECT, "DetectQr invalid size: %d x %d", width, height);
        napi_value ret;
        napi_get_boolean(env, false, &ret);
        return ret;
    }

    // 目前按照单通道灰度(Y)来处理，一帧至少应包含 width * height 字节
    if (byteLen < static_cast<size_t>(width) * static_cast<size_t>(height)) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, GLOBAL_RESMGR, TAG_QR_DETECT,
                     "DetectQr buffer too small: %zu, expect >= %zu", byteLen,
                     static_cast<size_t>(width) * static_cast<size_t>(height));
        napi_value ret;
        napi_get_boolean(env, false, &ret);
        return ret;
    }

    // 直接将缓冲区视为灰度图。
    // 注意：如果实际缓冲区包含多通道数据（如 RGBA），通常第一通道就是亮度信息，
    // 这里按 width * height 字节来构造 Mat 可以得到合理的灰度图。
    Mat gray(height, width, CV_8UC1, data);

    // OpenCV QRCodeDetector 只做 detect，不做 decode
    QRCodeDetector detector;
    std::vector<Point> points;
    bool found = detector.detect(gray, points);

    napi_value ret;
    napi_get_boolean(env, found ? true : false, &ret);
    return ret;
}
