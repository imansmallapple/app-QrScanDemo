#include "common.h"

#include <opencv2/opencv.hpp>
#include <vector>

using namespace cv;

static const char *TAG_QR_DETECT = "[opencv_qr_detect]";
static const bool ENABLE_QR_DEBUG_SAVE = false; // 打开后会在本地目录输出带有边框的灰度图，供调试用

// NAPI: DetectQr(ArrayBuffer luminances, int width, int height) => { hasQr: boolean, points: {x:number,y:number}[] }
//  - luminances: 灰度/Y 分量数据（通常长度为 width * height 字节）
//  - width/height: 图像尺寸
// 返回值: JS 对象，包含是否检测到二维码以及检测到时的四个顶点坐标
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

    // OpenCV QRCodeDetector 只做 detect，不做 decode，同时返回顶点信息
    QRCodeDetector detector;
    std::vector<Point> points;
    bool found = detector.detect(gray, points);

    // 调试：在 native 侧直接把检测到的四边形画到一张灰度图上，并尝试写出到文件，
    // 用于确认检测本身是否准确（不影响原始 buffer，避免干扰 ZXing 解码）。
    if (ENABLE_QR_DEBUG_SAVE && found && points.size() >= 4) {
        Mat debug = gray.clone();
        const Point *pts = points.data();
        int npts = static_cast<int>(points.size());
        polylines(debug, &pts, &npts, 1, true, Scalar(255), 2);

        static int savedCount = 0;
        if (savedCount < 5) { // 只保存前几帧，避免刷盘过多
            char path[128];
            snprintf(path, sizeof(path), "/data/storage/el2/base/qr_debug_%d.png", savedCount);
            bool ok = imwrite(path, debug);
            OH_LOG_Print(LOG_APP, LOG_INFO, GLOBAL_RESMGR, TAG_QR_DETECT,
                         "Debug save qr image %d -> %s, ok=%d", savedCount, path, ok ? 1 : 0);
            savedCount++;
        }
    }

    napi_value resultObj;
    napi_create_object(env, &resultObj);

    // hasQr 字段
    napi_value hasQr;
    napi_get_boolean(env, found ? true : false, &hasQr);
    napi_set_named_property(env, resultObj, "hasQr", hasQr);

    // points: 顶点数组 [{x,y}, ...]
    napi_value pointsArray;
    napi_create_array(env, &pointsArray);

    if (found && !points.empty()) {
        for (size_t i = 0; i < points.size(); ++i) {
            napi_value ptObj;
            napi_create_object(env, &ptObj);

            napi_value xVal;
            napi_create_int32(env, points[i].x, &xVal);
            napi_set_named_property(env, ptObj, "x", xVal);

            napi_value yVal;
            napi_create_int32(env, points[i].y, &yVal);
            napi_set_named_property(env, ptObj, "y", yVal);

            napi_set_element(env, pointsArray, i, ptObj);
        }
    }

    napi_set_named_property(env, resultObj, "points", pointsArray);

    return resultObj;
}
