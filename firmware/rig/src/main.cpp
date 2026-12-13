#include <array>
#include <atomic>
#include <cstddef>
#include <cstdint>

#include "packet.hpp"
#include "driver/usb_serial_jtag.h"
#include "esp_adc/adc_continuous.h"
#include "esp_err.h"
#include "esp_log.h"
#include "esp_timer.h"
#include "freertos/FreeRTOS.h"
#include "freertos/queue.h"
#include "soc/soc_caps.h"

namespace {
using swp::kPairs;
using swp::Packet;

constexpr char kTag[] = "rig";
constexpr uint32_t kSampleRate = 20000;
constexpr size_t kAdcFrameSize = 2 * kPairs * SOC_ADC_DIGI_RESULT_BYTES;
constexpr size_t kPoolFrames = 16;
constexpr adc_channel_t kReferenceChannel = ADC_CHANNEL_0;
constexpr adc_channel_t kSignalChannel = ADC_CHANNEL_1;
constexpr TickType_t kTxTimeout = pdMS_TO_TICKS(30);

using AdcFrame = std::array<adc_digi_output_data_t, 2 * kPairs>;
static_assert(sizeof(AdcFrame) == kAdcFrameSize);
static_assert(std::atomic<bool>::is_always_lock_free);

struct Capture {
    QueueHandle_t times;
    std::atomic<bool> overflow{false};
};

bool conversion_done(adc_continuous_handle_t, const adc_continuous_evt_data_t *,
                     void *context) {
    const int64_t completed_us = esp_timer_get_time();
    auto &capture = *static_cast<Capture *>(context);
    BaseType_t wake = pdFALSE;
    if (xQueueSendFromISR(capture.times, &completed_us, &wake) != pdTRUE) {
        capture.overflow.store(true);
    }
    return wake == pdTRUE;
}

bool pool_overflow(adc_continuous_handle_t, const adc_continuous_evt_data_t *,
                   void *context) {
    static_cast<Capture *>(context)->overflow.store(true);
    return false;
}

adc_continuous_handle_t setup_adc(Capture &capture) {
    adc_continuous_handle_cfg_t buffers{};
    buffers.max_store_buf_size = kPoolFrames * kAdcFrameSize;
    buffers.conv_frame_size = kAdcFrameSize;
    adc_continuous_handle_t adc = nullptr;
    ESP_ERROR_CHECK(adc_continuous_new_handle(&buffers, &adc));

    adc_digi_pattern_config_t pattern[] = {
        {ADC_ATTEN_DB_12, kReferenceChannel, ADC_UNIT_1, ADC_BITWIDTH_12},
        {ADC_ATTEN_DB_12, kSignalChannel, ADC_UNIT_1, ADC_BITWIDTH_12},
    };
    adc_continuous_config_t config{};
    config.pattern_num = 2;
    config.adc_pattern = pattern;
    config.sample_freq_hz = kSampleRate;
    config.conv_mode = ADC_CONV_SINGLE_UNIT_1;
    config.format = ADC_DIGI_OUTPUT_FORMAT_TYPE2;
    ESP_ERROR_CHECK(adc_continuous_config(adc, &config));

    adc_continuous_evt_cbs_t events{};
    events.on_conv_done = conversion_done;
    events.on_pool_ovf = pool_overflow;
    ESP_ERROR_CHECK(adc_continuous_register_event_callbacks(adc, &events, &capture));
    return adc;
}

void setup_usb() {
    usb_serial_jtag_driver_config_t config{};
    config.rx_buffer_size = 256;
    config.tx_buffer_size = 2048;
    ESP_ERROR_CHECK(usb_serial_jtag_driver_install(&config));
}

enum class End { stopped, usb_timeout, adc_fault };

End stream(adc_continuous_handle_t adc, Capture &capture) {
    AdcFrame samples{};
    Packet packet{};
    uint32_t sequence = 0;
    while (!capture.overflow.load()) {
        char command = 0;
        if (usb_serial_jtag_read_bytes(&command, 1, 0) == 1 && command == 'X') {
            return End::stopped;
        }

        int64_t completed_us = 0;
        if (xQueueReceive(capture.times, &completed_us, pdMS_TO_TICKS(50)) != pdTRUE) {
            return End::adc_fault;
        }

        uint32_t received = 0;
        if (adc_continuous_read(adc, reinterpret_cast<uint8_t *>(samples.data()),
                                sizeof(samples), &received, 0) != ESP_OK ||
            received != sizeof(samples) || !swp::pack(packet, samples, sequence, completed_us,
                       kReferenceChannel, kSignalChannel, ADC_UNIT_1) ||
            capture.overflow.load()) {
            return End::adc_fault;
        }

        if (usb_serial_jtag_write_bytes(packet.data(), packet.size(), kTxTimeout) !=
            static_cast<int>(packet.size())) {
            return End::usb_timeout;
        }
        ++sequence;
    }
    return End::adc_fault;
}

} // namespace

extern "C" void app_main() {
    Capture capture{xQueueCreate(kPoolFrames, sizeof(int64_t))};
    ESP_ERROR_CHECK(capture.times != nullptr ? ESP_OK : ESP_ERR_NO_MEM);
    const adc_continuous_handle_t adc = setup_adc(capture);
    setup_usb();

    while (true) {
        char command = 0;
        if (usb_serial_jtag_read_bytes(&command, 1, portMAX_DELAY) != 1 || command != 'S') {
            continue;
        }

        ESP_ERROR_CHECK(adc_continuous_start(adc));
        const End end = stream(adc, capture);
        ESP_ERROR_CHECK(adc_continuous_stop(adc));
        if (end == End::adc_fault || capture.overflow.load()) {
            ESP_LOGE(kTag, "dma invalido o desbordado; reinicia el rig");
            return;
        }

        ESP_ERROR_CHECK(adc_continuous_flush_pool(adc));
        xQueueReset(capture.times);
        if (end == End::usb_timeout || usb_serial_jtag_wait_tx_done(kTxTimeout) != ESP_OK) {
            ESP_LOGW(kTag, "usb detenido; esperando otra captura");
            ESP_ERROR_CHECK(usb_serial_jtag_driver_uninstall());
            setup_usb();
        }
    }
}
