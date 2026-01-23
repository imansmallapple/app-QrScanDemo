#include "napi/native_api.h"
#include "include/common.hpp"
#include <opencv2/opencv.hpp>
#include <hilog/log.h>

// 如需自定义，再先 undef，避免 warning
// #undef LOG_DOMAIN
// #undef LOG_TAG
// #define LOG_DOMAIN 0xFFEE
// #define LOG_TAG    "OH_CV_MINI"

// ---- NAPI 方法实现 ----
static napi_value Add(napi_env env, napi_callback_info info)
{
    size_t argc = 2;
    napi_value argv[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);

    double a = 0, b = 0;
    napi_get_value_double(env, argv[0], &a);
    napi_get_value_double(env, argv[1], &b);

    napi_value sum;
    napi_create_double(env, a + b, &sum);
    return sum;
}

// 你自己的 Img2Gray 实现；这里可先用最小返回，验证打通
static napi_value Img2Gray(napi_env env, napi_callback_info info)
{   
    napi_value ret;
    napi_create_object(env, &ret);
    // 最小字段，防止 ArkTS 端报空
    napi_value rows, cols, buffSize, abuf;
    napi_create_int32(env, 1, &rows);
    napi_create_int32(env, 1, &cols);
    napi_create_int32(env, 4, &buffSize);
    uint8_t px[4] = { 0, 0, 0, 255 }; // 1x1 RGBA
    napi_create_arraybuffer(env, sizeof(px), nullptr, &abuf);
    void* data = nullptr; size_t len = 0;
    napi_get_arraybuffer_info(env, abuf, &data, &len);
    memcpy(data, px, sizeof(px));

    napi_set_named_property(env, ret, "rows", rows);
    napi_set_named_property(env, ret, "cols", cols);
    napi_set_named_property(env, ret, "buffSize", buffSize);
    napi_set_named_property(env, ret, "byteBuffer", abuf);
    return ret;
}

// ---- 模块注册（唯一一份）----
EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    napi_property_descriptor props[] = {
        { "add", nullptr, Add, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "img2Gray", nullptr, Img2Gray, nullptr, nullptr, nullptr, napi_default, nullptr },
    };
    napi_define_properties(env, exports, sizeof(props)/sizeof(props[0]), props);
    return exports;
}
EXTERN_C_END

static napi_module g_module = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry", // ArkTS 侧 import 的名字
    .nm_priv = nullptr,
    .reserved = { 0 },
};

extern "C" __attribute__((constructor)) void RegisterEntryModule(void)
{
    napi_module_register(&g_module);
}
