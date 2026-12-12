#pragma once

#include <array>
#include <cstddef>
#include <cstdint>

namespace swp {
constexpr uint16_t kPairs = 100;
constexpr size_t kPacketSize = 4 + 4 + 8 + 2 + 4 * kPairs + 1;
using Packet = std::array<uint8_t, kPacketSize>;
static_assert(kPacketSize == 419);

template <typename UInt>
void write_le(uint8_t *&out, UInt value) {
    for (size_t byte = 0; byte < sizeof(value); ++byte) {
        *out++ = static_cast<uint8_t>(value & 0xff);
        value >>= 8;
    }
}

inline uint8_t crc8(const uint8_t *bytes, size_t size) {
    uint8_t crc = 0;
    for (size_t i = 0; i < size; ++i) {
        crc ^= bytes[i];
        for (int bit = 0; bit < 8; ++bit) {
            const auto feedback = (crc & 0x80) != 0 ? 0x07 : 0;
            crc = static_cast<uint8_t>((crc << 1) ^ feedback);
        }
    }
    return crc;
}

template <typename Sample>
bool pack(Packet &packet, const std::array<Sample, 2 * kPairs> &samples,
          uint32_t sequence, int64_t completed_us, unsigned reference_channel,
          unsigned signal_channel, unsigned unit) {
    uint8_t *out = packet.data();
    for (const char byte : std::array{'S', 'W', 'P', '0'}) {
        *out++ = byte;
    }
    write_le(out, sequence);
    write_le(out, static_cast<uint64_t>(completed_us));
    write_le(out, kPairs);
    for (size_t i = 0; i < samples.size(); i += 2) {
        const auto reference = samples[i].type2;
        const auto signal = samples[i + 1].type2;
        if (reference.channel != reference_channel || signal.channel != signal_channel ||
            reference.unit != unit || signal.unit != unit) {
            return false;
        }
        write_le(out, static_cast<uint16_t>(reference.data));
        write_le(out, static_cast<uint16_t>(signal.data));
    }
    *out = crc8(packet.data(), packet.size() - 1);
    return true;
}

} // namespace swp
