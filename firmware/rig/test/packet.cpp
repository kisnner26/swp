#include "../src/packet.hpp"
#include <cstdio>
#include <limits>

struct Sample {
    struct { unsigned channel, unit, data; } type2;
};

int main() {
    std::array<Sample, 2 * swp::kPairs> frame{};
    swp::Packet packet{};
    for (unsigned i = 0; i < swp::kPairs; ++i) {
        frame[2*i].type2 = {0, 0, i};
        frame[2*i+1].type2 = {1, 0, 4095-i};
    }
    constexpr int64_t stamp = 0x0123456789abcdef;
    uint32_t sequence = std::numeric_limits<uint32_t>::max();
    for (int block = 0; block < 2; ++block) {
        if (!swp::pack(packet, frame, sequence++, stamp + 10000*block, 0, 1, 0)) return 1;
        if (std::fwrite(packet.data(), 1, packet.size(), stdout) != packet.size()) return 2;
    }
    if (swp::pack(packet, frame, 0, stamp, 1, 0, 0)) return 3;
    frame.back().type2.unit = 1;
    if (swp::pack(packet, frame, 0, stamp, 0, 1, 0)) return 4;
}
