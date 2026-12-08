// words.h: folding and word splitting, the same for indexing and querying.
#pragma once
#include <string>
#include <unordered_map>
#include <vector>
#include "text.h"

namespace lk {

// Lower case, accents removed for Latin letters (the archives' indexes are built that way).
inline std::string fold(sv s) {
    static const char* from[] = {"àáâãäåāăą", "çćč", "èéêëēęě",
                                 "ìíîïī", "ñńň", "òóôõöōő", "ùúûüūůű",
                                 "ýÿ", "śšş", "źżž", "ł", "ğ", "ř"};
    static const char to[] = "aceinouyszlgr";
    static const std::unordered_map<std::string, char> m = [] {
        std::unordered_map<std::string, char> r;
        for (int k = 0; k < 13; k++) { sv f = from[k]; for (size_t i = 0; i < f.size();) { size_t n = utf8_len(f, i); r[std::string(f.substr(i, n))] = to[k]; i += n; } }
        for (int c = 0xC0; c <= 0xDE; c++) { if (c == 0xD7) continue; std::string up, lo; put_utf8(up, uint32_t(c)); put_utf8(lo, uint32_t(c + 32)); auto it = r.find(lo); if (it != r.end()) r[up] = it->second; }
        return r;
    }();
    std::string o;
    for (size_t i = 0; i < s.size();) {
        unsigned char c = s[i];
        if (c < 0x80) { o += char(tolower(c)); i++; continue; }
        size_t n = utf8_len(s, i);
        if (!n) { i++; continue; }
        auto it = m.find(std::string(s.substr(i, n)));
        if (it != m.end()) o += it->second; else o += s.substr(i, n);
        i += n;
    }
    return o;
}

// Words the way Xapian's term generator splits them: letters, digits and non-ASCII; keeps "c++", "c#", "x.y".
inline std::vector<std::string> words(sv text) {
    std::vector<std::string> o;
    std::string f = fold(text), w;
    auto word = [](unsigned char c) { return isalnum(c) || c >= 0x80 || c == '_'; };
    for (size_t i = 0; i <= f.size(); i++) {
        unsigned char c = i < f.size() ? f[i] : ' ';
        if (word(c)) w += char(c);
        else {
            if (!w.empty()) {
                size_t j = i;
                while (j < f.size() && (f[j] == '+' || f[j] == '#') && j - i < 2) j++;
                if (j > i && (j == f.size() || !word(f[j])) && w.size() <= 2) { w += f.substr(i, j - i); i = j - 1; }
                if (w.size() <= 60) o.push_back(w);
            }
            w.clear();
        }
    }
    return o;
}

}  // namespace lk
